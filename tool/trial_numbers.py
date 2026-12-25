import re,csv,collections,json,pathlib,subprocess,statistics as st,sys
sys.path.insert(0,'tool')
from score_text import words
lab={r['path']:r for r in csv.DictReader(open('testdata/labels.csv',encoding='utf-8'))}
byname={p.split('/')[-1]:r for p,r in lab.items()}
R=collections.defaultdict(list)
for l in open('out/trial/log.txt',errors='replace'):
    m=re.search(r': (\d+) (\d) open (\d+) read (\d+) lines (\S+) (\S+)$',l.strip())
    if m:
        p,q,o,r,n,f=m.groups(); R[p].append((int(o)/1000,int(r)/1000,int(n) if n!='null' else 0,f))
for p,v in R.items():
    v=v[-138:]
    print('==',p,len(v),'open',round(st.mean(x[0] for x in v)),'read',round(st.mean(x[1] for x in v)),'lines',round(st.mean(x[2] for x in v),1))
    b=collections.defaultdict(list); k=collections.defaultdict(list)
    for o,r,n,f in v:
        b[n].append(r)
        if f in byname: k[byname[f]['kind']].append(r)
    print(' by lines',{n:(len(b[n]),round(st.mean(b[n]))) for n in sorted(b)})
    print(' by kind',{a:(len(c),round(st.mean(c))) for a,c in sorted(k.items(),key=lambda t:-st.mean(t[1]))})
for f in sorted(pathlib.Path('out/trial').rglob('read-*.jsonl')):
    got,all_=collections.Counter(),collections.Counter()
    for line in f.read_text('utf-8').splitlines():
        row=json.loads(line); L=lab[row['path'].split('/gallery/')[-1]]
        h=collections.Counter(words(row['text'] or '')); w=collections.Counter(words(L['text']))
        got[L['language']]+=(h&w).total(); all_[L['language']]+=w.total()
    print('==',f.name,{k:round(100*got[k]/all_[k],1) for k in all_ if all_[k]})
