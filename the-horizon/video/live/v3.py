import sys,os,json,glob,subprocess,numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
import v2
from v2 import S,A,W,H,FPS,SR,F,ease,shadowed,fade,load
RUN=S+'sc/live/run/';TAG=os.environ.get('TAGV','p')
G=(38,240,48);Y=(255,214,64);WH=(255,255,255);END=24.0
WD=json.load(open(S+'voice/words3.json'));T=[.10,2.20,5.00,6.10,8.20,9.50,11.70,13.60,15.00,16.30,17.95,19.30,20.80,22.50]
V=[load(S+f'voice/c_{i}.wav') for i in range(14)]
SH=[('f1',0,1.2),('q2',1.2,2.2),('q3',2.2,3.6),('f4',3.6,5),('q5',5,6),('f6',6,7.4),('f7',7.4,8.2),('f8',8.2,9.5),('q9',9.5,11.6),('f10',11.6,12.25),('f105',12.25,12.7),('f11',12.7,13.6),('q12',13.6,16.2),('f13',16.2,17.8),('q14',17.8,19.2),('f15',19.2,20.6),('q16',20.6,21.6),('q17',21.6,24)]
CAP=[(1,0,2,'YOU AND',()),(1,2,4,'YOUR FRIENDS',(1,)),(1,4,6,'WAKE UP',()),(1,6,9,'ON AN ISLAND',()),(1,9,11,'WITH NOTHING',(1,)),(2,0,3,'NOT EVEN SHOES',(2,)),(3,0,3,'SO YOU PUNCH',(2,)),(3,3,5,'A TREE',()),(3,5,8,"LIKE THAT'S NORMAL",(2,)),(4,0,3,'THEN A BEAR',(2,)),(4,3,5,'SHOWS UP',()),(5,0,3,'YOUR BEST FRIEND',()),(5,3,6,'LEAVES YOU BEHIND',(2,)),(6,0,3,'SO YOU CRAFT',()),(6,3,5,'A SPEAR',(1,)),(6,5,8,'BUILD A BASE',(2,)),(7,0,3,'AND FEEL LIKE',()),(7,3,5,'A KING!',(1,)),(8,0,3,'FOR FIVE SECONDS',()),(9,0,3,'BECAUSE HERE COME',()),(9,3,5,'THE PIRATES!',(1,)),(10,0,2,'AND YOUR',()),(10,2,4,'BEST FRIEND?',(1,)),(11,0,2,'ALREADY ON',()),(11,2,4,'THE RAFT',(1,)),(12,0,4,'THIS GAME IS CALLED',())]
at=lambda l,k:T[l]+WD[l][k][1]
def files():
    R=[]
    for n,a,b in SH:
        f=sorted(glob.glob(RUN+f'o_{n}{TAG}/rec/*.png'));t=np.array([int(os.path.basename(x)[:-4])/1e4 for x in f])
        if len(t):t=t-t[0]
        R.append((f,t))
    return R
def capim(txt,hot):
    f=F('Rubik_800',72);w=txt.split();d=ImageDraw.Draw(Image.new('L',(1,1)));L=d.textlength(txt,font=f)
    if L>560:f=F('Rubik_800',int(72*560/L))
    return shadowed([(x,Y if i in hot else WH) for i,x in enumerate(w)],f,8)
def build():
    C=[]
    for i,(l,a,b,tx,h) in enumerate(CAP):
        t1=at(CAP[i+1][0],CAP[i+1][1])-.02 if i+1<len(CAP) else 21.65
        C.append((at(l,a)-.03,min(t1,T[l]+WD[l][b-1][2]+.35))+capim(tx,h))
    f=F('Rubik_800',83);TI=[]
    for tx,cy in(([('ACTUALLY',WH),('GOOD',G)],304),([('ROBLOX',WH),('GAMES',WH)],385),([('TO',WH),('PLAY!',WH)],466)):
        im,c=shadowed(tx,f,8);TI.append((im,int(540-im.width/2),int(cy-c),im.width))
    E={k:Image.open(S+k+'.png').convert('RGBA').resize((122,122),Image.LANCZOS) for k in('cute','kiss')}
    ic=Image.open(A+'icon/Icon_TheHorizon_1024.png').convert('RGB').resize((340,340),Image.LANCZOS);m=Image.new('L',(340,340),0);ImageDraw.Draw(m).rounded_rectangle((0,0,339,339),40,fill=255);card=Image.new('RGBA',(340,340));card.paste(ic,(0,0),m)
    n1,c1=shadowed([('THE',WH),('HORIZON',Y)],F('Rubik_800',84),9);n2,c2=shadowed([('NOW',WH),('ON',WH),('ROBLOX',WH)],F('Rubik_800',62),8)
    return files(),C,TI,E,(card,n1,c1,n2,c2)
def frame(n,B):
    R,C,TI,E,K=B;t=n/FPS;i=max(k for k in range(len(SH)) if t>=SH[k][1]-1e-6);name,a,b=SH[i];f,tt=R[i]
    if len(f):im=Image.open(f[int(np.argmin(abs(tt-(t-a))))]).convert('RGB')
    else:im=Image.new('RGB',(W,H),(30,30,30))
    if im.size!=(W,H):im=im.resize((W,H),Image.LANCZOS)
    z=1+.05*max(0,1-(t-a)/.16) if i else 1
    if 15.0<=t<16.2:z=1.0+.10*(t-15.0)/1.2+.04
    if z>1:cw,ch=W/z,H/z;im=im.resize((W,H),Image.BICUBIC,box=((W-cw)/2,(H-ch)*.42,(W+cw)/2,(H-ch)*.42+ch))
    if 15.0<=t<16.2:im=Image.blend(im,im.convert('L').convert('RGB'),min(1,(t-15.0)/.1))
    im=im.convert('RGBA')
    if t<2.2:
        o=min(1,(2.2-t)/.12);dx=6 if t<.1 else 0
        for l,x,y,w in TI:im.alpha_composite(fade(l,o),(x,y))
        w=TI[2][3];wob=7*np.sin(t*7);im.alpha_composite(fade(E['cute'].rotate(wob,Image.BICUBIC),o),(int(540-w/2-102),406));im.alpha_composite(fade(E['kiss'].rotate(-wob,Image.BICUBIC),o),(int(540+w/2-20),406))
    for t0,t1,l,cy in C:
        if t0<=t<t1:im.alpha_composite(fade(l,min((t-t0)/.06+.35,1)),((W-l.width)//2,int((1000 if name in('f1','f4','f6','f7','f8','f13','f15','f105') else 1060)-cy)))
    if t>=21.7:
        q=ease((t-21.7)/.25);card,n1,c1,n2,c2=K;im.alpha_composite(fade(n1,q),((W-n1.width)//2,int(298-c1)));im.alpha_composite(fade(card,q),(370,int(365+20*(1-q))));q2=ease((t-22.45)/.2)
        if q2>0:im.alpha_composite(fade(n2,q2),((W-n2.width)//2,int(760-c2)))
    return im.convert('RGB')
def mix():
    n=int(END*SR);m=np.zeros(n);r=np.random.default_rng(3);x=np.arange(int(2.4*SR))/SR
    def put(a,t,g):s=max(0,int(t*SR));a=a[:n-s];m[s:s+len(a)]+=a*g
    boom=np.tanh(np.sin(2*np.pi*np.cumsum(46+60*np.exp(-x*22))/SR)*np.exp(-x*2.4)*2.8);boom/=abs(boom).max()
    KN='/tmp/claude-0/s/616169558719/scratchpad/kenney/x1/Audio/';pop=load(KN+'drop_002.ogg');pop/=abs(pop).max();wh=load(S+'fs/169867.mp3');wh/=abs(wh).max();pk=np.argmax(np.convolve(abs(wh),np.ones(1200),'same'))/SR;ws=wh[int((pk-.22)*SR):int((pk+.35)*SR)];ws=ws*np.hanning(len(ws))**.4
    def wood(f0,s=1):y=np.arange(int(.22*SR))/SR;h=np.sin(2*np.pi*f0*y)*np.exp(-y*38)+.6*np.sin(2*np.pi*f0*2.7*y)*np.exp(-y*60)+r.standard_normal(len(y))*np.exp(-y*120)*.5;return h/abs(h).max()*s
    def step(g=1):y=np.arange(int(.12*SR))/SR;h=np.convolve(r.standard_normal(len(y)),np.ones(9)/9,'same')*np.exp(-y*34)*np.minimum(1,y/.008);return h/abs(h).max()*g
    v=np.zeros(n)
    for a,t in zip(V,T):s=int(t*SR);a=a[:n-s];v[s:s+len(a)]+=a/np.sqrt((a[abs(a)>.01]**2).mean())*.14
    bed=load(S+'fs/531015.mp3')[int(6*SR):][:n];bed=bed/np.sqrt((bed**2).mean())*.02;e=np.ones(n);e[:int(.3*SR)]=np.linspace(.3,1,int(.3*SR));a,c=int(15.0*SR),int(16.2*SR);e[a:c]=.12
    for k in range(9):put(step(),.02+k*.125,.16)
    for k in range(6):put(step(),.8+k*.09,.22+.03*k)
    for _,a_,_ in SH[1:]:
        if a_ not in(15.0,):put(ws,a_-.2,.10)
    for k,tt in enumerate((6.1,6.65,7.2)):put(wood(150-8*k),tt+.05,.5)
    for k in range(8):put(step(),10.25+k*.12,.2*(.9**k))
    put(pop,12.1,.3);put(ws,12.2,.16)
    for k in range(13):put(wood(190+17*(k%5)),12.75+k*.057+.12,.26)
    put(boom,16.2,.42)
    for k in range(18):put(step(),16.25+k*.085,.13+.008*k)
    put(wood(90),21.33,.55);put(pop,21.7,.32);put(pop,22.5,.26)
    m+=v+bed*e;m=np.tanh(m*1.08);import soundfile as sf;sf.write(S+'out/mix3.wav',m.astype('f4'),SR)
if __name__=='__main__':
    a=sys.argv
    if a[1]=='mix':mix();sys.exit()
    B=build()
    if a[1]=='chk':
        q=[float(z) for z in a[2].split(',')];s=[frame(int(z*30),B).resize((270,480)) for z in q];o=Image.new('RGB',(274*min(9,len(s)),484*((len(s)+8)//9)));[o.paste(z,(j%9*274,j//9*484)) for j,z in enumerate(s)];o.save(S+'out/check3.jpg',quality=88);sys.exit()
    k,N=int(a[1]),int(a[2]);tot=int(END*FPS);p=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-c:v','libx264','-preset','veryfast','-crf','19','-pix_fmt','yuv420p','-threads','1',S+f'out/z{k}.mp4'],stdin=subprocess.PIPE)
    for n in range(tot*k//N,tot*(k+1)//N):p.stdin.write(frame(n,B).tobytes())
    p.stdin.close();print(k,'ok',p.wait())
