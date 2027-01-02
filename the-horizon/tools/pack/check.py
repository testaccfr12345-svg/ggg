import sys,re; sys.path.insert(0,sys.argv[1])
from pack import P, tokens_with_lines
def g(s):
    p=P(tokens_with_lines(s)); p.chunk(); return p
main=open(sys.argv[2]).read(); mod=open(sys.argv[3]).read()
m=re.search(sys.argv[4],main)
s=main[:m.start()]+'(function()\n'+mod+'\nend)()'+main[m.end():]
a=g(s); b=g(open(sys.argv[5]).read())
print('globals same:', a.globals==b.globals, a.globals^b.globals)
ta=[(k,v) for k,v,_ in tokens_with_lines(s)]; tb=[(k,v) for k,v,_ in tokens_with_lines(open(sys.argv[5]).read())]
print('token count same:', len(ta)==len(tb))
bad=[i for i in range(min(len(ta),len(tb))) if ta[i][0]!=tb[i][0] or (ta[i][0]!='name' and ta[i][1]!=tb[i][1])]
print('mismatch', bad[:5])
mp={}
for i in range(len(ta)):
    if i in a.binding:
        if i not in b.binding: print('lost binding at',i); break
        x=a.binding[i]; y=b.binding[i]
        if mp.setdefault(x,y)!=y: print('binding mismatch',i); break
    elif ta[i][0]=='name' and ta[i][1]!=tb[i][1]: print('renamed non-binding',i,ta[i]); break
print('bindings', len(a.binding), len(b.binding))
