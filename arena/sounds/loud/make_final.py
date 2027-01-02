"""make_final.py : the final AKM and Desert Eagle, out of ../loud_a (make_loud.py) and one layer of ../loud_b. -> wav/
AKM bangs = loud_a untouched. Changed: hum at 310 Hz out, bright air of the hallway to the end, no hole behind a single shot, Desert Eagle pressed less"""
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))+'/work')
from kit import *
A='loud_a/'; OUT=F+'wav/'; X={}
FILL=((0,0),(.052,0),(.066,-1),(.078,1),(.096,1.2),(.104,3.5),(.125,2.8),(.15,0)) # the room answers a little earlier: a single shot has no hole behind it
FILL_OUT=((0,0),(.052,0),(.066,-1),(.078,1.5),(.096,1.5),(.104,1.),(.122,0),(.15,0))
WAKE=((0,0),(.096,0),(.104,15),(.12,7.5),(.14,1),(.16,0)) # the end tail opens just after the moment the next round of a burst would have come
def nohum(x,g,t0=.33,t1=.45,q=3.): return swap(x,bell(bell(x,310,g,q),335,-4 if g<-8 else 0,6),t0,t1)
def power(x,ms=70.): return uniform_filter1d((x*x).mean(1),int(ms*SR/1000))
def narrow(x,k): m=x.mean(1,keepdims=True); return m+(x-m)*k # left and right a little more alike, so one phone speaker does not cancel it
def air(x,b,want): # the bright part of the other hallway goes in where this one has lost its highs. want = (seconds, dB of 2 to 8 kHz under the total)
    b=np.pad(narrow(hp(b,1000,3),.6),((0,max(0,len(x)-len(b))),(0,0)))[:len(x)]; t=sec(x); tot=power(x); hf=power(bp(x,2000,8000)); bh=power(bp(b,2000,8000))
    need=np.clip(tot*lin(np.interp(t,*zip(*want)))**2-hf,0,None); g=np.sqrt(need/np.maximum(bh,1e-12)); g=np.minimum(g,lin(24))*np.clip((t-.32)/.15,0,1); return x+b*uniform_filter1d(g,int(.05*SR))[:,None]
def end(x,o): w=np.cos(np.linspace(0,np.pi/2,int(o*SR)))**2; x=x.copy(); x[-len(w):]*=w[:,None]; return x
def calm(x,*q): # single ringing lines down, from half a second on: (Hz, dB)
    y=x
    for f,g in q: y=bell(y,f,g,6)
    return swap(x,y,.4,.55)
def notick(x,*ts): return gain(x,[p for t in ts for p in((t-.008,0),(t-.003,-11),(t+.006,-11),(t+.016,0))]) if ts else x # small clicks in the echo
AIR=load('loud_b/in/ak_in_end.wav')
for i in range(1,6): X['ak_dry_%d'%i]=load(A+'dry/ak_dry_%d.wav'%i)
for i in(1,2,3): X['ak_in_%d'%i]=roof(gain(notick(nohum(load(A+'tails/ak_in_%d.wav'%i),-8),*((.569,1.008) if i==3 else ())),FILL))
for i in(1,2): X['ak_out_%d'%i]=roof(gain(load(A+'tails/ak_out_%d.wav'%i),FILL_OUT))
X['ak_in_end']=end(roof(gain(calm(air(nohum(load(A+"tails/ak_in_end.wav"),-10),AIR,((0,-5),(.4,-7),(.7,-9),(1.,-11),(1.5,-13),(2.2,-16),(3,-20))),(1746,-5),(560,-3)),WAKE)),.9)
X['ak_out_end']=roof(gain(load(A+'tails/ak_out_end.wav'),WAKE))
def eagle(where,i): # bang and room in one piece, only the last peaks are held down
    y=load(A+'dry/de_dry_%d.wav'%(i+1)); t=load(A+'tails/de_%s.wav'%where)[:,::(1,-1)[i]]; y=gain(y,((0,0),(.008,0),(.02,-2)))
    t=calm(nohum(t,-4,.5,.65),(480,-7),(779,-5)) if where=='in' else t
    if where=='out': t=bell(t,1500,2.5,.6) # a phone plays this part
    x=air(t,AIR,((0,-5),(.4,-7.5),(.7,-10),(1.,-12.5),(1.6,-15),(3,-22)))*.82 if where=='in' else gain(t,((0,0),(.33,0),(.45,3),(.7,3),(1.,1.5),(1.6,0)))*.9
    x[:len(y)]+=y; return roof(x)
for w in('in','out'):
    for i in(0,1): X['de_%s_%d'%(w,i+1)]=eagle(w,i)
if __name__=='__main__':
    for n,x in X.items(): save(OUT+n+'.wav',x); print('%-11s %.2fs TP %.2f  .1s %.1f  .4s %.1f'%(n,len(x)/SR,tp(x),lufs(x,.1),lufs(x,.4)))
    for n in('ak_in_end','ak_in_1','ak_in_2','ak_in_3','de_in_1'): print(n,'(from s, hum dB, 2-8k under total, level)',[(a,)+tuple(map(float,hum(X[n],a))) for a in(.15,.4,.55,.7,.85,1.,1.2,1.5,2.) if a+.35<len(X[n])/SR])
