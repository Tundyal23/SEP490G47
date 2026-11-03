from pathlib import Path
import json,re
P=Path(__file__).parent
live=json.loads((P/'live-schema.json').read_text(encoding='utf-8'))
dump=json.loads((P/'schema-inventory.json').read_text(encoding='utf-8'))[0]
baseline=json.loads((P/'schema-inventory.json').read_text(encoding='utf-8'))[1]
tables={t['TableName']:t for t in live['Tables'] if t['SchemaName']=='dbo'}
q=lambda v:"N'"+str(v).replace("'","''")+"'"
ident=lambda v:'['+v.replace(']',']]')+']'
targets=[('CareTaskEvidences','FileName'),('CareTaskEvidences','MimeType'),('CareTaskEvidences','StorageKey'),('CareTaskEvidences','StorageProvider'),('CareTaskOccurrences','CompletionNote'),('CareTaskStatusHistories','ActionType'),('CareTaskStatusHistories','Note'),('CareTaskTemplates','Description'),('CareTaskTemplates','ScheduledEndTime'),('CareTaskTemplates','ScheduledStartTime'),('CareTaskTemplates','TimeZoneId'),('CareTaskTemplates','Title'),('Contracts','ContractContent'),('CustomerSupportRequests','Category'),('CustomerSupportRequests','RelatedEntityType'),('CustomerSupportRequests','Subject')]
sql=['/* SELECT only. Exact table counts and aggregate lengths; no row contents exported. */','SET NOCOUNT ON; SET LOCK_TIMEOUT 15000; SET QUOTED_IDENTIFIER ON;',"IF DB_NAME()<>N'CareNestDB' THROW 51302,'Unexpected database.',1;",'SELECT',"CAST(SERVERPROPERTY('ServerName') AS nvarchar(128)) ServerName,DB_NAME() DatabaseName,SYSUTCDATETIME() CapturedAtUtc,",'JSON_QUERY((SELECT * FROM (']
sql+=[' UNION ALL\n'.join('SELECT '+q(t)+' TableName,COUNT_BIG(*) RowCount FROM dbo.'+ident(t) for t in sorted(tables))]
sql+=[')c FOR JSON PATH)) ExactRowCounts,','JSON_QUERY((SELECT * FROM (']
parts=[]
for t,c in targets:
    col=next(x for x in tables[t]['Columns'] if x['ColumnName']==c)
    field=ident(c)
    if col['TypeName']=='time':
        parts.append(f"SELECT {q(t)} TableName,{q(c)} ColumnName,COUNT_BIG(*) RowCount,CAST(NULL AS bigint) MaxUtf16Units,SUM(CASE WHEN DATEPART(NANOSECOND,{field})<>0 THEN CAST(1 AS bigint) ELSE 0 END) FractionalSecondRows FROM dbo.{ident(t)}")
    else:
        parts.append(f"SELECT {q(t)} TableName,{q(c)} ColumnName,COUNT_BIG(*) RowCount,MAX(CAST(DATALENGTH({field}) AS bigint))/2 MaxUtf16Units,CAST(NULL AS bigint) FractionalSecondRows FROM dbo.{ident(t)}")
sql+=[' UNION ALL\n'.join(parts),')p FOR JSON PATH)) ColumnProfiles,',"JSON_QUERY((SELECT COUNT_BIG(*) DuplicateGroups FROM (SELECT PaymentGatewayTransactionId FROM dbo.Transactions WHERE PaymentGatewayTransactionId IS NOT NULL AND IsDeleted=0 GROUP BY PaymentGatewayTransactionId HAVING COUNT_BIG(*)>1)d FOR JSON PATH)) DuplicateGatewayGroups,", "JSON_QUERY((SELECT COUNT_BIG(*) DuplicateGroups FROM (SELECT PaymentTransactionId FROM dbo.UserSubscriptions WHERE PaymentTransactionId IS NOT NULL AND IsDeleted=0 GROUP BY PaymentTransactionId HAVING COUNT_BIG(*)>1)d FOR JSON PATH)) DuplicateSubscriptionPaymentGroups,", "JSON_QUERY((SELECT fk.name FROM sys.foreign_keys fk WHERE fk.is_disabled=1 OR fk.is_not_trusted=1 FOR JSON PATH)) UntrustedForeignKeys,", "JSON_QUERY((SELECT cc.name FROM sys.check_constraints cc WHERE cc.is_disabled=1 OR cc.is_not_trusted=1 FOR JSON PATH)) UntrustedChecks,", "JSON_QUERY((SELECT TOP(8) bs.type BackupType,bs.backup_start_date,bs.backup_finish_date,bs.is_copy_only,bs.has_backup_checksums,bs.is_damaged FROM msdb.dbo.backupset bs WHERE bs.database_name=DB_NAME() ORDER BY bs.backup_finish_date DESC FOR JSON PATH)) RecentBackupHistory,", "JSON_QUERY((SELECT COUNT_BIG(*) OrphanActiveSubscriptions FROM dbo.UserSubscriptions s LEFT JOIN dbo.Transactions t ON t.Id=s.PaymentTransactionId WHERE s.IsDeleted=0 AND s.PaymentTransactionId IS NOT NULL AND t.Id IS NULL FOR JSON PATH)) PaymentLinkChecks",'FOR JSON PATH,WITHOUT_ARRAY_WRAPPER;']
(P/'Live_Data_Profile_ReadOnly.sql').write_text('\n'.join(sql).replace(' RowCount',' [RowCount]'),encoding='utf-8')

def norm(v):return re.sub(r'[\s\[\]()]','',v or '').lower()
def decl(c):
    typ=c['TypeName'];args=''
    if typ in ('nvarchar','nchar','varchar','char','varbinary','binary'):
        n=c['ByteLength']; args='max' if n==-1 else str(n//2 if typ.startswith('n') else n)
    elif typ in ('time','datetime2','datetimeoffset'):args=str(c['ScaleValue'])
    elif typ in ('decimal','numeric'):args=str(c['PrecisionValue'])+','+str(c['ScaleValue'])
    return typ+('('+args+')' if args else '')+(' NULL' if c['IsNullable'] else ' NOT NULL')
findings={'ServerName':live['ServerName'],'DatabaseName':live['DatabaseName'],'CapturedAtUtc':live['CapturedAtUtc'],'MissingTables':sorted(set(dump['tables'])-set(tables)),'ExtraTables':sorted(set(tables)-set(dump['tables'])),'ColumnDifferences':[],'ObjectDifferences':[],'Additional11Tables':[]}
for t in sorted(set(dump['tables'])-set(baseline['tables'])):
    findings['Additional11Tables'].append({'TableName':t,'Exists':t in tables,'ApproximateRows':tables.get(t,{}).get('ApproximateRows')})
for t,expected in dump['tables'].items():
    actual={c['ColumnName']:c for c in tables.get(t,{}).get('Columns',[])}
    for c,definition in expected.items():
        if c not in actual or norm(definition)!=norm(decl(actual[c])):
            findings['ColumnDifferences'].append({'TableName':t,'ColumnName':c,'Expected':definition,'Actual':decl(actual[c]) if c in actual else None})
    for c in set(actual)-set(expected):findings['ColumnDifferences'].append({'TableName':t,'ColumnName':c,'Expected':None,'Actual':decl(actual[c])})
def objdiff(kind,expected,actual):
    for key in sorted(set(expected)|set(actual)):
        if expected.get(key)!=actual.get(key):findings['ObjectDifferences'].append({'Kind':kind,'Object':key,'Expected':expected.get(key),'Actual':actual.get(key)})
expectedidx={};actualidx={};expectedkey={};actualkey={};expectedfk={};actualfk={};expectedcheck={};actualcheck={};expecteddefault={};actualdefault={}
for key,v in dump['index'].items():
    m=re.search(r'ON \[dbo\]\.\[.*?\]\s*\((.*?)\)',v,re.S); inc=re.search(r'INCLUDE\s*\((.*?)\)',v,re.S); filt=re.search(r'WHERE\s+(.*)',v,re.S)
    expectedidx[key]={'Unique':'CREATE UNIQUE' in v,'Keys':re.findall(r'\[(.*?)\]\s+(ASC|DESC)',m[1]),'Include':re.findall(r'\[(.*?)\]',inc[1]) if inc else [],'Filter':norm(filt[1] if filt else ''),'Disabled':False,'IgnoreDuplicateKey':False}
for key,v in dump['pk'].items():expectedkey[key]={'Primary':v.startswith('PRIMARY'),'Keys':re.findall(r'\[(.*?)\]\s+(ASC|DESC)',v),'Disabled':False}
for key,v in dump['fk'].items():
    m=re.search(r'FOREIGN KEY\s*\((.*?)\)\s*REFERENCES\s*\[dbo\]\.\[(.*?)\]\s*\((.*?)\)',v,re.S)
    expectedfk[key]={'ParentSchema':'dbo','ParentTable':m[2],'Columns':list(zip(re.findall(r'\[(.*?)\]',m[1]),re.findall(r'\[(.*?)\]',m[3]))),'Delete':'CASCADE' if 'ON DELETE CASCADE' in v else 'NO_ACTION','Update':'CASCADE' if 'ON UPDATE CASCADE' in v else 'NO_ACTION','Disabled':False,'Untrusted':False}
for key,v in dump['check'].items():expectedcheck[key]={'Definition':norm(re.sub(r'^CHECK\s*','',v)),'Disabled':False,'Untrusted':False}
for key,v in dump['default'].items():expecteddefault[key]=norm(v)
for t,obj in tables.items():
    for c in obj['Columns']:
        if c.get('DefaultDefinition'):actualdefault[t+'.'+c['ColumnName']]=norm(c['DefaultDefinition'])
    for i in obj.get('Indexes',[]):
        ks=sorted((c for c in i.get('Columns',[]) if not c['IsIncluded']),key=lambda c:c['KeyOrdinal'])
        keys=[(c['ColumnName'],'DESC' if c['IsDescending'] else 'ASC') for c in ks]
        if i['IsPrimaryKey'] or i['IsUniqueConstraint']:
            actualkey[t+'.'+i['IndexName']]={'Primary':i['IsPrimaryKey'],'Keys':keys,'Disabled':i['IsDisabled']}
        else:actualidx[t+'.'+i['IndexName']]={'Unique':i['IsUnique'],'Keys':keys,'Include':[c['ColumnName'] for c in i.get('Columns',[]) if c['IsIncluded']],'Filter':norm(i.get('FilterDefinition')),'Disabled':i['IsDisabled'],'IgnoreDuplicateKey':i['IgnoreDuplicateKey']}
    for f in obj.get('ForeignKeys',[]):actualfk[t+'.'+f['ConstraintName']]={'ParentSchema':f['ParentSchema'],'ParentTable':f['ParentTable'],'Columns':[(c['ChildColumn'],c['ParentColumn']) for c in f['Columns']],'Delete':f['DeleteAction'],'Update':f['UpdateAction'],'Disabled':f['IsDisabled'],'Untrusted':f['IsNotTrusted']}
    for c in obj.get('CheckConstraints',[]):actualcheck[t+'.'+c['ConstraintName']]={'Definition':norm(c['Definition']),'Disabled':c['IsDisabled'],'Untrusted':c['IsNotTrusted']}
for kind,a,b in [('Key',expectedkey,actualkey),('ForeignKey',expectedfk,actualfk),('Index',expectedidx,actualidx),('Check',expectedcheck,actualcheck),('Default',expecteddefault,actualdefault)]:objdiff(kind,a,b)
findings['ActualObjectCounts']={'Tables':len(tables),'Columns':sum(len(t['Columns']) for t in tables.values()),'Key':len(actualkey),'ForeignKey':len(actualfk),'Index':len(actualidx),'Check':len(actualcheck),'Default':len(actualdefault),'Modules':len(live.get('Modules',[]))}
(P/'live-comparison.json').write_text(json.dumps(findings,ensure_ascii=False,indent=2),encoding='utf-8')
print(json.dumps(findings,ensure_ascii=True,indent=2))
