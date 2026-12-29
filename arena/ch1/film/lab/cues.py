# writes player/Cues.lua: when which sound plays. the words of section 9 of the spec, as data
SHOP={'radio':(11.2,3.7,-11)}
LONG=[ # name, from, to, loud, fade in, fade out, extra
('garage',0,63.05,.20,.1,0,'duck = { 43.1, 49.1, 0.5 }'),('radio',0,63.05,.10,.1,0,'at = V(11.2, 3.7, -11), duck = { 43.1, 63.05, 0.5 }'),('breath',26.6,59.6,.10,.6,0,None),('garage',67.6,75.6,.20,.05,.2,None),
('evening',75.6,80.6,.18,.2,0,None),('rain',77.0,80.6,.05,2.0,0,None),('rain',81.2,100.1,.55,2.0,.5,None),('fire',81.2,100.1,.70,2.0,.5,'at = V(0, 3, -10)'),('low_note',81.2,99.03,.25,3.0,.05,None),
('morning',100.8,113.75,.15,.6,.05,None),('room',114.8,135.3,.25,.3,0,None),('pulse',127.4,140.8,.18,3.0,0,'keep = true')]
H=[]
def h(name,loud,*ts,at=None,v=None): [H.append((round(t,3),name,round(loud*(v**i if v else 1),3),at)) for i,t in enumerate(ts)]
def every(a,b,s): r=[]; t=a; 
def seq(a,b,s):
    r=[]; t=a
    while t<=b+1e-6: r.append(t); t+=s
    return r
E=(1.5,3.0,-10.1); CAR=(-0.5,2,10.2); CARTT=(-3.4,3,-4.4); DOOR=(0,6,-.7); BENCH=(1.0,3,-9)
h('ratchet',.45,.25,.70,1.15,at=E); h('wrench_slip',.5,1.62,at=E); h('torch_click',.35,1.95); h('nut_creak',.25,2.6,4.1,5.6,at=E); h('zip_cut',.4,11.12,at=BENCH); h('metal_down',.35,12.28,at=BENCH)
h('car_arrive',.5,12.7,at=CAR); h('car_ticks',.12,17.05,at=CAR); h('car_door_open',.45,17.5,at=CAR); h('boot_heavy',.35,18.23,18.58,at=(-1.5,0,8)); h('car_door_shut',.4,20.1,at=CAR); h('torch_click',.3,20.2)
h('rolldoor_up',.8,23.80,at=DOOR); h('rolldoor_bang',1.0,24.22,at=DOOR); h('boot_heel',.35,*seq(26.9,31.0,.55),at=(-4.5,0,-2)); h('boot_giant',.4,27.2,28.0,28.9,at=(-3.4,0,0))
h('envelope_down',.3,32.35,at=CARTT); h('ring_tap',.35,33.41,33.83,34.25,at=CARTT); h('rag',.12,35.1,at=(-1.4,3.5,-5)); h('steel_slide',.3,39.3,40.0,at=CARTT); h('ring_touch',.3,41.25,at=CARTT)
h('boot_heel',.35,49.9,50.6,51.3,52.0,at=(-5,0,-5.3)); h('cord_creak',.25,*seq(50.1,62.8,.925),at=(-3.4,9.6,-5.2),v=.92); h('chain_thin',.2,54.1,at=(-1.8,4,-5.5)); h('tink',.3,56.22,at=(-1.8,4,-5.5)); h('breath_out',.12,62.3)
h('main_switch',.7,63.05,at=(-7.95,4.4,-1.6)); h('boot_heel',.35,63.4,63.95,64.5,at=(-1,0,3)); h('car_door_shut',.4,64.9,65.3,at=CAR); h('car_start',.4,65.5,at=CAR); h('car_leave',.5,66.0,at=CAR); h('main_switch',.4,67.6,at=(-7.95,4.4,-1.6)); h('wrench_rattle',.35,68.5,at=E)
h('rolldoor_down',.5,78.0,at=DOOR); h('steps_wet',.3,83.7,84.05,at=(10,0,24)); h('bag_drop',.5,84.63,at=(10,0,25)); h('can_roll',.35,84.65,84.78,at=(9.6,0,24.5)); h('steps_wet',.4,85.4,85.68,85.95,86.2,at=(9,0,24))
h('car_pass_wet',.55,86.6,at=(-1,2,25.4)); h('ring_tap',.3,87.8,88.22,88.64,at=(-1,3,27)); h('window_motor',.15,88.2,at=(-1,3,27)); h('steps_wet',.35,*seq(93.4,96.5,.31),at=(10,0,20)); h('heat_gust',.7,96.4,at=(0,4,0))
h('letter_dies',.3,*[97.76+i*(99.03-97.76)/8 for i in range(9)],at=(1.95,11.3,7.4))
h('torch_click',.3,103.8); h('steps_ash',.3,104.4,105.6,106.9); h('piano',.3,107.5,108.9,110.3); h('chain_ash',.3,111.2); h('torch_click',.35,113.75)
h('phone_on_wood',.5,121.0,at=(1.2,2,-2.4)); h('cup_rattle',.3,121.05,121.6,at=(.65,2.2,-3)); h('message',.3,123.4,127.2); h('buzz_hand',.4,127.2); h('chain_thin',.2,131.2); h('clasp',.25,132.4); h('hood',.2,133.5)
import os; OUT=os.environ.get('OUT','../player/')
if os.environ.get('V2'): # old film second -> new one; the lamp creaks from S12 + 1.0 to the click, the engine is heard from second 5 on (cutscene 0, sound 0.3)
    import film2 as F0; from v2times import new,A,LEN; OLD=[(n,s,F0.CAM[n][0]) for n,s in F0.START.items()]
    cr=[q for q in H if q[1]=='cord_creak'][0]; click=A['S15']+.45; H=[(new(t,OLD)[1],n,l,at) for t,n,l,at in H if n!='cord_creak']; H=[q for q in H if q[0] is not None]
    i=0
    while A['S12']+1.0+.925*i<click: H.append((round(A['S12']+1.0+.925*i,3),'cord_creak',round(.25*.92**i,3),cr[3])); i+=1
    e=lambda t:(lambda r:r if r is not None else None)(new(t,OLD)[1]); END=lambda b:{100.1:A['S22']+LEN['S22'],140.8:125.35,63.05:click}.get(b) or e(b)
    LONG=[(n,e(a),round(END(b),3),l,i_,u,(x.replace('43.1','%g'%e(43.1)).replace('49.1','%g'%e(49.1)).replace('63.05','%g'%click) if x and 'duck' in x else x)) for n,a,b,l,i_,u,x in LONG]
H.sort()
f=lambda x:('%.3f'%x).rstrip('0').rstrip('.')
o=['-- made by m1/cutscene/lab/cues.py = section 9 of cutscene.md. film seconds. loud: share of the roll door bang. at: shop space (S26 on: room space), nil = in your head','local V = Vector3.new','return {','\tlong = { -- name, from, to, loud, seconds to come in, seconds to go out (0 = cut dead)']
for n,a,b,l,i,u,x in LONG: o.append('\t\t{ name = "%s", from = %s, to = %s, loud = %s, fadeIn = %s, fadeOut = %s%s },'%(n,f(a),f(b),f(l),f(i),f(u),', '+x if x else ''))
o+=['\t},','\thits = { -- film second, name, loud, place']
for t,n,l,at in H: o.append('\t\t{ %s, "%s", %s%s },'%(f(t),n,f(l),', V(%s)'%', '.join(f(c) for c in at) if at else ''))
o+=['\t},','}','']
open(OUT+'Cues.lua','w').write('\n'.join(o))
names=sorted({q[1] for q in H}|{q[0] for q in LONG}); print(len(H),'hits',len(LONG),'long',len(names),'different sounds:',', '.join(names))
