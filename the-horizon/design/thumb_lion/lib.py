import sys
sys.argv=['s2.py','NONE',str(sys.argv[1]) if len(sys.argv)>1 else '960',sys.argv[2] if len(sys.argv)>2 else '16',sys.argv[3] if len(sys.argv)>3 else 'x.png',sys.argv[4] if len(sys.argv)>4 else '4']
_s=open('/tmp/claude-0/s/616169558719/scratchpad/thumb/s2.py').read().replace("exec(open(T+f'sc_{W_}.py').read())","")
exec(_s)
def armrot(d,tw=0):
    """euler for MN.rot so an arm that hangs down points along d (torso space, roblox axes)"""
    d=Vector(d).normalized(); c=math.asin(max(-1,min(1,d.x))); a=math.atan2(-d.z,-d.y); return (math.degrees(a),0,math.degrees(c))
def posed(at,turn,pose,grips={},scale=1.,face=None):
    """grips: {'Left Arm':world point (Blender)}; arm is turned so its hand sits on the point; returns distance left over"""
    root=Matrix.Translation(Vector((-at[0],at[2],at[1])))@Matrix.Rotation(math.radians(turn),4,'Y')@Matrix.Scale(scale,4)@Matrix.Translation((0,3,0)); T_=Matrix.Translation(Vector(pose.get('sink',(0,0,0))))@MN.rot(*pose.get('Torso',(0,0,0))); W=R2B4@root@T_; pose=dict(pose)
    for p,g in grips.items():
        q=W.inverted()@Vector(g); d=q-Vector(MN.JOINT[p]); s_=1 if 'Right' in p else -1; J=Vector(MN.JOINT[p]); 
        # the middle of the arm is half a stud outside the joint: solve for the joint turn
        dd=d.copy()
        for _ in range(12):
            r=MN.rot(*armrot(dd)).to_3x3(); hand=r@Vector((s_*.5,-1.35,0)); dd=dd+(d-hand*(d.length/hand.length))*.7
        pose[p]=armrot(dd); hand=MN.rot(*pose[p]).to_3x3()@Vector((s_*.5,-1.35,0)); print(p,'reach left',round((d-hand).length*scale,2),'dir',[round(x,1) for x in pose[p]])
    return man(at,turn,pose,scale=scale,face=face)
def skinpts(o,sp,part,bone,mn=.6):
    mdl=[m for m in CH[TPL] if P[m]['Name']==sp][0]; mp=[x for x in CH[mdl] if P[x].get('Name')==part][0]; me=readmesh(idn(P[mp]['MeshContent'])); i=[k for k,b in enumerate(me['bones']) if b['n']==bone][0]; w=np.where(me['si']==i,me['sw'],0).sum(1); return [o.matrix_world@o.data.vertices[k].co for k in np.where(w>mn)[0]]
