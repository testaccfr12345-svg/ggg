from PIL import Image,ImageDraw,ImageFont
D='/tmp/claude-0/s/397983799441/scratchpad/ui3/'
F=ImageFont.truetype(D+'f/LondrinaSolid-Black.ttf',32)
def sheet(ids,o,W=900):
    H=round(W*414/896); g,t=22,46; s=Image.new('RGB',(W*2+g*3,(H+t+g)*((len(ids)+1)//2)+g),(38,37,36)); d=ImageDraw.Draw(s)
    for i,(k,n) in enumerate(ids):
        x,y=g+i%2*(W+g),g+i//2*(H+t+g); d.text((x+4,y+2),n,font=F,fill=(236,230,216)); s.paste(Image.open(D+f'out/{k}.png').convert('RGB').resize((W,H),Image.LANCZOS),(x,y+t))
    s.save(D+o,quality=90)
sheet([('B1','A  WORN CAR PAINT'),('B2','B  ONE BRUSH RING'),('B3','C  THICK PAINT'),('B4','D  ONLY A SHADOW')],'BUTTONS.jpg')
sheet([('O1','1  SENTENCE AT THE BOTTOM'),('O2','2  PAINTED ARROW'),('O3','3  GOLD STROKE'),('O4','4  TAPE'),('O5','5  RIGHT ON THE TARGET')],'OBJECTIVES.jpg')
