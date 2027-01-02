import json,sys
D='/home/user/ggg/the-horizon/'
names=' '.join(json.load(open(D+'design/admin/icon_names.json')))
test=sys.argv[1] if len(sys.argv)>1 else 'false'; sheet=sys.argv[2] if len(sys.argv)>2 else 'rbxassetid://120414831158254'
s=''.join(open(D+'admin/part%d.lua'%k).read() for k in(1,2,3))
for a,b in(('@TEST@',test),('@SHEET@',sheet),('@ICONS@',names)): assert a in s,a; s=s.replace(a,b)
if test=='false':
    import re
    s=re.sub(r'(?m)^(\t+)if CONFIG\.ShowTest then\n(?:.*\n)*?\1end\n','',s)
    s=re.sub(r'(?m)^function K\.(?:preview|testServers)\([^)]*\)\n(?:.*\n)*?^end\n\n','',s)
    s=re.sub(r'(?m)^\t+K\.preview\(text\)\n','',s)
    s=s.replace('\tShowTest = false,\n','').replace('CONFIG.ShowTest or ','')
    assert 'ShowTest' not in s and 'testServers' not in s and 'K.preview' not in s
out=sys.argv[3] if len(sys.argv)>3 else D+'roblox/HorizonAdmin.client.lua'
open(out,'w').write(s)
print(len(s))
