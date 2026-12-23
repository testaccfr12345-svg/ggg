import json,sys
D='/home/user/ggg/the-horizon/'
names=' '.join(json.load(open(D+'design/admin/icon_names.json')))
test=sys.argv[1] if len(sys.argv)>1 else 'false'; sheet=sys.argv[2] if len(sys.argv)>2 else 'rbxassetid://0'
s=''.join(open(D+'admin/part%d.lua'%k).read() for k in(1,2,3))
for a,b in(('@TEST@',test),('@SHEET@',sheet),('@ICONS@',names)): assert a in s,a; s=s.replace(a,b)
out=sys.argv[3] if len(sys.argv)>3 else D+'roblox/HorizonAdmin.client.lua'
open(out,'w').write(s)
print(len(s))
