"""shotcheck.py TAG : same shots, ammo, sounds and moments as the old scripts?"""
import json,sys,os
SC=['draw','fire1','burst','reload','empty','cancel','spam','movefire','moverl','switch']; bad=0
def L(p):
    d=json.load(open(p)); o={'shot':[],'ammo':[],'sound':[],'res':[]}
    for l in d['logs']:
        if l[1]=='remote' and l[2]=='shot': o['shot'].append(l[0])
        if l[1]=='attr' and l[2]=='Ammo': o['ammo'].append(l[3])
        if l[1]=='attr' and l[2]=='AmmoReserve': o['res'].append(l[3])
        if l[1]=='sound': o['sound'].append((l[0],str(l[2])[-6:]))
    return o
for g in (sys.argv[2].split(',') if len(sys.argv)>2 else ['AKM','USP','USPSD','DEAGLE','GOLD','R870','UZI']):
    for s in SC:
        a,b='runs/base/%s_%s.json'%(g,s),'runs/%s/%s_%s.json'%(sys.argv[1],g,s)
        if not(os.path.exists(a) and os.path.exists(b)): continue
        x,y=L(a),L(b); m=[]
        if [round(t,2) for t in x['shot']]!=[round(t,2) for t in y['shot']]: m.append('shots %d>%d last %s>%s'%(len(x['shot']),len(y['shot']),x['shot'][-1:],y['shot'][-1:]))
        if [v for v in x['ammo'] if v!='nil'][-3:]!=[v for v in y['ammo'] if v!='nil'][-3:]: m.append('ammo %s>%s'%(x['ammo'][-4:],y['ammo'][-4:]))
        if [v for v in x['res'] if v!='nil'][-2:]!=[v for v in y['res'] if v!='nil'][-2:]: m.append('reserve %s>%s'%(x['res'][-3:],y['res'][-3:]))
        A,B=[k for _,k in x['sound']],[k for _,k in y['sound']]
        if sorted(A)!=sorted(B): m.append('sounds %d>%d'%(len(A),len(B)))
        else:
            sx,sy=sorted(x['sound'],key=lambda q:(q[1],q[0])),sorted(y['sound'],key=lambda q:(q[1],q[0])); dt=max([abs(p[0]-q[0]) for p,q in zip(sx,sy)] or [0])
            if dt>0.05: m.append('sound moved by %.2f s: %s'%(dt,[(p[1],p[0],q[0]) for p,q in zip(sx,sy) if abs(p[0]-q[0])>0.05][:3]))
        if m: bad+=1; print('%-6s %-8s %s'%(g,s,' | '.join(m)))
print('SAME GAMEPLAY' if not bad else '%d differences'%bad)
