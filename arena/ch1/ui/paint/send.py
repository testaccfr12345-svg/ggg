from PIL import Image,ImageDraw,ImageFont
D='/tmp/claude-0/s/397983799441/scratchpad/ui3/'
F=ImageFont.truetype(D+'f/LondrinaSolid-Black.ttf',30)
N={'01':'SHOOTING, TALKING, OBJECTIVE','02':'FIST FIGHT','03':'GRAB THE GUN','04':'NEW OBJECTIVE','05':'MAIN MENU','06':'CHAPTERS','07':'PAUSE','08':'BLACK SCREEN','09':'LOADING','10':'MISSION DONE','11':'PHONE','12':'WEAPONS','13':'NOTE','14':'GETTING HIT'}
def sheet(ids,o,W=900):
    H=round(W*414/896); g,t=22,44; s=Image.new('RGB',(W*2+g*3,(H+t+g)*((len(ids)+1)//2)+g),(38,37,36)); d=ImageDraw.Draw(s)
    for i,k in enumerate(ids):
        x,y=g+i%2*(W+g),g+i//2*(H+t+g); d.text((x+4,y+2),f"{int(k)}  {N[k]}",font=F,fill=(236,230,216)); s.paste(Image.open(D+f'out/{k}.png').convert('RGB').resize((W,H),Image.LANCZOS),(x,y+t))
    s.save(D+o,quality=90)
sheet(['05','06','07','09','08','10'],'NEW_UI_menus.jpg'); sheet(['01','02','03','04','11','13','12','14'],'NEW_UI_playing.jpg')
