from PIL import Image
import sys, kit_paths
T='../tex/'; O=Image.new('RGB',(1500,1300),(70,40,40))
for i,n in enumerate(('Painted','Half','Readable')): O.paste(Image.open(f'{T}P5_Name{n}_C.png').resize((900,338)),(0,i*345))
O.paste(Image.open(T+'P5_NamePainted_N.png').resize((590,221)),(905,0)); p=Image.open(T+'P5_Plastic_C.png').resize((590,590)); O.paste(p,(905,230),p); W=kit_paths.WORK+'/art/'
g=Image.open(W+'ghost.png').resize((900,124)); O.paste((205,203,193),(0,1040,900,1164)); O.paste(g,(0,1040),g); O.paste(Image.open(W+'whitewash.png').resize((590,408)).convert('RGB'),(905,830)); O.save(sys.argv[1])
