import sys,re,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from pack import P, tokens_with_lines
def g(s):
    p=P(tokens_with_lines(s)); p.chunk(); return p
main=open(sys.argv[1]).read(); mod=open(sys.argv[2]).read()
m=re.search(sys.argv[3],main)
s=main[:m.start()]+'(function()\n'+mod+'\nend)()'+main[m.end():]
a=g(s); b=g(open(sys.argv[4]).read())
print('globals same:', a.globals==b.globals, a.globals^b.globals)
print('decls', a.nb, b.nb, 'refs', len(a.binding), len(b.binding))
