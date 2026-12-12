import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from pack import P, tokens_with_lines, render
from luaparser import ast
s=open(sys.argv[1]).read()
t=tokens_with_lines(s); p=P([list(x) for x in t]); p.chunk()
toks=[list(x) for x in t]
ins={}
for a,op,e in p.compound:
    o=toks[op][1][:-1]
    target=[list(x) for x in toks[a:op]]
    toks[op]=['op','=',0]
    ins[op]=target+[['op',o,0],['op','(',0]]
    ins.setdefault(e,[]).insert(0,['op',')',0]) if False else None
    ins[('end',e)]=ins.get(('end',e),[])+[['op',')',0]]
out=[]
for i,x in enumerate(toks):
    out.extend(ins.get(('end',i),[]))
    out.append(x)
    if i in ins: out.extend(ins[i])
out.extend(ins.get(('end',len(toks)),[]))
code=render([[k,v,0] for k,v,_ in out],True)
try:
    ast.parse(code); print('luaparser OK')
except Exception as ex:
    print('ERR',str(ex)[:300])
