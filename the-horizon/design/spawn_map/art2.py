from PIL import Image, ImageFilter
import numpy as np
from scipy import ndimage as nd
S='/tmp/claude-0/s/616169558719/scratchpad/'
m=Image.open(S+'solo/map_paper.png').convert('RGB')
# full colour map, sharpened a little for the bigger size
big=m.resize((m.width*2,m.height*2),Image.LANCZOS).filter(ImageFilter.UnsharpMask(2.2,70,2)); big.save(S+'solo/map_big.png')
src=Image.open(S+'map/real_map.jpg').convert('RGB'); a=np.asarray(src).astype(float)
