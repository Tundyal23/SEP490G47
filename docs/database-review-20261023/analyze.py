from pathlib import Path
import re, json, hashlib

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).parent
SOURCE = Path('C:/Users/Admin/Downloads/DBSQL22102026.sql')
def read(p):
    b=p.read_bytes()
    return b.decode('utf-16' if b.startswith((b'\xff\xfe', b'\xfe\xff')) else 'utf-8-sig')
def norm(s):
    return re.sub(r'\s+', '', s).lower().replace('[','').replace(']','')
def parse(p):
    s=read(p); tables={}; objects={k:{} for k in ['pk','fk','check','default','index']}
    for m in re.finditer(r'CREATE TABLE \[dbo\]\.\[(\w+)\](.*?)(?=^GO\s*$)',s,re.S|re.M|re.I):
        t,body=m.groups(); cols={}
        for c in re.finditer(r'^\s*\[(\w+)\]\s+(\[\w+\](?:\([^\n]*?\))?[^\n]*)',body,re.M):
            definition=c[2].strip().rstrip(',')
            cols[c[1]]=re.split(r'\s+CONSTRAINT|\s+DEFAULT',definition,flags=re.I)[0]
            inline=re.search(r'DEFAULT\s+(.*)',definition,re.I)
            if inline: objects['default'][t+'.'+c[1]]=inline[1]
        tables[t]=cols
        for pk in re.finditer(r'CONSTRAINT \[([^\]]+)\] (PRIMARY KEY|UNIQUE)(.*?)(?=\)WITH)',body,re.S):
            objects['pk'][t+'.'+pk[1]]=pk[2]+' '+pk[3].strip()
    for batch in re.split(r'^GO\s*$',s,flags=re.M|re.I):
        batch=re.sub(r'/\*.*?\*/','',batch,flags=re.S).strip()
        ix=re.search(r'CREATE (?:UNIQUE )?(?:NONCLUSTERED |CLUSTERED )?INDEX \[(.*?)\] ON \[dbo\]\.\[(.*?)\](.*)',batch,re.S|re.I)
        if ix:
            # Compare logical keys, includes, filters; physical options separately.
            objects['index'][ix[2]+'.'+ix[1]]=batch[:ix.start(3)]+re.split(r'\bWITH\s*\(',ix[3],flags=re.I)[0].strip().removesuffix('ON [PRIMARY]').strip()
        alt=re.search(r'ALTER TABLE \[dbo\]\.\[(.*?)\]\s+(.*)',batch,re.S|re.I)
        if alt:
            t,tail=alt.groups()
            con=re.search(r'ADD\s+CONSTRAINT \[(.*?)\]\s+(.*)',tail,re.S|re.I)
            if con:
                name,definition=con.groups()
                kind='fk' if definition.startswith('FOREIGN KEY') else 'check' if definition.startswith('CHECK') else 'default' if definition.startswith('DEFAULT') else None
                if kind: objects[kind][t+'.'+name]=definition.strip()
            else:
                d=re.search(r'ADD\s+DEFAULT\s+(.*?)\s+FOR \[(.*?)\]',tail,re.S|re.I)
                if d: objects['default'][t+'.'+d[2]]=d[1]
    # Default constraint names are deployment-specific: compare by table.column.
    defaults={}
    for key,value in objects['default'].items():
        m=re.search(r'FOR \[(.*?)\]',value)
        defaults[key.split('.')[0]+'.'+m[1] if m else key]=re.sub(r'^DEFAULT\s+','',value.split(' FOR ')[0])
    objects['default']=defaults
    return {'path':str(p.relative_to(ROOT)) if p.is_relative_to(ROOT) else str(p),'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'tables':tables,**objects,
        'modules':re.findall(r'CREATE\s+(?:OR ALTER\s+)?(PROCEDURE|PROC|VIEW|FUNCTION|TRIGGER)\s+([^\s(]+)',s,re.I),
        'inserts':re.findall(r'^\s*INSERT\s+(?:INTO\s+)?([^\s(]+)',s,re.M|re.I), 'lines':len(s.splitlines())}

files=[SOURCE,ROOT/'Database/CareNestDB.sql',ROOT/'Database/CareNest_Update_13102026.sql',ROOT/'Database/AzureSQL/01_CareNestDB.Schema.Azure.sql']
data=[parse(p) for p in files]
(OUT/'schema-inventory.json').write_text(json.dumps(data,ensure_ascii=False,indent=2),encoding='utf-8')
incoming=data[0]
md=['# Phụ lục đối chiếu tĩnh toàn bộ schema','', 'Đây là so sánh file, không phải trạng thái database thật. Tên default constraint tự sinh được chuẩn hóa theo bảng.cột; tùy chọn vật lý index được tách khỏi so sánh logic. Các biểu thức tương đương nhưng khác cú pháp vẫn có thể được liệt kê để DBA kiểm tra.', '']
for old in data[1:]:
    md += ['## So với `'+old['path']+'`','',f"Bảng: nguồn {len(incoming['tables'])}, đối chiếu {len(old['tables'])}.",'']
    for kind in ['tables','pk','fk','index','check','default']:
        a,b=incoming[kind],old[kind]; added=sorted(a.keys()-b.keys()); missing=sorted(b.keys()-a.keys())
        same=[k for k in a.keys()&b.keys() if (a[k]==b[k] if kind=='tables' else norm(a[k])==norm(b[k]))]
        md += [f'### {kind}', '',f'Giống: {len(same)}; chỉ ở file đính kèm: {len(added)}; chỉ ở baseline: {len(missing)}.','', 'Giống: '+(', '.join('`'+k+'`' for k in sorted(same)) or 'không có')+'.','']
        for label,keys,source in [('Chỉ ở file đính kèm',added,a),('Chỉ ở baseline',missing,b)]:
            if keys:
                md += [label+':','']
                for k in keys: md += ['- `'+k+'`: `'+(json.dumps(source[k],ensure_ascii=False) if kind=='tables' else re.sub(r'\s+',' ',source[k]))+'`']
                md+=['']
        for k in sorted(a.keys()&b.keys()):
            if kind=='tables':
                changes=[]
                for c in sorted(a[k].keys()|b[k].keys()):
                    av,bv=a[k].get(c),b[k].get(c)
                    if norm(av or '')!=norm(bv or ''): changes.append(f'| `{c}` | `{bv or "THIẾU"}` | `{av or "THIẾU"}` |')
                if changes: md += ['#### '+k,'','| Cột | Baseline | File đính kèm |','|---|---|---|',*changes,'']
            elif norm(a[k])!=norm(b[k]):
                md += ['Khác `'+k+'`:','','```sql','-- Baseline',b[k],'-- File đính kèm',a[k],'```','']
(OUT/'Schema_Comparison_Detail.md').write_text('\n'.join(md),encoding='utf-8')
for d in data:
    print(d['path'],{k:len(d[k]) for k in ['tables','pk','fk','index','check','default','modules','inserts']})
for old in data[1:]:
    print('\nBASELINE',old['path'])
    print('New tables',sorted(incoming['tables'].keys()-old['tables'].keys()))
    print('Missing tables',sorted(old['tables'].keys()-incoming['tables'].keys()))
    for t in sorted(incoming['tables'].keys()&old['tables'].keys()):
        for c in sorted(incoming['tables'][t].keys()|old['tables'][t].keys()):
            a,b=incoming['tables'][t].get(c),old['tables'][t].get(c)
            if norm(a or '')!=norm(b or ''): print(t,c,b,'=>',a)

ef_path=OUT/'ef-model.json'
if ef_path.exists():
    ef=json.loads(ef_path.read_text(encoding='utf-8'))
    lines=['# Đối chiếu model EF Core hiện tại với file đính kèm','','Model được tạo trực tiếp từ Models/*.cs và CareNestDbContext.cs bằng EF Core 8.0.23, không mở kết nối SQL. Khác biệt default/index không tự động đồng nghĩa lỗi; EF có convention tạo index và default phía client.','']
    for t in ef:
        name=t['Name']; actual=incoming['tables'].get(name,{})
        changes=[]
        for c in t['Columns']:
            expected=c['StoreType']+(' NULL' if c['IsNullable'] else ' NOT NULL')
            value=actual.get(c['Name'])
            canonical=lambda x:norm(x or '').replace('timestamp','rowversion').replace('datetime2(7)','datetime2').replace('decimal(18,2)','decimal(18,2)')
            if canonical(value)!=canonical(expected): changes.append(f"| `{c['Name']}` | `{expected}` | `{value or 'THIẾU'}` |")
        extra=set(actual)-{c['Name'] for c in t['Columns']}
        for c in sorted(extra): changes.append(f"| `{c}` | không map | `{actual[c]}` |")
        if changes: lines += ['## '+name,'','| Cột | EF | File SQL |','|---|---|---|',*changes,'']
        for kind,key in [('Indexes','index'),('ForeignKeys','fk')]:
            missing=[i['Name'] for i in t[kind] if name+'.'+i['Name'] not in incoming[key]]
            if missing: lines += [f"{name} — {kind} chỉ ở model: "+', '.join('`'+x+'`' for x in missing)+'.','']
    lines += ['Bảng chỉ ở file SQL: '+', '.join(sorted(set(incoming['tables'])-{t['Name'] for t in ef}))+'.','']
    (OUT/'EF_Model_Comparison.md').write_text('\n'.join(lines),encoding='utf-8')
    print('EF comparison written:', len(ef), 'mapped tables')
    lines += ['## Khác biệt định nghĩa key, index và quan hệ','','Các khác biệt dưới đây là đối chiếu metadata; tên convention, default phía client, và index bao phủ cần đánh giá riêng.','']
    for t in ef:
        name=t['Name']
        for f in t['ForeignKeys']:
            raw=incoming['fk'].get(name+'.'+f['Name'])
            if raw:
                match=re.search(r'FOREIGN KEY\s*\((.*?)\)\s*REFERENCES\s*\[dbo\]\.\[(.*?)\]\s*\((.*?)\)',raw,re.S)
                if match:
                    cols=lambda s:re.findall(r'\[(.*?)\]',s)
                    action='Cascade' if 'ON DELETE CASCADE' in raw else 'SetNull' if 'ON DELETE SET NULL' in raw else 'NoAction'
                    if (cols(match[1]),match[2],cols(match[3]),action)!=(f['Columns'],f['PrincipalTable'],f['PrincipalColumns'],f['DeleteAction']):
                        lines += [f"- FK `{name}.{f['Name']}`: SQL `{re.sub(chr(10), ' ', raw)}`; EF `{json.dumps(f,ensure_ascii=False)}`."]
        for i in t['Indexes']:
            raw=incoming['index'].get(name+'.'+i['Name'])
            if not raw: continue
            keys=re.search(r'ON \[dbo\]\.\[.*?\]\s*\((.*?)\)',raw,re.S)
            if not keys: continue
            pairs=re.findall(r'\[(.*?)\]\s+(ASC|DESC)',keys[1])
            desc=i['IsDescending']
            if desc is None: desc=[False]*len(i['Columns'])
            if desc==[]: desc=[True]*len(i['Columns'])
            sql_filter=re.search(r'WHERE\s+(.*)',raw,re.S)
            clean=lambda s:norm(s or '').replace('(','').replace(')','')
            if ([p[0] for p in pairs],[p[1]=='DESC' for p in pairs],bool(re.search(r'CREATE UNIQUE',raw)),clean(sql_filter[1] if sql_filter else None))!=(i['Columns'],desc,i['IsUnique'],clean(i['Filter'])):
                lines += [f"- Index `{name}.{i['Name']}`: SQL `{re.sub(chr(10), ' ', raw)}`; EF `{json.dumps(i,ensure_ascii=False)}`."]
        for c in t['Columns']:
            key=name+'.'+c['Name']; raw=incoming['default'].get(key)
            expected=c['DefaultSql'] or c['Default']
            clean=lambda s:norm(s or '').replace('(','').replace(')','')
            if clean(raw)!=clean(expected):
                lines += [f"- Default `{key}`: SQL `{raw or 'không có'}`; EF `{expected or 'không cấu hình'}`."]
    (OUT/'EF_Model_Comparison.md').write_text('\n'.join(lines),encoding='utf-8')
