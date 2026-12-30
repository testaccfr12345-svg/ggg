from PIL import Image,ImageDraw,ImageFilter,ImageEnhance
g=Image.open('daily9.png').convert('RGB').crop((0,0,1920,1080)); e=Image.open('o_dH/f-29s.png').convert('RGB')
b=ImageEnhance.Brightness(g.filter(ImageFilter.GaussianBlur(11))).enhance(.6)
m=Image.new('L',g.size,0); ImageDraw.Draw(m).rounded_rectangle((317,227,1602,889),20,fill=255); b.paste(e,(0,0),m); b.save('daily11.png')
