from pathlib import Path
import json,xml.etree.ElementTree as ET,hashlib,re
P=Path(__file__).parent
raw={}
for f in P.glob('*.raw.json'):
    s=f.read_text(encoding='utf-8-sig');start=min(x for x in (s.find('{'),s.find('[')) if x>=0)
    # FOR JSON result chunks split at arbitrary positions; remove row delimiters.
    end=max(s.rfind('}'),s.rfind(']'))+1
    obj=json.loads(''.join(s[start:end].splitlines()))
    raw[f.name]=obj
    (P/f.name.replace('.raw','')).write_text(json.dumps(obj,indent=2,ensure_ascii=False),encoding='utf-8')

original=raw['original-before-schema.raw.json']['Tables']
assert original==raw['original-final-schema.raw.json']['Tables']==raw['restore-proof-schema.raw.json']['Tables']
counts=raw['original-before-profile.raw.json']['ExactRowCounts']
assert counts==raw['original-final-profile.raw.json']['ExactRowCounts']==raw['restore-proof-profile.raw.json']['ExactRowCounts']
assert sum(t['RowCount'] for t in counts)==0
strip=lambda ts:[{k:v for k,v in t.items() if k!='ApproximateRows'} for t in ts]
assert strip(raw['test-before-rerun-schema.raw.json']['Tables'])==strip(raw['test-after-rerun-schema.raw.json']['Tables'])
assert raw['test-before-rerun-profile.raw.json']['ExactRowCounts']==raw['test-after-rerun-profile.raw.json']['ExactRowCounts']==raw['test-final-profile.raw.json']['ExactRowCounts']
target=raw['test-after-rerun-schema.raw.json']['Tables']
assert len(target)==50 and sum(len(t['Columns']) for t in target)==646
assert all(not x['IsDisabled'] and not x['IsNotTrusted'] for t in target for key in ['ForeignKeys','CheckConstraints'] for x in t.get(key,[]))

ns={'t':'http://microsoft.com/schemas/VisualStudio/TeamTest/2010'};tests=[]
for f in sorted((P/'test-results').glob('*.trx')):
    tree=ET.parse(f);c=tree.find('.//t:Counters',ns)
    failed=[]
    for r in tree.findall('.//t:UnitTestResult',ns):
        if r.get('outcome')!='Passed':
            msg=r.find('.//t:Message',ns)
            failed.append({'Name':r.get('testName'),'Message':msg.text if msg is not None else None})
    tests.append({'File':f.name,'Total':int(c.get('total')),'Passed':int(c.get('passed')),'Failed':int(c.get('failed')),'Failures':failed})
assert sum(t['Failed'] for t in tests)==1
assert next(t for t in tests if t['File']=='all-backend-unit-tests.trx')['Passed']==390
verify=(P/'verify-target-final.txt').read_text(encoding='utf-8-sig')
findings=[l for l in verify.splitlines() if re.match(r'^(COLUMN|KEY_REVIEW|FK_REVIEW|INDEX_REVIEW|CHECK_REVIEW|DEFAULT_REVIEW|EF_COLUMN_REVIEW)\s',l)]
assert len(findings)==1 and 'Contracts' in findings[0] and 'ContractContent' in findings[0]
status={'DeploymentApproved':False,'Status':'BLOCKED_BY_WEEKLY_PATTERN_CHECK','OriginalSchemaUnchanged':True,'OriginalExactRowCountsUnchanged':True,'OriginalRows':0,'RestoredTwice':True,'SecondRestoreMatchesOriginal':True,'MigrationRerunSchemaAndRowCountsUnchanged':True,'AllForeignKeysAndChecksEnabledTrusted':True,'TargetVerifyOnlyIntentionalContractContentDifference':True,'Tables':len(target),'Columns':646,'TestFixtureRowsRetainedOnlyInRehearsal':sum(t['RowCount'] for t in raw['test-final-profile.raw.json']['ExactRowCounts']),'Tests':tests,'TotalTests':sum(t['Total'] for t in tests),'Passed':sum(t['Passed'] for t in tests),'Failed':sum(t['Failed'] for t in tests)}
(P/'results-summary.json').write_text(json.dumps(status,indent=2,ensure_ascii=False),encoding='utf-8')
hashes={str(f.relative_to(P)):hashlib.sha256(f.read_bytes()).hexdigest() for f in sorted(P.rglob('*')) if f.is_file() and f.suffix in ('.sql','.json','.trx','.cs','.csproj') and not any(x in f.parts for x in ('bin','obj')) and f.name!='evidence-hashes.json'}
(P/'evidence-hashes.json').write_text(json.dumps(hashes,indent=2),encoding='utf-8')
print(json.dumps({k:v for k,v in status.items() if k!='Tests'},indent=2))
for t in tests:print(t['File'],t['Passed'],'passed;',t['Failed'],'failed')
