"""m1_houses.py houses|things MANIFEST IDS.json OUT PREFIX [names...]: Luau that loads the finished models into ServerStorage.Maps.Map_M1 (folder Houses / Things). Can be run again: a model that is there is replaced"""
import json,sys,os
kind,man,idf,out,pre=sys.argv[1:6]; only=set(sys.argv[6:]); m=json.load(open(man)); I=json.load(open(idf)); E=m['models']; E=E if isinstance(E,list) else list(E.values()); o=[]
def q(x): return '%.4f'%x
def cf(a): return 'CFrame.new(%s)'%','.join(q(float(x)) for x in a)
def key(p): return pre+os.path.splitext(os.path.basename(p))[0].replace('T_','',1)
n=0
for e in E:
    if only and e['name'] not in only: continue
    k=pre+os.path.splitext(os.path.basename(e['file']))[0]
    if k not in I: print('no id for',k); continue
    n+=1; M=[]
    ms=e['meshes']; ms=ms if isinstance(ms,list) else [dict(v,name=a) for a,v in ms.items()]
    for x in ms:
        t=x.get('textures') or (m.get('sets',{}).get(x.get('set') or '',{}) if kind=='things' else None) or {}
        t=t.get('files',t) if isinstance(t,dict) else {}
        g=lambda c:I.get(key(t[c])) if isinstance(t,dict) and t.get(c) else None
        M.append('["%s"]={%s}'%(x['name'],','.join(filter(None,['cf=%s'%cf(x['cframe']) if 'cframe' in x else None,'off=Vector3.new(%s)'%','.join(q(v) for v in x['offset']) if 'offset' in x else None,'C="%s"'%g('C') if g('C') else None,'N="%s"'%g('N') if g('N') else None,'R="%s"'%g('R') if g('R') else None,'mat="%s"'%x['material'] if x.get('material') else None,'col={%s}'%','.join(map(str,x['color'])) if x.get('color') else None,'tr=%s'%x['transparency'] if x.get('transparency') is not None else None,'alpha=true' if x.get('alpha') or x['name'].endswith('_Soot') else None,'neon={%s}'%','.join(map(str,x['neon'])) if x.get('neon') else None,'order=%s'%x['order'] if x.get('order') is not None else None,'size=Vector3.new(%s)'%','.join(q(v) for v in x['size'])]))))
    db=e.get('darkBox'); inst=e.get('instances')
    o.append('{name="%s",id=%s,cf=%s,meshes={%s}%s%s}'%(e['name'],I[k],cf(e['cframe']) if e.get('cframe') else 'nil',','.join(M),',dark={size=Vector3.new(%s),cf=%s,col={%s}}'%(','.join(map(q,db['size'])),cf(db['cframe']),','.join(map(str,db.get('color',[18,20,24])))) if db else '',(',shadow=true' if e.get('castShadow') else '')+(',attr={%s}'%','.join('%s=%s'%(a,json.dumps(b)) for a,b in e['attributes'].items()) if e.get('attributes') else '')+(',collide={%s}'%','.join('{at=Vector3.new(%s),size=Vector3.new(%s),yaw=%s}'%(','.join(map(q,c['at'])),','.join(map(q,c['size'])),c.get('yaw',0)) for c in e['collide']) if e.get('collide') else '')+',inst={%s}'%','.join(('{%s,"%s",%s}'%(cf(i['cframe']),i['id'],i.get('scale',1)) if isinstance(i,dict) else 'CFrame.new(%s)'%','.join(map(q,i[:3])) if len(i)==3 else cf(i)) for i in inst) if inst else ''))
open(out,'w').write('local KIND="%s"\nlocal LIST={\n%s\n}\n'%(kind,',\n'.join(o))+open(os.path.dirname(os.path.abspath(__file__))+'/m1/import.lua').read()); print(n,'models',os.path.getsize(out),'letters')
