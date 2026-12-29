# writes the tested camera and subtitle tables once, as Lua and as text for the spec
import film2 as F, json, os
OUT=os.environ.get('OUT','../player/')
o=['-- made by m1/cutscene/lab/table.py from the tested previs. do not type by hand','-- space: origin = middle of the roll door on the sidewalk, +z = street. world = CFrame.new(18.05, 0, -60) * local. room shots: origin = middle of the room floor','return {']
v=lambda p:'V(%s)'%', '.join(('%.2f'%x).rstrip('0').rstrip('.') if '.' in '%.2f'%x else '%d'%x for x in p)
txt=[]
for n in F.ORDER:
    d,K,h=F.CAM[n]; o.append('\t{ id = "%s", at = %.2f, len = %.2f, hand = %.2f, keys = {'%(n,F.START[n],d,h))
    for t,p,l,f in K: o.append('\t\t{ %.2f, %s, %s, %g },'%(t,v(p),v(l),f))
    o.append('\t} },'); txt.append((n,F.START[n],d,h,K))
o.append('}'); open(OUT+'Shots.lua','w').write('\n'.join(o).replace('return {','local V = Vector3.new\nreturn {',1)+'\n')
s=['return {']
for q in F.SUB:
    a,b,w,x=(q if not isinstance(q[0],str) else (F.START[q[0]]+q[1],F.START[q[0]]+q[2],q[3],q[4])); s.append('\t{ %.2f, %.2f, "%s", "%s" },'%(a,b,w,x))
s.append('}'); open(OUT+'Subs.lua','w').write('\n'.join(s)+'\n')
for n,a,d,h,K in txt: print(n,'%.1f'%a,d,h,' | '.join('%g: %s > %s f%g'%(t,','.join('%g'%x for x in p),','.join('%g'%x for x in l),f) for t,p,l,f in K))
print(F.TOTAL); print('\n'.join(s))
