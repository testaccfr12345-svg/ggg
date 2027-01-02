import math
s=open('/home/user/ggg/arena/ch1/ui/icon/icon_c.lua').read()
i=s.index('local P={'); j=s.index('\n}\n',i)+3
def pose(yaw,head,d,cam,look,fov,back=-.1,side=(0,0,0),roll=1,aim=None):
    n=math.sqrt(sum(x*x for x in d)); d=[x/n for x in d]; h=[1.5+1.5*d[0],.5+1.5*d[1],1.5*d[2]]; g=[h[k]+d[k]*back+side[k] for k in range(3)]
    v=lambda a:'V(%s)'%','.join('%.3f'%x for x in a)
    return ' {%s,{%s},%s,%s,%s,%s,%s,%s,%s},'%(yaw,','.join(map(str,head)),v(h),v(g),v(aim or d),v(cam),v(look),fov,roll)
P=[pose(-20,(4,19,-4),(.05,.80,-.60),(.6,3.5,-7.5),(.42,4.50,-.3),32,back=-.10,side=(0,0,-.1)),
   pose(-20,(6,19,-7),(.0,.86,-.52),(.6,3.1,-7.5),(.42,4.48,-.3),32,back=-.10,side=(0,0,-.1))]
s=s[:i]+'local P={\n'+'\n'.join(P)+'\n}\n'+s[j:]
s=s.replace('if p:IsA("BasePart") then p.Anchored=true table.insert(gs,{p=p,o=(g0.CFrame*gc1):ToObjectSpace(p.CFrame)})','if p:IsA("BasePart") then p.Anchored=true local o=(g0.CFrame*gc1):ToObjectSpace(p.CFrame) p.Size*=1.3 table.insert(gs,{p=p,o=CF(o.Position*1.3)*o.Rotation})')
s=s.replace('lamp(V(-7,9,-7),7,','lamp(V(-6,9,-8),3.4,').replace('lamp(V(7,3,-5),1.6,','lamp(V(7,4,-6),1.3,')
open('/tmp/claude-0/s/397983799441/scratchpad/story/icon_c.lua','w').write(s)
