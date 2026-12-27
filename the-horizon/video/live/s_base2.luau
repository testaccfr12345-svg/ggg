function S.base()
 local G=S.pad(46,-10,45,2,2) S.G=G
 for i=1,2 do for j=1,2 do G.found(i,j) end end
 S.piece("WoodDoorWall",G.wall(1,2,"s")) S.piece("WoodDoor",G.wall(1,2,"s")) S.piece("WoodWindowWall",G.wall(2,2,"s"))
 S.piece("WoodWindowWall",G.wall(2,2,"e")) S.piece("WoodWall",G.wall(2,1,"e")) S.piece("WoodWall",G.wall(1,2,"w")) S.piece("WoodWindowWall",G.wall(1,1,"w"))
 S.piece("WoodWindowWall",G.wall(1,1,"n")) S.piece("WoodWall",G.wall(2,1,"n"))
 for i=1,2 do S.piece("WoodRoof",G.roof(i,2,"s",1)) S.piece("WoodRoof",G.roof(i,1,"n",1)) end
end
function S.ship(x,z,yaw) local s=shared.Pirates.make(Vector3.new(O.X+x,-3.04+1.1,O.Z+z),math.rad(yaw),1.1) S.shipm=s return s end
