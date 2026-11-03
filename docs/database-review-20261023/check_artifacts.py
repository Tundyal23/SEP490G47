from pathlib import Path
import hashlib,json,re
P=Path(__file__).parent
R=P.parents[1]
files=sorted((R/'Database').rglob('*.sql'))+sorted((R/'Backend/DatabaseScripts').rglob('*.sql'))
inventory=[]
for p in files:
    raw=p.read_bytes()
    text=raw.decode('utf-16' if raw.startswith((b'\xff\xfe',b'\xfe\xff')) else 'utf-8-sig')
    inventory.append({'path':str(p.relative_to(R)),'bytes':len(raw),'sha256':hashlib.sha256(raw).hexdigest(),
        'ddl_objects':re.findall(r'\bCREATE\s+(?:UNIQUE\s+)?(?:NONCLUSTERED\s+)?(TABLE|INDEX|PROCEDURE|VIEW|FUNCTION|TRIGGER)\s+([^\s(]+)',text,re.I),
        'alter_tables':sorted(set(re.findall(r'\bALTER\s+TABLE\s+([^\s;]+)',text,re.I))),
        'insert_targets':sorted(set(re.findall(r'\bINSERT\s+(?:INTO\s+)?([^\s(]+)',text,re.I))),
        'update_targets':sorted(set(re.findall(r'^\s*UPDATE\s+([^\s;]+)',text,re.I|re.M))),
        'note':'Static text inventory; comments may also contain example statements. Not evidence of applied migrations.'})
(P/'repository-sql-inventory.json').write_text(json.dumps(inventory,ensure_ascii=False,indent=2),encoding='utf-8')

dump=json.loads((P/'schema-inventory.json').read_text(encoding='utf-8'))[0]
syntax=json.loads((P/'syntax-validation.json').read_text(encoding='utf-8-sig'))
ast=syntax[0]['Inventory']
assert ast['Tables']==len(dump['tables'])==50
assert ast['Columns']==sum(len(c) for c in dump['tables'].values())==646
assert ast['PrimaryKeys']==50 and ast['UniqueConstraints']==2
for a,b in [('ForeignKeys','fk'),('Checks','check'),('Defaults','default'),('Indexes','index')]:
    assert ast[a]==len(dump[b]),(a,ast[a],len(dump[b]))
assert all(not s['Errors'] for s in syntax)
m=(P/'Database_Migration_Safe.sql').read_text(encoding='utf-8')
v=(P/'Database_Verify.sql').read_text(encoding='utf-8')
assert 'DECLARE @ExecuteApprovedMigration bit=0;' in m
assert 'DECLARE @AllowLegacyProviderInitialization bit=0;' in m
assert 'WHERE' in m and 'ROLLBACK TRANSACTION' in m
# Strip comments for checks; scan dynamic SQL text as well as outer statements.
clean=lambda s:re.sub(r'--[^\n]*','',re.sub(r'/\*.*?\*/','',s,flags=re.S))
assert not re.search(r'\b(DROP|TRUNCATE|DELETE|UPDATE)\s+',clean(m),re.I)
assert not re.search(r'\b(CREATE\s+DATABASE|ALTER\s+DATABASE|INSERT\s+INTO\s+dbo\.)',clean(m),re.I)
assert not re.search(r'\b(CREATE|ALTER|DROP|TRUNCATE|DELETE|UPDATE|INSERT|MERGE)\s+',clean(v),re.I)
assert len(re.findall('CREATE UNIQUE NONCLUSTERED INDEX',m))==2
assert 'IX_UserSubscriptions_PaymentTransactionId is deliberately retained' in m
print('PASS: independent AST matches all dump inventory counts; both generated SQL files parse; proposal gates and static safety checks pass.')
print('Read all',len(files),'repository SQL files. This static checker does not execute SQL; live read-only results are recorded separately.')
