from PIL import Image,ImageDraw,ImageFilter
g=Image.open('o_gen/f-28s.png').convert('RGB'); o=g.copy()
m=Image.new('L',(470,96),0); ImageDraw.Draw(m).rectangle((10,8,459,95),fill=255); m=m.filter(ImageFilter.GaussianBlur(4))
s=Image.new('RGB',(470,96)); s.paste(o.crop((955,984,1190,1080)),(0,0)); s.paste(o.crop((955,984,1190,1080)).transpose(Image.FLIP_LEFT_RIGHT),(235,0))
g.paste(s,(262,984),m); g.save('bar_bg.png'); g.crop((262,975,1262,1080)).save('bar_strip.png')
