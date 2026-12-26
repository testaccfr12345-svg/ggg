import math, random
def wob(points, amp=1.2, seed=0, closed=False, step=3):
    rnd=random.Random(seed)
    pts=points+([points[0]] if closed else [])
    out=[]
    ph1, ph2 = rnd.random()*6, rnd.random()*6
    total=0
    for i in range(len(pts)-1):
        (x1,y1),(x2,y2)=pts[i],pts[i+1]
        L=math.hypot(x2-x1,y2-y1); n=max(1,int(L/step))
        nx,ny=(-(y2-y1)/L,(x2-x1)/L) if L else (0,0)
        for k in range(n):
            t=k/n; total+=L/n
            o=amp*(math.sin(total*0.09+ph1)*0.7+math.sin(total*0.23+ph2)*0.3)
            out.append((x1+(x2-x1)*t+nx*o, y1+(y2-y1)*t+ny*o))
    if not closed: out.append(pts[-1])
    return out
def rrect(x,y,w,h,r,n=6):
    pts=[]
    for cx,cy,a0 in [(x+w-r,y+r,-90),(x+w-r,y+h-r,0),(x+r,y+h-r,90),(x+r,y+r,180)]:
        for k in range(n+1):
            a=math.radians(a0+90*k/n); pts.append((cx+r*math.cos(a),cy+r*math.sin(a)))
    return pts
def path(pts,closed=False):
    d='M'+' L'.join(f'{x:.1f},{y:.1f}' for x,y in pts)
    return d+(' Z' if closed else '')
def curve(p0,p1,p2,n=24):
    return [((1-t)**2*p0[0]+2*(1-t)*t*p1[0]+t*t*p2[0],(1-t)**2*p0[1]+2*(1-t)*t*p1[1]+t*t*p2[1]) for t in [i/n for i in range(n+1)]]
def figure(kind, colored, seed=1):
    ink='#2b2420' if colored else '#FFFFFF'
    sw=3.2 if colored else 3.6
    parts=[]
    def shape(pts,fill,s,closed=True,width=None,amp=1.1):
        w=width or sw
        p=wob(pts,amp,s,closed)
        f=fill if (colored and fill) else ('#000000' if fill else 'none')
        parts.append(f'<path d="{path(p,closed)}" fill="{f}" stroke="{ink}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>')
        p2=wob(pts,amp*1.3,s+50,closed)
        parts.append(f'<path d="{path(p2,closed)}" fill="none" stroke="{ink}" stroke-width="{w*0.45}" stroke-opacity="0.55" stroke-linejoin="round" stroke-linecap="round"/>')
    def line(pts,s,width=None,op=1):
        p=wob(pts,0.8,s,False)
        parts.append(f'<path d="{path(p)}" fill="none" stroke="{ink}" stroke-width="{width or sw}" stroke-opacity="{op}" stroke-linecap="round" stroke-linejoin="round"/>')
    skin='#E9BC93'; shirt='#6F8B5F' if kind=='m' else '#A3667E'; pants='#4A4038'; hair='#4A3322' if kind=='m' else '#5A3A24'
    if kind=='f':
        shape(curve((34,22),(30,95),(44,104))+[(80,104)]+curve((80,104),(90,95),(86,22)),hair,seed+1)
    shape(rrect(19,58,18,62,6),skin,seed+2); shape(rrect(83,58,18,62,6),skin,seed+3)
    shape(rrect(38,121,21,72,5),pants,seed+4); shape(rrect(61,121,21,72,5),pants,seed+5)
    shape(rrect(37,56,46,68,6),shirt,seed+6)
    line([(60,58),(60,70)],seed+7,width=2.2,op=0.6)
    shape(rrect(38,10,44,44,11),skin,seed+8)
    if kind=='m':
        shape([(36,26)]+curve((36,24),(40,4),(60,6))+curve((60,6),(82,4),(84,26))+[(78,18),(72,24),(66,16),(58,22),(52,15),(46,22),(40,17)],hair,seed+9,amp=0.9)
        shape(curve((40,38),(42,58),(60,60))+curve((60,60),(78,58),(80,38))+[(74,44),(60,47),(46,44)],hair,seed+10,amp=0.8)
        line(curve((53,49),(60,52),(67,49)),seed+11,width=2.2)
    else:
        shape([(36,30)]+curve((36,28),(38,4),(60,6))+curve((60,6),(82,4),(84,30))+[(78,22),(70,26),(62,18),(56,25),(48,20),(42,26)],hair,seed+9,amp=0.9)
        line(curve((53,44),(60,48),(67,44)),seed+11,width=2.2)
    for ex in (51,69):
        parts.append(f'<ellipse cx="{ex}" cy="35" rx="2.6" ry="3.2" fill="{ink}"/>')
    line([(47,28),(54,27)],seed+12,width=2); line([(66,27),(73,28)],seed+13,width=2)
    if colored:
        for i in range(4): line([(40+i*3,100+i*5),(50+i*3,92+i*5)],seed+20+i,width=1.6,op=0.35)
    return '<g>'+''.join(parts)+'</g>'
for kind in 'mf':
    for colored in (True,False):
        svg=f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 -2 120 200" width="1024" height="1024" preserveAspectRatio="xMidYMid meet">{figure(kind,colored)}</svg>'
        open(f'{kind}_{"color" if colored else "line"}.svg','w').write(svg)
print('ok')
