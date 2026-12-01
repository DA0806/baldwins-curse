#!/usr/bin/env python3
"""Local modeled 3D relics -> RGBA HUD/world/held sprites. No paid generations.
blender -b --python tools/render_relic_items.py -- --render
python3 tools/render_relic_items.py --pack
"""
import argparse,hashlib,json,math,sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
ART=ROOT/'Art/RelicItems'
NAMES=('vigil_blade','crusader_axe','mask_pilgrim','mask_penitent')


def mesh(name,verts,faces,mat):
 import bpy
 d=bpy.data.meshes.new(name);d.from_pydata(verts,[],faces);d.update()
 o=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(o);o.data.materials.append(mat)
 return o


def render(name):
 import bpy
 from mathutils import Vector
 from render_environment_v3 import material,block,beam,cylinder,scene,camera
 scene(512,256 if name in NAMES[:2] else 640)
 s=bpy.context.scene;s.render.resolution_x=768;s.render.resolution_y=256 if name in NAMES[:2] else 896
 m={
  'steel':material('Tempered steel',(.36,.43,.50),.34,.75),
  'edge':material('Honed edge',(.66,.72,.77),.27,.8),
  'copper':material('Aged copper',(.42,.18,.075),.51,.66),
  'dark':material('Blackened iron',(.07,.09,.12),.55,.45),
  'wood':material('Ashwood haft',(.19,.105,.045),.75),
  'leather':material('Dark wrapped leather',(.065,.035,.025),.85),
  'ivory':material('Worn carved ivory',(.64,.58,.43),.60),
 }
 if name=='vigil_blade':
  # Double edge lenticular blade: two visible facets meet at a forged ridge.
  stations=[(.34,.12),(.48,.135),(1.00,.115),(1.16,.07),(1.38,0)]
  vs=[]
  for x,w in stations:vs.extend([(x,0,-w),(x,-.055,0),(x,0,w),(x,.025,0)])
  fs=[]
  for i in range(len(stations)-1):
   for j in range(4):fs.append((i*4+j,i*4+(j+1)%4,(i+1)*4+(j+1)%4,(i+1)*4+j))
  o=mesh('Ridge forged short blade',vs,fs,m['steel']);o.data.materials.append(m['edge'])
  for face in o.data.polygons:face.material_index=1 if face.index%4==1 else 0
  beam('Leather grip',(.02,0,0),(.30,0,0),.085,.095,m['leather'])
  for x in [.05,.10,.15,.20,.25]:beam('Leather winding',(x,-.052,-.035),(x+.025,-.052,.035),.012,.012,m['copper'])
  beam('Curved crossguard',(.32,0,-.22),(.32,0,.22),.055,.08,m['copper'])
  for z in [-.22,.22]:block('Guard finial',(.30,0,z),(.09,.09,.055),m['copper'])
  block('Wheel pommel',(-.015,0,0),(.095,.12,.14),m['copper'],.035)
 elif name=='crusader_axe':
  beam('Ashwood haft',(-.10,0,0),(1.32,0,0),.075,.085,m['wood'])
  beam('Leather lower grip',(-.06,-.005,0),(.34,-.005,0),.10,.10,m['leather'])
  for x in [.0,.07,.14,.21,.28]:beam('Grip winding',(x,-.06,-.045),(x+.04,-.06,.045),.012,.01,m['copper'])
  # Axe head in a side plane, broad crescent on the upper side of the haft.
  outline=[(.95,-.06),(.92,.20),(.77,.40),(.91,.49),(1.12,.51),(1.34,.45),(1.45,.33),(1.37,.16),(1.21,.07),(1.19,-.06)]
  vs=[(x,y,z) for y in [-.055,.055] for x,z in outline];n=len(outline)
  fs=[tuple(range(n-1,-1,-1)),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
  o=mesh('Broad crescent iron axe head',vs,fs,m['steel']);b=o.modifiers.new('Honed axe bevel','BEVEL');b.width=.025;b.segments=3
  # Cutting edge follows the outer crescent; riveted eye is functional at the haft.
  for a,b in zip(outline[3:7],outline[4:8]):beam('Bright curved cutting edge',(a[0],-.065,a[1]),(b[0],-.065,b[1]),.035,.018,m['edge'])
  block('Forged eye collar',(1.05,-.005,.02),(.15,.16,.17),m['dark'],.025)
  for x in [1.0,1.1]:
   o=cylinder('Copper rivet',(x,-.10,.02),.025,.028,m['copper']);o.rotation_euler.x=math.pi/2
  block('Haft butt ferrule',(-.08,0,0),(.09,.12,.12),m['copper'],.025)
 else:
  penitent=name=='mask_penitent';nx,nz=64,84;verts=[];faces=[];indices={}
  # Curved face shell with actual openings, sculpted nose/cheeks and distinct jaw.
  for j in range(nz+1):
   z=-.66+j*1.32/nz
   if penitent:w=.51*(.30+.70*(z+.66)/1.32)**.52
   else:w=.52*max(0,1-(z/.72)**2)**.44
   for i in range(nx+1):
    x=(i/nx*2-1)*w
    y=.14*(x/.52)**2+.09*(z/.66)**2-.035
    y-=.15*math.exp(-(x/.075)**2-((z+.02)/.30)**2)
    y-=.035*math.exp(-((abs(x)-.27)/.13)**2-((z+.07)/.22)**2)
    indices[i,j]=len(verts);verts.append((x,y,z))
  for j in range(nz):
   for i in range(nx):
    a,b,c,d=[indices[k] for k in [(i,j),(i+1,j),(i+1,j+1),(i,j+1)]]
    x=sum(verts[k][0] for k in [a,b,c,d])/4;z=sum(verts[k][2] for k in [a,b,c,d])/4
    eye=(abs(abs(x)-.225)/.12)**2+((z-.16)/(.038 if penitent else .056))**2<1
    mouth=abs(x)<(.10 if penitent else .13) and abs(z+.32)<.018
    if not eye and not mouth:faces.append((a,b,c,d))
  o=mesh('Sculpted penitential mask' if penitent else 'Carved pilgrims mask',verts,faces,m['copper'] if penitent else m['ivory'])
  for p in o.data.polygons:p.use_smooth=True
  o.modifiers.new('Physical shell thickness','SOLIDIFY').thickness=.035
  # Raised brow and restrained forehead emblem survive reduction to pickup size.
  if penitent:
   beam('Central steel brow ridge',(0,-.085,.32),(0,-.03,.61),.038,.035,m['dark'])
   for sign in [-1,1]:beam('Angled heavy eyebrow',(sign*.09,-.025,.26),(sign*.39,.035,.31),.045,.04,m['dark'])
  else:
   o=cylinder('Copper pilgrim medallion',(0,-.015,.46),.105,.025,m['copper'],24);o.rotation_euler.x=math.pi/2
   for sign in [-1,1]:beam('Compass ray',(-.055*sign,-.037,.46),(.055*sign,-.037,.46),.018,.012,m['ivory'])
   beam('Compass vertical',(0,-.037,.40),(0,-.037,.52),.018,.012,m['ivory'])
  # Small strap eyelets are part of the sculptural object, not painted UI detail.
  for x in [-.48,.48]:
   o=cylinder('Strap eyelet',(x,.065,.11),.035,.032,m['dark'],12);o.rotation_euler.x=math.pi/2
 bpy.context.view_layer.update()
 if name in NAMES[:2]:camera((.65,-7,.14),(.65,0,.03),1.75)
 else:camera((.10,-7,.06),(0,0,0),1.58/ (768/896))
 s.render.filepath=str(ART/'renders'/f'{name}.png');bpy.ops.render.render(write_still=True)


def pack():
 from PIL import Image,ImageDraw,ImageFont
 from render_equipment_v2 import resize,fitted,save
 manifest={};grips={}
 for name in NAMES:
  im=Image.open(ART/'renders'/f'{name}.png').convert('RGBA')
  if name in NAMES[:2]:
   crop=im.crop(im.getchannel('A').getbbox());width=36 if name=='vigil_blade' else 44
   small=resize(crop,(width,max(1,round(crop.height*width/crop.width))))
   # Render crop starts at the pommel/haft butt. Grip fixed at x8,y16.
   left=2;grip_x=8
   # Place haft center by its known normalized z=0 projection, not silhouette center.
   center_row=max(range(small.height),key=lambda y:sum(small.getpixel((x,y))[3] for x in range(min(8,small.width))))
   out=Image.new('RGBA',(64,32));out.alpha_composite(small,(left,16-center_row))
   save(out,f'Sprites/Equipment/{name}.png',manifest);grips[name]=[8,16]
   rotated=im.rotate(45,resample=Image.Resampling.BICUBIC,expand=True)
   stem='Vigil_Blade' if name=='vigil_blade' else 'Crusader_Axe'
   save(fitted(rotated,(64,64),(48,48)),f'Sprites/Items/Weapons/{stem}.png',manifest)
   size=24 if name=='vigil_blade' else 28
   save(fitted(rotated,(size,size),(size-4,size-4)),f'Sprites/Items/World/{name}.png',manifest)
  else:
   stem='Pilgrim' if name=='mask_pilgrim' else 'Penitent'
   save(fitted(im,(64,64),(44,52)),f'Sprites/Items/Masks/Mask_{stem}.png',manifest)
   save(fitted(im,(20,24),(18,22)),f'Sprites/Items/World/{name}.png',manifest)
 (ART/'manifest.json').write_text(json.dumps({'method':'Local Blender mesh geometry, PBR surface materials, orthographic EEVEE render; no paid generation','paid_generations':0,'source':'tools/render_relic_items.py','equipment_grips':grips,'files':manifest},indent=2)+'\n')
 out=Image.new('RGB',(1000,640),'#151924');d=ImageDraw.Draw(out)
 for i,(rel,meta) in enumerate(manifest.items()):
  im=Image.open(ROOT/rel);im=im.resize((im.width*3,im.height*3),Image.Resampling.NEAREST);x=(i%4)*250+12;y=(i//4)*210+28
  out.paste(im,(x,y),im);d.text((x,y-18),Path(rel).stem,fill='#E5D6B3')
 out.save(ART/'review.png');print('Packed',len(manifest),'relic sprites')


def main():
 args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:];p=argparse.ArgumentParser();p.add_argument('--render',action='store_true');p.add_argument('--pack',action='store_true');p.add_argument('--name',choices=NAMES);a=p.parse_args(args)
 ART.mkdir(parents=True,exist_ok=True);(ART/'renders').mkdir(exist_ok=True)
 if a.render:
  for name in ([a.name] if a.name else NAMES):render(name)
 if a.pack:pack()
if __name__=='__main__':main()
