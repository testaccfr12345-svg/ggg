"""pack.py : wav/ -> loud_guns.ogg (stereo, 48 kHz) + pack.json. Starts are whole 0.05 s, at least 0.5 s of silence behind every sound"""
import os,sys,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))+'/work')
from kit import *
VOL=json.load(open(F+'work/volumes.json')) if os.path.exists(F+'work/volumes.json') else {}
N=['ak_dry_%d'%i for i in range(1,6)]+['ak_in_1','ak_in_2','ak_in_3','ak_in_end','ak_out_1','ak_out_2','ak_out_end','de_in_1','de_in_2','de_out_1','de_out_2']
vol=lambda n:next((v for k,v in VOL.items() if n.startswith(k)),1.)
P={};parts=[];at=0
for n in N:
    x=load(F+'wav/'+n+'.wav');parts.append((n,at,x));P[n]=dict(start=round(at/SR,2),length=round(len(x)/SR,3),volume=0);at=int(np.ceil((at+len(x)+.5*SR)/2400))*2400
y=np.zeros((at,2))
for n,a,x in parts: y[a:a+len(x)]=x
save(F+'loud_guns.ogg',y);z=load(F+'loud_guns.ogg');assert abs(len(z)-len(y))<=64,(len(z),len(y));z=np.pad(z,((0,64),(0,0)))
print('loud_guns.ogg %.2f s %.2f MB'%(len(y)/SR,os.path.getsize(F+'loud_guns.ogg')/1e6))
for (n,a,x),b in zip(parts,[q[1] for q in parts[1:]]+[at]):
    c=z[a:a+len(x)];m=lambda q:q.mean(1);lag=int(np.argmax(S.correlate(m(z[max(0,a-200):a+4800]),m(x[:4800]),'valid')))-min(a,200);P[n]['volume']=vol(n);P[n]['truepeak_dB']=round(tp(c),2)
    print('%-11s start %6.2f len %.3f vol %.3f  TP made %.2f, decoded %.2f  lag %d  error %.0f dB  silence peak %.0f dB'%(n,P[n]['start'],P[n]['length'],P[n]['volume'],tp(x),tp(c),lag,e(c-x,0,9)-e(x,0,9),20*np.log10(np.abs(z[a+len(x)+100:b-100]).max()+1e-9)))
json.dump(P,open(F+'pack.json','w'),indent=1)
