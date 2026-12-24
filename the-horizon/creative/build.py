import re,sys
D='/home/user/ggg/the-horizon/'
src=''.join(open(D+'admin/part%d.lua'%k).read() for k in(1,2,3))
def fn(n):
    m=re.search(r'(?m)^function K\.%s\(.*?\n^end\n'%n,src,re.S);assert m,n;return m.group(0)
a=src.index('UserInputService.InputChanged:Connect');b=src.index('function K.list(')
names1='new corner corner12 text width frame tap tween press select fire drag'.split()
names2='list input chips collect settle slide fade enter pageFrame card clock note sheet hold'.split()
shared='\n'.join(map(fn,names1))+'\n'+src[a:b]+'\n'.join(map(fn,names2))
f='K.corner(fill, 10)';assert f in shared;shared=shared.replace(f,'K.corner(fill, b:FindFirstChildOfClass("UICorner").CornerRadius.Offset)')
s=open(D+'creative/main.lua').read().replace('@SHARED@',shared.strip())
assert '--' not in re.sub(r'"[^"\n]*"','',s) and not re.search(r'\b(print|warn)\(',s) and 'K.icon' not in s
out=sys.argv[1] if len(sys.argv)>1 else D+'roblox/HorizonCreative.client.lua'
open(out,'w').write(s)
if len(sys.argv)<2: open(D+'txt/HorizonCreative.txt','w').write(s)
print(len(s))
