from pathlib import Path
import struct
ROOT=Path(__file__).resolve().parents[1]
DATA=ROOT/'original'/'data'
def spe(file):
 d=(DATA/(file+'.spe')).read_bytes()
 i=10
 for _ in range(int.from_bytes(d[8:10],'little')):
  t,n=d[i:i+2];name=d[i+2:i+1+n].decode('latin1');i+=3+n
  size,off=struct.unpack_from('<II',d,i);i+=8
  yield name,t,d[off:off+size]

from PIL import Image, ImageFilter
out=ROOT/'source'
palette=next(b[2:] for n,t,b in spe('art/back/backgrnd') if n=='palette')
def bitmap(b,actor=False,threshold=65):
 w,h=struct.unpack_from('<HH',b)
 raw=b[4:4+w*h]
 im=Image.frombytes('P',(w,h),raw)
 im.putpalette(palette)
 gray=im.convert('L')
 if actor:
  mask=Image.frombytes('L',(w,h),raw).point(lambda p:255 if p else 0)
  result=Image.new('RGBA',(w+2,h+2))
  result.paste('white',(1,1,w+1,h+1),mask)
  result.paste('white',(0,0,w+2,h+2),result.getchannel('A').filter(ImageFilter.MaxFilter(3)))
  result.paste(gray.point(lambda p:255 if p>threshold else 0),(1,1),mask)
  return result,b[5+w*h]+1
 return gray

tiles={int(n.split()[0]):b for f in (DATA/'art/fore').glob('*.spe') for n,t,b in spe(f.relative_to(DATA).with_suffix('').as_posix()) if t==5 and n.split()[0].isdigit()}
back_tiles={int(n.split()[0]):bitmap(b) for f in sorted((DATA/'art/back').glob('*.spe')) for n,t,b in spe(f.relative_to(DATA).with_suffix('').as_posix()) if t==6 and n.split()[0].isdigit()}
layers={}
def backdrop(name,data,left,top,scene,mask):
 # Preserve the fractional scroll phase at the original crop origin.
 xm,xd,ym,yd=struct.unpack_from('<IIII',data['bg_scroll_rate'],1)
 ox,xp=divmod(left*30*xm,xd)
 oy,yp=divmod(top*15*ym,yd)
 w=min(400,scene.width)+(max(0,scene.width-400)*xm+xp)//xd
 h=240+((scene.height-240)*ym+yp)//yd
 bg=data['bgmap']
 cols,rows=struct.unpack_from('<II',bg)
 layer=Image.new('L',(w,h))
 for y in range(oy//30,(oy+h+29)//30):
  for x in range(ox//60,(ox+w+59)//60):
   num=struct.unpack_from('<H',bg,8+2*(y*cols+x))[0] if x<cols and y<rows else 0
   layer.paste(back_tiles[num],(60*x-ox,30*y-oy))
 path=out/('back-'+name+'.png')
 if not layer.getbbox() or mask.getextrema()[0]==255:
  path.unlink(missing_ok=True)
  return scene
 layer.convert('1').save(path)
 layers[name]=(xm,xd,ym,yd,xp,yp)
 result=scene.convert('RGBA')
 result.putalpha(mask)
 return result

def corridor(name,level_name,left,top,cols,rows):
 data={n:b for n,t,b in spe('levels/'+level_name)}
 level=data['fgmap']
 width,height=struct.unpack_from('<II',level)
 assert left+cols<=width and top+rows<=height
 scene=Image.new('L',(cols*30,rows*15))
 mask=Image.new("L",scene.size)
 walls=[]
 for y in range(rows):
  row=''
  for x,num in enumerate(struct.unpack_from(f'<{cols}H',level,8+2*((top+y)*width+left))):
   tile=tiles[num&16383]
   row+='#' if tile[457] else '.'
   mask.paste(Image.frombytes('L',(30,15),tile[4:454]).point(lambda v:255 if v else 0),(30*x,15*y))
   scene.paste(bitmap(tile),(30*x,15*y))
  walls.append(row)
 for y in range(scene.height):
  for x in range(scene.width):
   v=scene.getpixel((x,y))
   if name!="sector" and 90<=y<180: v=v if x%4==0 and y%4==0 else v//2
   edge=y%15==0 and walls[y//15][x//30]=='#' and walls[y//15-1][x//30]=='.'
   if edge: mask.putpixel((x,y),255)
   scene.putpixel((x,y),255 if edge or v>[32,135,170,80][x%2+2*(y%2)] else 0)
 backdrop(name,data,left,top,scene.convert('1'),mask).save(out/(name+'.png'))
 return walls

service_crop=(14,85,67,30)
walls=corridor('sector','level01',*service_crop)
grid=corridor('grid','level04',26,14,29,16)
sheet=Image.new('RGBA',(64*8,48*11))
torso_offsets={}
for name,base,count,start,first in [('cop','4wlk',10,0,1),('cop','stopped',1,10,1),('cop','jump_up',1,11,1),
                              ('coptop','4gma',24,12,1),('ant','awlk',10,36,1),
                              ('cop','jump_down',1,46,1),('cop','4jmp',3,47,3),('cop','stopped',5,50,2),
                              ('ant','dive',1,55,1),('ant','acff',1,56,1),
                              ('ant','asht',4,57,2),('ant','wait',3,61,1),
                              ('ant','ant',1,64,1),('ant','affc',2,65,1),('ant','acff',4,67,1),
                              ('ant','ajmp.pcx',1,71,1),('ant','awkc',10,72,1),('ant','cfire',3,82,1)]:
 archive={n:b for n,t,b in spe('art/'+name)}
 for i in range(count):
  key=base if base.startswith('jump_') or base in ('dive','ant','ajmp.pcx') else f'{base}{i+first:04}.pcx'
  im,cx=bitmap(archive[key],True)
  # cop.cpp aligns the torso with the unoutlined lower sprite.
  if name=='cop': torso_offsets[start+i+1]=29-(im.height-2)
  k=start+i
  # Keep the wide dive pose inside its atlas cell.
  sheet.paste(im,(k%8*64+max(0,32-cx),k//8*48+47-im.height))
sheet.save(out/'actors-table-64-48.png')
(out/'map.lua').write_text('walls = {\n'+''.join('  "'+r+'",\n' for r in walls)+'}\n')

# Relay hall. The raised decks are two tiles high, within a running jump.
def floor_row(x):
 return 10 if 16<=x<22 or 34<=x<40 or 51<=x<56 else 12

hall=Image.new('L',(1860,240))
relay=[]
for y in range(16):
 row=''
 for x in range(62):
  floor=floor_row(x)
  if x in (0,61) or y<3 or y>floor:
   num=28
  elif y==floor:
   num=26 if x%2 else 47
  elif y==3:
   num=211
  elif x%8 in (0,1):
   num=318 if x%8==0 else 352
  else:
   num=105 if y<8 else 127
  row+='#' if tiles[num][457] else '.'
  hall.paste(bitmap(tiles[num]),(30*x,15*y))
 relay.append(row)
for y in range(240):
 for x in range(1860):
  v=hall.getpixel((x,y))
  edge=y==floor_row(x//30)*15
  hall.putpixel((x,y),255 if edge or v>[45,145,180,90][x%2+2*(y%2)] else 0)
hall.convert('1').save(out/'relay.png')
with (out/'map.lua').open('a') as f:
 f.write('grid = {\n'+''.join('  "'+r+'",\n' for r in grid)+'}\n')
 f.write('relay = {\n'+''.join('  "'+r+'",\n' for r in relay)+'}\n')
flies=Image.new('RGBA',(48*5,40*2))
for i,(_,_,b) in enumerate(list(spe('art/flyer'))[:10]):
 im,cx=bitmap(b,True)
 flies.paste(im,(i%5*48+(48-im.width)//2,i//5*40+39-im.height))
flies.save(out/'flies-table-48-40.png')

# Locked arena, with one floor and a fixed camera.
arena=Image.new('L',(420,240))
for y in range(16):
 for x in range(14):
  num=28
  if y==11: num=26 if x%2 else 47
  elif 3<=y<=10 and 0<x<13:
   num=211 if y==3 else (318 if x%3==1 else 352 if x%3==2 else 105)
  arena.paste(bitmap(tiles[num]),(x*30,y*15))
arena=arena.crop((10,0,410,240))
for y in range(240):
 for x in range(400):
  v=arena.getpixel((x,y))
  arena.putpixel((x,y),255 if y==165 or v>[60,155,190,105][x%2+2*(y%2)] else 0)
arena.convert('1').save(out/'vault.png')
boss=Image.new('RGBA',(5*144,88))
for i,(_,_,b) in enumerate((entry for entry in spe('art/boss') if entry[1]==21 and entry[0]!='hidden')):
 im,_=bitmap(b,True)
 im=im.resize((im.width*2,im.height*2),Image.NEAREST)
 boss.paste(im,(144*i+(144-im.width)//2,86-im.height))
boss.save(out/'warden-table-144-88.png')

# Anchor the ant at its feet and center expanding blasts on the impact.
effects=Image.new('RGBA',(64*8,56*3))
for archive,prefix,count,start in [('ant','adib',9,0),('exp1','fire',7,9),('blowups','b1',7,16)]:
 frames={n:b for n,t,b in spe('art/'+archive)}
 for i in range(count):
  im,_=bitmap(frames[f'{prefix}{i+1:04}.pcx'],True,165 if prefix=='fire' else 65)
  k=start+i
  top=55-im.height if start==0 else (56-im.height)//2
  effects.paste(im,(64*(k%8)+(64-im.width)//2,56*(k//8)+top))
effects.save(out/'effects-table-64-56.png')

# Ordered radial masks. Transparent pixels preserve the scenery underneath.
bayer=((0,8,2,10),(12,4,14,6),(3,11,1,9),(15,7,13,5))
lights=Image.new('RGBA',(128*4,128))
for i,radius in enumerate((12,24,40,64)):
 for y in range(-radius,radius):
  for x in range(-radius,radius):
   falloff=1-(x*x+y*y)/(radius*radius)
   if falloff>0 and bayer[y%4][x%4]+0.5<6*falloff*falloff:
    lights.putpixel((128*i+64+x,64+y),(255,255,255,255))
lights.save(out/'lights-table-128-128.png')

# Two alternate weapon silhouettes, anchored exactly like the AUTO torso.
guns=Image.new('RGBA',(64*8,48*6))
tops={n:b for n,t,b in spe('art/coptop')}
for row,prefix in enumerate(('4gbf','4gre')):
 for i in range(24):
  im,cx=bitmap(tops[f'{prefix}{i+1:04}.pcx'],True)
  assert im.height<=47 and 0<=32-cx<=64-im.width
  guns.paste(im,(64*(i%8)+32-cx,48*(3*row+i//8)+47-im.height))
guns.save(out/'guns-table-64-48.png')

# Each entry selects a walkable run in the original foreground map.
# Map, first column, floor row, length, title, enemy pattern, gates, live floor strips.
# A = ant, F = diving flyer. Distances are relative to the left edge of the run.
rooms=[
 (0,33,46,20,"Intake","AAA",[],[310]),
 (2,68,32,19,"Lockdown","AAAA",[285],[]),
 (3,76,58,18,"Aerie","FAFA",[],[]),
 (5,25,79,20,"The Line","AAFAA",[],[210,420]),
 (6,76,90,17,"Switchyard","AAAA",[210,405],[]),
 (7,67,47,9,"Airlock","AA",[],[146]),
 (8,2,26,14,"Drop Zone","FFA",[],[240]),
 (9,10,29,21,"Cold Storage","AAAFA",[330],[]),
 (10,24,37,24,"Conduit","AFAFAA",[],[242,520]),
 (11,7,35,29,"Block Eleven","AAAAAAA",[260,535],[705]),
 (12,81,61,21,"Quarantine","FAFAA",[380],[185]),
 (13,2,20,8,"Choke Point","FA",[],[]),
 (14,108,118,21,"Blackout","AAAAAA",[235,488],[]),
 (15,37,34,12,"The Nest","FFA",[],[170]),
 (16,17,70,14,"Bulkhead","AAAA",[238],[]),
 (17,86,37,16,"Hot Zone","FAAA",[],[160,345]),
 (18,96,24,42,"Long March","AAFAAAFAAAA",[320,830],[530,1060]),
 (19,115,93,29,"Containment","FAFAAFA",[],[200,460,690]),
 (20,112,71,25,"Interlock","AAAAAAA",[224,460,660],[]),
 (21,83,36,10,"Antechamber","AAA",[],[156]),
]
assert {r[0] for r in rooms} | {1,4} == set(range(22))
with (out/'map.lua').open('a') as f:
 f.write('rooms = {\n')
 for number,x,y,length,title,pattern,gates,strips in rooms:
  name=f'room{number:02}'
  rows=corridor(name,f'level{number:02}',x,y-12,length,16)
  assert all(set(row)=={'.'} for row in rows[6:12]) and set(rows[12])=={'#'}
  def array(values):
   return '{'+','.join(map(str,values))+'}'
  f.write(f'  {{art="{name}",name="{title}",width={length*30},roof="{rows[5]}",wave="{pattern}",gates={array(gates)},strips={array(strips)}}},\n')
 f.write('}\n')
from opening import build_opening
build_opening(out,DATA,spe)

with (out/'map.lua').open('a') as f:
 f.write('layers = {\n')
 for key,(xm,xd,ym,yd,xp,yp) in layers.items():
  f.write(f'  {key}={{xm={xm},xd={xd},ym={ym},yd={yd},xp={xp},yp={yp}}},\n')
 f.write('}\n')

with (out/'map.lua').open('a') as f:
 f.write('torsoOffsets = {'+', '.join(f'[{i}]={v}' for i,v in torso_offsets.items())+'}\n')

# Original 24-way muzzle locations, relative to the character's feet.
import re
cop=(ROOT/'original/src/cop.cpp').read_text()
with (out/'map.lua').open('a') as f:
 for size in ('small','large'):
  block=cop.split('signed char '+size+'_fire_off[')[1].split('{',1)[1].split('}',1)[0]
  values=re.findall(r'-?\d+',re.sub(r'//.*','',block))
  assert len(values)==48
  f.write(size+'Muzzle = {'+', '.join(values)+'}\n')

from launcher import build_launcher
build_launcher(out,{n:b for n,t,b in spe('art/title')},sheet)

from weapon_audio import build_weapons
build_weapons(out)

from level_objects import hanging_ants
left,top,cols,rows=service_crop
entries={n:b for n,t,b in spe('levels/level01')}
with (out/'map.lua').open('a') as f:
 f.write('serviceAmbush = {\n')
 for x,y,sx,sy,rx,ry in hanging_ants(entries,left*30,top*15,cols*30,rows*15):
  f.write(f'  {{x={x},y={y},sx={sx},sy={sy},rx={rx},ry={ry}}},\n')
 f.write('}\n')

# HEALTH uses the single heart frame from art/ball.spe (powerup.lsp).
from level_objects import object_table
heart,cx=bitmap(next(b for n,t,b in spe('art/ball') if n=='heart'),True)
heart.save(out/'heart.png')
with (out/'map.lua').open('a') as f:
 f.write(f'heartAnchor = {{x={cx},y={heart.height-1}}}\nserviceHearts = {{\n')
 for obj in object_table(entries).values():
  x,y=obj['x']-left*30,obj['y']-top*15
  if obj['type']=='HEALTH' and 0<=x<cols*30 and 0<=y<rows*15:
   f.write(f'  {{x={x},y={y}}},\n')
 f.write('}\n')

# MBULLET_ICON20 in weapons.lsp uses the large bullet frame.
ammo,cx=bitmap(next(b for n,t,b in spe('art/chars/ammo') if n=='bullets_large'),True)
ammo.save(out/'ammo.png')
with (out/'map.lua').open('a') as f:
 f.write(f'ammoAnchor = {{x={cx},y={ammo.height-1}}}\nserviceAmmo = {{\n')
 for obj in object_table(entries).values():
  x,y=obj['x']-left*30,obj['y']-top*15
  if obj['type']=='MBULLET_ICON20' and 0<=x<cols*30 and 0<=y<rows*15:
   f.write(f'  {{x={x},y={y}}},\n')
 f.write('}\n')
