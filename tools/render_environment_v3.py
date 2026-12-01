#!/usr/bin/env python3
"""Render seamless abbey backgrounds and world props locally; no paid generations.

blender -b --python tools/render_environment_v3.py -- --render
python3 tools/render_environment_v3.py --pack
"""
import argparse
import hashlib
import importlib.util
import json
import math
import sys
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/'Art/Environment'
PROPS={'banner':('Atrio',32,32),'coffin':('Cripta',32,16),'candles':('Cripta',16,16),
       'chain':('Cripta',8,64),'niche_skulls':('Cripta',32,32),'lectern':('Capilla',16,32),
       'altar':('Capilla',48,32),'statue':('Capilla',32,64),'inscription':('Common',32,24)}


# Give stone and metal gentle surface variation that survives pixel reduction.
def material(name,color,rough=.8,metal=0,emission=0,noise=True):
 import bpy
 m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;p=n.get('Principled BSDF')
 p.inputs['Base Color'].default_value=(*color,1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 p.inputs['Emission Color'].default_value=(*color,1);p.inputs['Emission Strength'].default_value=emission
 if noise:
  tex=n.new('ShaderNodeTexNoise');tex.inputs['Scale'].default_value=7;tex.inputs['Detail'].default_value=2
  bump=n.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.20;bump.inputs['Distance'].default_value=.025
  m.node_tree.links.new(tex.outputs['Fac'],bump.inputs['Height']);m.node_tree.links.new(bump.outputs['Normal'],p.inputs['Normal'])
 return m


# A beveled solid creates structural highlights instead of drawn outlines.
def block(name,loc,scale,mat,bevel=.025):
 import bpy
 vertices=[(x*scale[0]/2,y*scale[1]/2,z*scale[2]/2) for x,y,z in [(-1,-1,-1),(-1,-1,1),(-1,1,-1),(-1,1,1),(1,-1,-1),(1,-1,1),(1,1,-1),(1,1,1)]]
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(vertices,[],[(0,4,6,2),(1,3,7,5),(0,1,5,4),(2,6,7,3),(0,2,3,1),(4,5,7,6)])
 o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o);o.location=loc;o.data.materials.append(mat)
 if bevel:
  b=o.modifiers.new('Worn stone edge','BEVEL');b.width=bevel;b.segments=2
 return o


# Round columns, candle wax and structural rings share a simple material primitive.
def cylinder(name,loc,radius,depth,mat,vertices=16):
 import bpy
 points=[(radius*math.cos(i*math.tau/vertices),radius*math.sin(i*math.tau/vertices),z*depth/2) for z in [-1,1] for i in range(vertices)]
 faces=[tuple(range(vertices-1,-1,-1)),tuple(range(vertices,vertices*2))]+[(i,(i+1)%vertices,(i+1)%vertices+vertices,i+vertices) for i in range(vertices)]
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(points,[],faces);o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o);o.location=loc;o.data.materials.append(mat)
 b=o.modifiers.new('Soft rim','BEVEL');b.width=min(.02,radius*.2);b.segments=2
 for p in o.data.polygons:p.use_smooth=True
 return o


# Connect two points with a finite rectangular course of stone or iron.
def beam(name,a,b,width,depth,mat):
 from mathutils import Vector
 a,b=Vector(a),Vector(b);o=block(name,(a+b)/2,(width,depth,(b-a).length),mat,width*.10)
 o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler();return o


# Build pointed arch courses from circular Gothic arcs, retaining small mortar joints.
def arch(x,y,spring,r,mat,width=.11):
 points=[]
 for i in range(17):
  theta=math.pi+(math.acos(-1/3)-math.pi)*i/16
  points.append((x+r*.5+r*1.5*math.cos(theta),y,spring+r*1.5*math.sin(theta)))
 points+= [(2*x-a,b,c) for a,b,c in points[-2::-1]]
 for i,(a,b) in enumerate(zip(points,points[1:])):
  from mathutils import Vector
  va,vb=Vector(a),Vector(b);d=(vb-va)*.035
  beam('Arch voussoir',va+d,vb-d,width,width*1.8,mat)


# Use infinite sun lights so repeating modules keep matching illumination at both edges.
def scene(width,height,transparent=True):
 import bpy
 bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.render.engine='BLENDER_EEVEE_NEXT'
 s.render.film_transparent=transparent;s.render.resolution_x=width*3;s.render.resolution_y=height*3;s.render.resolution_percentage=100
 s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA';s.view_settings.view_transform='Standard';s.view_settings.look='Medium High Contrast'
 world=bpy.data.worlds.new('Steel blue ambient');world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.35,.43,.56,1);world.node_tree.nodes['Background'].inputs[1].default_value=.6;s.world=world
 for energy,rotation,color in [(2.0,(.55,-.6,-.5),(1,.90,.77)),(.55,(1.0,.7,2.3),(.52,.7,1))]:
  bpy.ops.object.light_add(type='SUN');o=bpy.context.object;o.data.energy=energy;o.rotation_euler=rotation;o.data.color=color;o.data.angle=.15
 return s


# Camera width and level remain fixed for the parallax tile's whole modular scene.
def camera(loc,target,ortho):
 import bpy
 from mathutils import Vector
 bpy.ops.object.camera_add(location=loc);o=bpy.context.object;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler();o.data.type='ORTHO';o.data.ortho_scale=ortho;bpy.context.scene.camera=o


# A small restrained window light establishes depth without competing with checkpoints.
def window(x,y,z,w,h,dark,stone,warm,lit=False):
 block('Recess shadow',(x,y,z+h/2),(w,.04,h),dark,.005)
 arch(x,y-.04,z+h*.65,w/2,stone,.055)
 for dx in [-.26,0,.26]:
  if lit:block('Muted glass',(x+dx*w,y-.07,z+h*.50),(w*.18,.015,h*.62),warm,.002)
  block('Window mullion',(x+dx*w,y-.10,z+h*.5),(.025,.04,h*.8),stone,.003)


# Render a periodic far nave or a transparent closer arcade for each zone.
def background(zone,layer):
 import bpy
 scene(640,360,layer=='mid')
 stone=material('Blue limestone',(.16,.20,.27));edge=material('Worn arch stone',(.25,.30,.38))
 dark=material('Deep nave recess',(.055,.068,.10));warm=material('Distant amber glass',(.20,.095,.038),emission=.18,noise=False)
 marble=material('Cold chapel marble',(.25,.29,.34));iron=material('Blackened iron',(.06,.075,.095),metal=.35)
 mat=marble if zone=='Capilla' else stone
 if layer=='far':
  block('Far masonry',(5,1.8,2.8),(40,.7,7),mat,.02)
  # Periodic ashlar gives real stone depth without random single-pixel noise.
  for row in range(12):
   for col in range(-3,16):
    x=col*.85+(.425 if row%2 else 0)
    block('Ashlar joint',(x,1.39,row*.52),(.82,.055,.50),mat,.025)
  for x in [-2.5,0,2.5,5,7.5,10,12.5]:
   block('Recessed bay',(x,1.30,2.7),(1.9,.08,5.4),dark,.07)
   arch(x,1.18,3.45,.92,edge,.12)
   for dx in [-1.03,1.03]:
    block('Pier',(x+dx,1.08,2.1),(.22,.42,4.2),stone,.035)
    block('Pier capital',(x+dx,1.04,3.45),(.36,.48,.18),edge,.02)
   if zone=='Atrio':
    window(x,1.2,2.0,.52,1.25,dark,stone,warm,True)
    block('Horizontal cornice',(x,1.16,1.4),(2.5,.18,.13),edge,.02)
   elif zone=='Cripta':
    for rz in [.35,.95,1.55,2.15]:
     for dx in [-.52,0,.52]:
      block('Sepulchral niche',(x+dx,1.2,rz),(.40,.18,.40),stone,.025)
      block('Niche black opening',(x+dx,1.08,rz+.025),(.27,.025,.26),dark,.04)
   else:
    window(x,1.18,1.8,.86,2.2,dark,edge,warm,True)
    for rz in [1.9,2.4,2.9,3.4]:block('Glass lead bar',(x,1.02,rz),(.84,.03,.025),iron,.002)
 else:
  # Five repeatable foreground columns; empty bays keep the actors readable.
  for x in [-2,0,2,4,6,8,10,12]:
   for dx in [-.035,.035]:cylinder('Stone column shaft',(x+dx,0,1.65),.095,3.3,mat)
   block('Column foot',(x,0,.12),(.40,.45,.24),edge,.03)
   block('Column capital',(x,0,3.28),(.36,.42,.17),edge,.025)
   arch(x+1,.05,3.3,.93,edge,.12)
   if zone=='Cripta':
    for z in [.18,.45,.72]:block('Low funerary rail',(x+1,.18,z),(1.85,.22,.11),stone,.02)
    for dx in [.35,.70,1.05,1.4,1.75]:block('Rail baluster',(x+dx,.18,.45),(.08,.15,.7),stone,.012)
   if zone=='Capilla':
    block('Column marble collar',(x,-.01,1.8),(.26,.30,.10),edge,.012)
 camera((5,-15,2.8125),(5,0,2.8125),10)
 path=ART/'renders'/f'{zone}_{layer}.png';bpy.context.scene.render.filepath=str(path);bpy.ops.render.render(write_still=True)


# Model a single vertical pennant instead of the previous two-curtain silhouette.
def banner(m):
 import bpy
 mesh=bpy.data.meshes.new('Heavy woven pennant');verts=[];faces=[]
 for row in range(9):
  z=1.30-row*.145
  for col in range(5):
   x=-.35+col*.175;y=.035*math.sin(row*.7+col*.8)
   verts.append((x,y,z + (.10 if row==8 and col==2 else 0)))
 for row in range(8):
  for col in range(4):
   a=row*5+col;faces.append((a,a+1,a+6,a+5))
 mesh.from_pydata(verts,[],faces);o=bpy.data.objects.new('Single copper pennant',mesh);bpy.context.collection.objects.link(o);o.data.materials.append(m['cloth']);o.modifiers.new('Heavy fabric thickness','SOLIDIFY').thickness=.015
 beam('Banner hanging rod',(-.45,0,1.34),(.45,0,1.34),.055,.055,m['iron'])
 for x in [-.43,.43]:cylinder('Banner rod cap',(x,0,1.34),.05,.055,m['copper'])


# Build world props with volume and surface materials while preserving installed pixel sizes.
def prop(name):
 import bpy
 from mathutils import Vector
 scene(PROPS[name][1],PROPS[name][2])
 m={'stone':material('Carved limestone',(.22,.28,.36)),'edge':material('Pale stone edge',(.39,.46,.54)),
    'copper':material('Aged copper',(.40,.17,.075),metal=.48),'iron':material('Blackened iron',(.07,.09,.12),metal=.4),
    'wood':material('Dark oak',(.11,.065,.04)),'wax':material('Aged ivory wax',(.72,.64,.46)),
    'flame':material('Ember flame',(.9,.35,.07),emission=1.2,noise=False),'cloth':material('Tarnished copper cloth',(.29,.11,.065))}
 if name=='banner':banner(m)
 elif name=='coffin':
  block('Coffin body',(0,0,.22),(1.75,.75,.44),m['wood'],.07)
  block('Coffin beveled lid',(0,0,.47),(1.85,.81,.15),m['wood'],.07)
  for x in [-.56,.56]:block('Copper coffin band',(x,-.01,.34),(.075,.85,.56),m['copper'],.015)
  for x in [-.68,-.2,.2,.68]:cylinder('Copper rivet',(x,-.42,.36),.025,.025,m['copper'])
 elif name=='candles':
  for x,h in [(-.25,.66),(0,1.0),(.25,.79)]:
   cylinder('Candle wax',(x,0,h/2),.08,h,m['wax']);cylinder('Candle wick',(x,0,h+.04),.015,.08,m['iron'])
   bpy.ops.mesh.primitive_uv_sphere_add(segments=8,ring_count=4,radius=1,location=(x,0,h+.13));o=bpy.context.object;o.scale=(.055,.055,.14);o.data.materials.append(m['flame'])
  block('Candle iron tray',(0,0,.03),(.78,.38,.06),m['iron'],.03)
 elif name=='chain':
  for i in range(15):
   bpy.ops.mesh.primitive_torus_add(major_radius=.10,minor_radius=.022,major_segments=12,minor_segments=6,location=(0,0,i*.18+.1),rotation=(math.pi/2,0,0 if i%2==0 else math.pi/3))
   o=bpy.context.object;o.scale.z=1.35;o.data.materials.append(m['iron'])
 elif name=='niche_skulls':
  block('Stone niche surround',(0,.18,.65),(1.35,.40,1.35),m['stone'],.12)
  block('Deep niche recess',(0,-.05,.65),(1.05,.05,1.05),m['iron'],.1)
  for x,z in [(-.30,.32),(.30,.32),(0,.76)]:
   bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,radius=.23,location=(x,-.13,z));o=bpy.context.object;o.scale=(.8,.65,1);o.data.materials.append(m['wax'])
   for dx in [-.065,.065]:
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=.058,location=(x+dx,-.285,z+.015));bpy.context.object.data.materials.append(m['iron'])
   block('Skull jaw',(x,-.19,z-.18),(.22,.17,.12),m['wax'],.025)
 elif name=='lectern':
  block('Lectern foot',(0,0,.06),(.64,.58,.12),m['stone'],.04);block('Lectern shaft',(0,0,.54),(.18,.20,.96),m['stone'],.025)
  top=block('Sloping oak reading desk',(0,0,1.07),(.75,.62,.10),m['wood'],.025);top.rotation_euler.x=.30
  book=block('Ivory manuscript',(0,-.025,1.16),(.62,.46,.055),m['wax'],.015);book.rotation_euler.x=.30
  beam('Book spine',(0,-.25,1.10),(0,.20,1.24),.028,.03,m['copper'])
 elif name=='altar':
  block('Altar base',(0,0,.08),(1.80,.72,.16),m['stone'],.035);block('Carved altar body',(0,0,.45),(1.50,.60,.66),m['stone'],.04)
  block('Altar cornice',(0,0,.84),(1.92,.78,.16),m['edge'],.045)
  for x in [-.60,.60]:block('Altar inset pilaster',(x,-.34,.46),(.10,.10,.60),m['edge'],.02)
  bpy.ops.mesh.primitive_torus_add(major_radius=.13,minor_radius=.024,major_segments=16,minor_segments=6,location=(0,-.35,.48),rotation=(math.pi/2,0,0));bpy.context.object.data.materials.append(m['copper'])
  for x in [-.65,.65]:cylinder('Altar candle',(x,0,1.02),.04,.22,m['wax'])
 elif name=='inscription':
  slab=block('Carved memorial tablet',(0,0,.5),(1.5,.20,.95),m['stone'],.09)
  for i in range(5):
   x=-.48+i*.24;beam('Runic mark',(x,-.12,.29),(x+.04,-.12,.71),.025,.025,m['wax'])
   beam('Runic diagonal',(x-.07,-.12,.50),(x+.09,-.12,.58),.022,.022,m['wax'])
 elif name=='statue':
  helper_spec=importlib.util.spec_from_file_location('old_character_renderer',ROOT/'tools/render_characters.py');helper=importlib.util.module_from_spec(helper_spec);helper_spec.loader.exec_module(helper)
  rig=helper.load_character('custodio',ROOT/'Art/Meshy/prerendered/rigs/custodio/rigged_character.glb');rig.location.z=.25
  for o in bpy.context.scene.objects:
   if o.type=='MESH' and o.vertex_groups:
    o.data.materials.clear();o.data.materials.append(m['stone'])
  helper.hand_target(rig,'Right',Vector((-.10,-.25,1.02)));helper.hand_target(rig,'Left',Vector((.10,-.25,1.12)))
  block('Statue plinth',(0,0,.12),(.72,.60,.24),m['edge'],.035)
  beam('Statue sword',(0,-.27,.3),(0,-.27,1.07),.06,.045,m['edge']);beam('Statue sword guard',(-.17,-.27,1.05),(.17,-.27,1.05),.035,.04,m['edge'])
 bpy.context.view_layer.update()
 objects=[o for o in bpy.context.scene.objects if o.type=='MESH']
 dg=bpy.context.evaluated_depsgraph_get();pts=[o.matrix_world@v.co for o in objects for v in o.evaluated_get(dg).data.vertices]
 lo=Vector([min(v[i] for v in pts) for i in range(3)]);hi=Vector([max(v[i] for v in pts) for i in range(3)]);center=(lo+hi)/2
 w,h=PROPS[name][1:];aspect=w/h
 # A shallow side angle reveals tops and thickness without changing the game's side view.
 target=center;direction=Vector((.12,-1,.12)).normalized();span=max((hi.x-lo.x)*1.12,(hi.z-lo.z)*aspect*1.12)
 if aspect<1:span/=aspect  # Blender AUTO fits the longer image dimension in portrait.
 if name=='lectern':span*=1.12  # Leave room for the sloped desk's projected depth.
 camera(center+direction*max(5,span*4),center,span)
 path=ART/'renders'/f'{name}.png';bpy.context.scene.render.filepath=str(path);bpy.ops.render.render(write_still=True)


# Bake restrained far/mid values, retain transparency, and keep exact existing dimensions.
def pack():
 from PIL import Image,ImageDraw,ImageEnhance
 import numpy as np
 manifest={}
 for zone in ['Atrio','Cripta','Capilla']:
  for layer in ['far','mid']:
   src=ART/'renders'/f'{zone}_{layer}.png'
   if not src.exists():continue
   im=Image.open(src).convert('RGBA');im=im.convert('RGBa').resize((640,360),Image.Resampling.LANCZOS).convert('RGBA')
   a=np.array(im);rgb=a[:,:,:3].astype(float)/255;lum=rgb@np.array([.2126,.7152,.0722])
   # Cold stone volume stays behind the brighter actor layer.
   low=np.array([18,23,32]);high=np.array([44,55,70]) if layer=='far' else np.array([58,70,86])
   t=np.clip(lum*.95,0,1)[:,:,None];colors=low+(high-low)*t
   warm=(rgb[:,:,0]>rgb[:,:,2]*1.3)&(rgb[:,:,0]>rgb[:,:,1]*1.3)
   colors[warm]=colors[warm]*np.array([1.18,.94,.76])
   a[:,:,:3]=np.clip(colors,0,255).astype('uint8');a[:,:,3]=np.where(a[:,:,3]>100,255,0)
   if layer=='far':a[:,:,3]=255
   # Equalize the outer columns to guarantee a seamless horizontal repeat.
   for x in range(3):
    edge=((a[:,x,:3].astype(int)+a[:,-1-x,:3].astype(int))//2).astype('uint8');a[:,x,:3]=edge;a[:,-1-x,:3]=edge
   dest=ROOT/'Sprites/Environment'/zone/f'bg_{layer}.png';Image.fromarray(a).save(dest);manifest[str(dest.relative_to(ROOT))]={'size':[640,360],'sha256':hashlib.sha256(dest.read_bytes()).hexdigest()}
 for name,(zone,w,h) in PROPS.items():
  if not (ART/'renders'/f'{name}.png').exists():continue
  im=Image.open(ART/'renders'/f'{name}.png').convert('RGBA');im=im.convert('RGBa').resize((w,h),Image.Resampling.LANCZOS).convert('RGBA');alpha=im.getchannel('A').point(lambda a:255 if a>100 else 0);im.putalpha(alpha)
  if name not in ('banner','chain'):
   box=im.getbbox();piece=im.crop(box);im=Image.new('RGBA',(w,h));im.alpha_composite(piece,((w-piece.width)//2,h-piece.height))
  elif name=='chain':
   box=im.getbbox();piece=im.crop(box);im=Image.new('RGBA',(w,h));im.alpha_composite(piece,((w-piece.width)//2,0))
  if name=='banner':
   d=ImageDraw.Draw(im);d.line([(14,21),(18,24),(14,27)],fill='#E5D6B3',width=1)
  dest=ROOT/'Sprites/Environment'/zone/f'{name}.png';im.save(dest);manifest[str(dest.relative_to(ROOT))]={'size':[w,h],'sha256':hashlib.sha256(dest.read_bytes()).hexdigest()}
 (ART/'manifest.json').write_text(json.dumps({'method':'local Blender geometry + Meshy custodian rig reused for stone statue','paid_generations':0,'files':manifest},indent=2)+'\n')
 out=Image.new('RGB',(1280,1080),'#151924')
 for i,zone in enumerate(['Atrio','Cripta','Capilla']):
  far=Image.open(ROOT/'Sprites/Environment'/zone/'bg_far.png').convert('RGBA');mid=Image.open(ROOT/'Sprites/Environment'/zone/'bg_mid.png').convert('RGBA');far.alpha_composite(mid);out.paste(far,(0,i*360));ImageDraw.Draw(out).text((650,i*360+15),zone,fill='#E5D6B3')
  x,y=660,i*360+55
  for name,(z,w,h) in PROPS.items():
   if z not in (zone,'Common'):continue
   im=Image.open(ROOT/'Sprites/Environment'/z/f'{name}.png');scale=3;im=im.resize((w*scale,h*scale),Image.Resampling.NEAREST)
   if x+im.width>1270:x=660;y+=100
   out.paste(im,(x,y),im);ImageDraw.Draw(out).text((x,y+im.height+3),name,fill='#E5D6B3');x+=im.width+25
 out.save(ROOT/'docs/environment_v3/review.png')
 print('Installed',len(manifest),'environment assets')


# Render sources independently from conversion so the output remains reproducible.
def main():
 args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:];p=argparse.ArgumentParser();p.add_argument('--render',action='store_true');p.add_argument('--pack',action='store_true');p.add_argument('--name');o=p.parse_args(args);ART.mkdir(parents=True,exist_ok=True);(ART/'renders').mkdir(exist_ok=True)
 if o.render:
  if o.name:
   if o.name in PROPS:prop(o.name)
   else:zone,layer=o.name.split('_');background(zone,layer)
  else:
   for zone in ['Atrio','Cripta','Capilla']:
    for layer in ['far','mid']:background(zone,layer)
   for name in PROPS:prop(name)
 if o.pack:pack()


if __name__=='__main__':main()
