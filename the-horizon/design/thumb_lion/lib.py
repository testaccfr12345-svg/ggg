import sys
sys.argv=['s2.py','NONE',str(sys.argv[1]) if len(sys.argv)>1 else '960',sys.argv[2] if len(sys.argv)>2 else '16',sys.argv[3] if len(sys.argv)>3 else 'x.png',sys.argv[4] if len(sys.argv)>4 else '4']
_s=open('/tmp/claude-0/s/616169558719/scratchpad/thumb/s2.py').read().replace("exec(open(T+f'sc_{W_}.py').read())","")
exec(_s)
def armrot(d,tw=0):
    """euler for MN.rot so an arm that hangs down points along d (torso space, roblox axes)"""
    d=Vector(d).normalized(); c=math.asin(max(-1,min(1,d.x))); a=math.atan2(-d.z,-d.y); return (math.degrees(a),0,math.degrees(c))
ARM={}
def fingers(cam=(0,-1,0),skin=(.85,.54,.36),ln=(.34,.34),curl=(8,42),thumb={'Left Arm':1,'Right Arm':-1},w=.215,out=.06):
    """four blocky fingers laid over what the hand holds, on the side that looks at the camera, plus a thumb on the mouth side"""
    ms=MN.plain('fing',skin,.5,.06)
    for p,A in ARM.items():
        s_=1 if 'Right' in p else -1; f=-1 if (A.to_3x3()@Vector((0,0,-1))).dot(Vector(cam))>0 else 1
        for i in range(4):
            x=s_*.5+(i-1.5)*(w+.022); L=1-.13*abs(i-1.4)
            M=A@Matrix.Translation((x,-1.40,f*(.5-.105+out)))
            for a,c in zip(ln,curl):
                M=M@Matrix.Rotation(math.radians(-f*c*(-1)),4,'X') if False else M@Matrix.Rotation(math.radians(f*c),4,'X'); l=a*L
                q=MN.box([w,l+.07,.21],ms,.05); q.matrix_world=M@Matrix.Translation((0,-l/2,0)); M=M@Matrix.Translation((0,-l,0))
        t=thumb.get(p)
        if t: 
            M=A@Matrix.Translation((s_*.5+t*.42,-1.30,f*.18))@Matrix.Rotation(math.radians(t*18),4,'Z'); q=MN.box([.23,.62,.24],ms,.06); q.matrix_world=M@Matrix.Translation((0,-.26,0))
def posed(at,turn,pose,grips={},scale=1.,face=None):
    """grips: {'Left Arm':world point (Blender)}; arm is turned so its hand sits on the point; returns distance left over"""
    root=Matrix.Translation(Vector((-at[0],at[2],at[1])))@Matrix.Rotation(math.radians(turn),4,'Y')@Matrix.Scale(scale,4)@Matrix.Translation((0,3,0)); T_=Matrix.Translation(Vector(pose.get('sink',(0,0,0))))@MN.rot(*pose.get('Torso',(0,0,0))); W=R2B4@root@T_; pose=dict(pose)
    for p,g in grips.items():
        q=W.inverted()@Vector(g); d=q-Vector(MN.JOINT[p]); s_=1 if 'Right' in p else -1; J=Vector(MN.JOINT[p]); 
        # the middle of the arm is half a stud outside the joint: solve for the joint turn
        dd=d.copy()
        for _ in range(12):
            r=MN.rot(*armrot(dd)).to_3x3(); hand=r@Vector((s_*.5,-1.35,0)); dd=dd+(d-hand*(d.length/hand.length))*.7
        pose[p]=armrot(dd); ARM[p]=W@Matrix.Translation(J)@MN.rot(*pose[p]).to_4x4(); hand=MN.rot(*pose[p]).to_3x3()@Vector((s_*.5,-1.35,0)); print(p,'reach left',round((d-hand).length*scale,2),'dir',[round(x,1) for x in pose[p]])
    return man(at,turn,pose,scale=scale,face=face)
def skinpts(o,sp,part,bone,mn=.6):
    mdl=[m for m in CH[TPL] if P[m]['Name']==sp][0]; mp=[x for x in CH[mdl] if P[x].get('Name')==part][0]; me=readmesh(idn(P[mp]['MeshContent'])); i=[k for k,b in enumerate(me['bones']) if b['n']==bone][0]; w=np.where(me['si']==i,me['sw'],0).sum(1); return [o.matrix_world@o.data.vertices[k].co for k in np.where(w>mn)[0]]
