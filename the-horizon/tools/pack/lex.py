import re
KW=set('and break do else elseif end false for function if in local nil not or repeat return then true until while continue'.split())
OPS=['...','..=','==','~=','<=','>=','//=','+=','-=','*=','/=','%=','^=','..','::','//','+','-','*','/','%','^','#','&','~','|','<<','>>','<','>','=','(',')','{','}','[',']',';',':',',','.']
def lex(s):
    i=0;n=len(s);out=[]
    while i<n:
        c=s[i]
        if c in ' \t\r\n': i+=1; continue
        if s.startswith('--',i):
            m=re.match(r'--\[(=*)\[',s[i:])
            if m:
                j=s.index(']'+m.group(1)+']',i); i=j+len(m.group(1))+2
            else:
                j=s.find('\n',i); i=n if j<0 else j
            continue
        m=re.match(r'\[(=*)\[',s[i:])
        if m:
            j=s.index(']'+m.group(1)+']',i)+len(m.group(1))+2
            out.append(('str',s[i:j])); i=j; continue
        if c in '"\'':
            j=i+1
            while s[j]!=c:
                if s[j]=='\\': j+=1
                j+=1
            out.append(('str',s[i:j+1])); i=j+1; continue
        if c=='`': raise SystemExit('backtick string')
        m=re.match(r'0[xX][0-9a-fA-F_]+|(\d[\d_]*\.?[\d_]*|\.\d[\d_]*)([eE][+-]?\d+)?',s[i:])
        if m and m.group(0):
            out.append(('num',m.group(0))); i+=len(m.group(0)); continue
        m=re.match(r'[A-Za-z_]\w*',s[i:])
        if m:
            w=m.group(0); out.append(('kw' if w in KW else 'name',w)); i+=len(w); continue
        for o in OPS:
            if s.startswith(o,i):
                out.append(('op',o)); i+=len(o); break
        else: raise SystemExit(f'bad char {c!r} at {i}')
    return out
