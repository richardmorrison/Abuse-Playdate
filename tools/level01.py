"""Build the standalone Playdate Level 01 traversal bundle from the local SPEC files."""
import struct
import tempfile
import subprocess
from zipfile import ZipFile, ZIP_DEFLATED
from pathlib import Path
from shutil import copyfile, copytree
from PIL import Image, ImageFilter, ImageDraw, ImageChops
from campaign import ROOT, DATA, spe
from contact import contact_data
from level_objects import object_table, local_values, trap_circuit


VERSION="0.84"


def shade_scenery(gray, gain, landmarks=()):
    """Bake the original metalwork into one-bit shadow and reflected light."""
    # A raised rim picks up light; the plane immediately below stays dark.
    smooth = gray.filter(ImageFilter.BoxBlur(0.6))
    relief = ImageChops.subtract(smooth, smooth.filter(ImageFilter.BoxBlur(2)))
    body = smooth.point(lambda value: max(0, min(255, round((value-20)*gain))))
    tones = ImageChops.add(body, relief.point(lambda value: min(255, value*6)))
    if landmarks:
        # Work in world coordinates at quarter resolution so light passes
        # smoothly across tiles and across the final 600 x 450 chunk edges.
        light = Image.new('L', ((gray.width+3)//4,(gray.height+3)//4), 145)
        pen = ImageDraw.Draw(light)
        for x,y in landmarks:
            cx,cy = x//4,(y-32)//4
            pen.ellipse((cx-25,cy-9,cx+25,cy+9), fill=255)
        light = light.filter(ImageFilter.GaussianBlur(5))
        tones = ImageChops.multiply(tones,light.resize(gray.size,Image.Resampling.BILINEAR))
    return tones.convert('1', dither=Image.Dither.FLOYDSTEINBERG)


def ink_material(name):
    """Lift shadow midtones, then diffuse them across the complete material."""
    gray = Image.open(ROOT/'art/level01'/name).convert('L')
    tones = gray.point(lambda value: round(255*(value/255)**0.62))
    return tones.convert('1', dither=Image.Dither.FLOYDSTEINBERG)


def build_preview_steel(dest):
    """One repeatable bay shared by the Level 02 excerpt and traversal rooms."""
    bay = Image.open(ROOT/'art/level01/service-bay.png').convert('L')
    bay = ImageChops.offset(bay,-143,-526)
    wall = Image.new('L',(420,240))
    wall.paste(bay.crop((0,20,420,89)),(0,20))
    # Restrict reflected light to the top of the playable lane. Keep its
    # lower half dark for the player, enemies and movement markers.
    insets = Image.open(ROOT/'art/level01/corridor-insets.png').convert('L')
    insets = ImageChops.offset(insets,-330,-615)
    wall.paste(insets.point(lambda v:v*0.75),(14,94))
    wall.paste(bay.crop((0,92,150,136)).point(lambda v:v*0.58),(260,94))
    wall.paste(bay.crop((0,45,420,100)),(0,185))
    tones = wall.point(lambda v:round(255*(v/255)**0.62))
    tones.convert('1',dither=Image.Dither.FLOYDSTEINBERG).save(dest/'short-steel.png')


def mark_terrain_edges(scene, opacity, solid):
    """Outline only solid pixels next to open space, including sloping surfaces."""
    width, height = solid.size
    # The runner treats coordinates beyond the level bounds as solid.
    padded = Image.new('L', (width+2,height+2), 255)
    padded.paste(solid,(1,1))
    interior = solid.copy()
    for dx,dy in ((0,-1),(-1,0),(1,0),(0,1)):
        neighbor = padded.crop((1+dx,1+dy,width+1+dx,height+1+dy))
        interior = ImageChops.darker(interior,neighbor)
    edge = ImageChops.subtract(solid,interior)
    # One dark pixel separates the white contact line from textured masonry.
    surround = edge.filter(ImageFilter.MaxFilter(3))
    scene.paste(0,mask=surround)
    scene.paste(255,mask=edge)
    opacity.paste(255,mask=surround)


def hazards(entries):
    objects = object_table(entries)
    values = local_values(entries['lvars'], len(objects))
    controls, actors = {}, {}

    def field(name, index):
        raw = entries[name]
        fmt = ('<B', '<H', '<i')[raw[0]]
        return struct.unpack_from(fmt, raw, 1+(index-1)*struct.calcsize(fmt))[0]

    for index, obj in objects.items():
        if obj['type'] not in ('BOLDER', 'SPRAY_GUN'):
            continue
        source, = obj['links']
        trigger = objects[source]
        node = dict(x=trigger['x'], y=trigger['y'])
        if trigger['type'] == 'SWITCH':
            node.update(toggle=1)
        elif trigger['type'] == 'SENSOR' and not field('hp', source) and values[source] == [0]:
            node.update(rx=trigger['xvel'], ry=trigger['yvel'],
                        offX=field('xacel', source), offY=field('yacel', source))
        else:
            raise ValueError(f'Unsupported hazard input {source}')
        controls[source] = node
        actor = dict(x=obj['x'], y=obj['y'], source=source, hp=field('hp', index))
        if obj['type'] == 'BOLDER':
            actor.update(vx=obj['xvel'], vy=obj['yvel'])
        else:
            delay, _, low, high, speed, angle = values[index]
            if obj['aitype'] not in (0,1) or not 0 <= low <= high < 360 or speed <= 0:
                raise ValueError(f'Unsupported spray gun {index}')
            actor.update(delay=delay, low=low, high=high, speed=speed,
                         angle=angle, ammo=obj['aitype'])
        actors[index] = actor
    return sorted(controls.items()), sorted(actors.items())


def build(out):
    entries = {n:b for n,t,b in spe('levels/level01')}
    controls, actors = hazards(entries)
    palette = next(b[2:] for n,t,b in spe('art/back/backgrnd') if n=='palette')

    def gray(data):
        w,h = struct.unpack_from('<HH',data)
        im = Image.frombytes('P',(w,h),data[4:4+w*h])
        im.putpalette(palette)
        return im.convert('L')

    tiles = {int(n.split()[0]):b for path in sorted((DATA/'art/fore').glob('*.spe'))
             for n,t,b in spe(path.relative_to(DATA).with_suffix('').as_posix())
             if t==5 and n.split()[0].isdigit()}
    raw = entries['fgmap']
    width,height = struct.unpack_from('<II',raw)
    assert (width,height)==(100,120)
    scene = Image.new('L',(width*30,height*15))
    opacity = Image.new('L',scene.size)
    xm,xd,ym,yd=struct.unpack_from('<IIII',entries['bg_scroll_rate'],1)
    if not xd or not yd:
        raise ValueError('Invalid background scroll rate')
    bw=400+(scene.width-400)*xm//xd
    bh=240+(scene.height-240)*ym//yd
    back=Image.new('L',(bw,bh))
    bg=entries['bgmap']
    columns,lines=struct.unpack_from('<II',bg)
    # The supplied atlas manifest places city IDs 40–70 in five columns
    # with a one-pixel gutter. Tile zero is its own 60 x 30 image.
    city = Image.open(ROOT/'art/city.png').convert('L')
    background = {0: Image.open(ROOT/'art/backgrnd.png').convert('L')}
    for index in range(31):
        x, y = (index % 5)*61, (index // 5)*31
        background[40+index] = city.crop((x,y,x+60,y+30))
    for row in range((bh+29)//30):
        for col in range((bw+59)//60):
            assert row<lines and col<columns
            number=struct.unpack_from('<H',bg,8+2*(row*columns+col))[0]
            back.paste(background[number],(60*col,30*row))
    shade_scenery(back, 1.12).save(out/'backdrop.png')
    # Material patches use the original tile masks. Their larger repeating
    # artwork is registered to world cells before the room images are cut.
    bay = ink_material('service-bay.png')
    insets = ink_material('corridor-insets.png')
    rail = ink_material('upright.png')
    assert all(im.width % 30 == 0 and im.height % 15 == 0 for im in (bay, insets))
    assert rail.width == 18 and rail.height % 15 == 0
    painted_cells = []
    solid = Image.new('L', scene.size)
    collision_tiles = {}
    shapes, cells = {}, []
    rows = []
    for y in range(height):
        row = ''
        ids = []
        for x,num in enumerate(struct.unpack_from('<100H',raw,8+y*200)):
            tile_id = num & 16383
            tile = tiles[tile_id]
            count = tile[457]
            outline = tile[458:458+2*count]
            if outline not in shapes:
                bitmap = Image.new('1',(30,15))
                if count:
                    ImageDraw.Draw(bitmap).polygon(list(outline), fill=1)
                collision_tiles[outline] = bitmap.convert('L')
                shapes[outline] = [sum(bool(bitmap.getpixel((i,j))) << i for i in range(30))
                                   for j in range(15)]
            if count:
                solid.paste(collision_tiles[outline], (30*x,15*y))
            ids.append(list(shapes).index(outline)+1)
            mask = Image.frombytes("L",(30,15),tile[4:454]).point(lambda v:255 if v else 0)
            opacity.paste(mask,(30*x,15*y))
            scene.paste(gray(tile),(30*x,15*y),mask)
            if tile_id in (10,11,28,230,231,232,233,234,235,236):
                painted_cells.append((tile_id, x, y))
            row += '#' if tile[457] else '.'
        rows.append(row)
        cells.append(ids)
    # Two pixels per column would disappear under the system menu at the edges.
    overview=Image.new('1',(180,120))
    for y,row in enumerate(rows):
        for x,tile in enumerate(row):
            if tile=='.':
                overview.paste(255,(x*180//width,y,(x+1)*180//width,y+1))
    overview.save(out/'overview.png')
    # Keep the texture of the original masonry and highlight collision edges.
    objects = object_table(entries)
    landmarks = [(obj['x'],obj['y']) for obj in objects.values()
                 if obj['type'] in ('SWITCH','RESTART_POSITION','NEXT_LEVEL','TELE_BEAM')]
    scene = shade_scenery(scene, 2.0, landmarks)
    for tile_id,x,y in painted_cells:
        pos = (30*x,15*y)
        if tile_id in (10,11):
            panel = Image.new('1',(30,15))
            v = pos[1] % rail.height
            panel.paste(rail.crop((0,v,rail.width,v+15)),(3 if tile_id==10 else 9,0))
        else:
            sheet = bay if tile_id==28 else insets
            u = pos[0] % sheet.width
            v = pos[1] % sheet.height
            panel = sheet.crop((u,v,u+30,v+15))
        scene.paste(panel,pos)
    mark_terrain_edges(scene, opacity, solid)
    scene=scene.convert('RGBA')
    scene.putalpha(opacity)
    for y in range(4):
        for x in range(5):
            scene.crop((600*x,450*y,600*x+600,450*y+450)).save(out/f'room{x}_{y}.png')

    with (out/'level.lua').open('w') as f:
        f.write(contact_data())
        f.write('scroll={xm=%d,xd=%d,ym=%d,yd=%d}\n'%(xm,xd,ym,yd))
        for name,items in [('inputs',controls),('actors',actors),
                           ('upperDoors',trap_circuit(entries,0,0,True)),
                           ('upperHatches',trap_circuit(entries,0,0))]:
            f.write(name+'={\n')
            for i,node in items:
                f.write(' {id='+str(i)+','+','.join(f'{k}={v}' for k,v in node.items())+'},\n')
            f.write('}\n')
        f.write('terrain={\n'+''.join(f'"{row}",\n' for row in rows)+'}\n')
        for name,table in [('collisionCells',cells),('collisionShapes',shapes.values())]:
            f.write(name+'={\n')
            for row in table:
                f.write('{'+','.join(map(str,row))+'},\n')
            f.write('}\n')
        def field(name, index):
            raw=entries[name]
            fmt=('<B','<H','<i')[raw[0]]
            return struct.unpack_from(fmt,raw,1+(index-1)*struct.calcsize(fmt))[0]
        def sensor(index):
            obj=objects[index]
            assert obj['type']=='SENSOR' and field('hp',index)==0
            return '{x=%d,y=%d,rx=%d,ry=%d,offX=%d,offY=%d}'%(
                obj['x'],obj['y'],obj['xvel'],obj['yvel'],field('xacel',index),field('yacel',index))
        values=local_values(entries['lvars'],len(objects))
        sources=set()
        f.write('encounters={\n')
        for i,obj in objects.items():
            if obj['type'] not in ('ANT_ROOF','HIDDEN_ANT','ANT_CRACK'):
                continue
            source=obj['links'][0] if obj['links'] else 0
            if source:
                sources.add(source)
            count=values[i][0] if obj['type']=='ANT_CRACK' else 0
            f.write(' {id=%d,x=%d,y=%d,face=%d,source=%d,hp=%d,count=%d,mode=%d,kind=%d},\n'%(
                i,obj['x'],obj['y'],1 if field('direction',i)==1 else -1,source,
                20 if count else field('hp',i),count,obj['aistate'],obj['aitype']))
        f.write('}\n')
        f.write('antSignals={\n')
        for i in sorted(sources | {188,241}):
            n=objects[i]
            if n['type']=='SENSOR':
                f.write(' [%d]=%s,\n'%(i,sensor(i)))
            elif n['type']=='GATE_DELAY':
                f.write(' [%d]={source=%d,delay=%d},\n'%(i,n['links'][0],values[i][0]))
            else:
                assert n['type']=='DEATH_SENSOR'
                f.write(' [%d]={watch={%s}},\n'%(i,','.join(map(str,n['links']))))
        f.write('}\n')
        f.write('pickupSensor='+sensor(153)+'\n')
        f.write('supplies={\n')
        for i,obj in objects.items():
            amount={'HEALTH':0,'MBULLET_ICON20':20,'MBULLET_ICON5':5}.get(obj['type'])
            if obj['type'] in ('ROCKET_ICON2','FBOMB_ICON1'):
                key='missiles' if obj['type']=='ROCKET_ICON2' else 'firebombs'
                f.write(' {id=%d,x=%d,y=%d,%s=%d},\n'%(i,obj['x'],obj['y'],key,field('hp',i)))
            elif obj['type'].startswith('GRENADE_ICON'):
                f.write(' {id=%d,x=%d,y=%d,grenades=%d,source=%d},\n'%(
                    i,obj['x'],obj['y'],field('hp',i),obj['links'][0] if obj['links'] else 0))
            elif amount is not None:
                assert obj['links'] in ([],[153])
                f.write(' {id=%d,x=%d,y=%d,ammo=%d,linked=%s},\n'%(
                    i,obj['x'],obj['y'],amount,'true' if obj['links'] else 'false'))
        f.write('}\n')
        f.write('platforms={\n')
        for i,obj in objects.items():
            if obj['type']!='SMART_PLAT_SMALL':
                continue
            a,b,*gate=obj['links']
            inhibit='nil'
            if gate:
                inv=objects[gate[0]]
                assert inv['type']=='GATE_NOT'
                inhibit=sensor(inv['links'][0])
            speed=field('yacel',i) or field('xacel',i)
            assert speed>0 and obj['aitype']==1 and objects[a]['x']==objects[b]['x']==obj['x']
            f.write(' {id=%d,steps=%d,inhibit=%s,%s,%s},\n'%(i,speed,inhibit,sensor(a),sensor(b)))
        f.write('}\n')
        stations = sorted((obj['xvel'],obj['x'],obj['y']) for obj in objects.values()
                          if obj['type']=='RESTART_POSITION')
        assert [s[0] for s in stations]==[1,2,3]
        f.write('restarts={'+','.join('{id=%d,x=%d,y=%d}'%s for s in stations)+'}\n')
        for line in (ROOT/'source/map.lua').read_text().splitlines():
            if line.startswith(('torsoOffsets =','trapBounds=')):
                f.write(line+'\n')
        f.write('portals={\n')
        for i,obj in objects.items():
            if obj['type'] in ('TP_DOOR','TELE2'):
                dest,=obj['links']
                assert objects[dest]['links']==[i]
                f.write(' [%d]={x=%d,y=%d,dest=%d,pad=%s},\n'%(i,obj['x'],obj['y'],dest,
                        'true' if obj['type']=='TELE2' else 'false'))
        f.write('}\n')
        f.write('floorSensor='+sensor(205)+'\n')
        delay,=local_values(entries['lvars'],len(objects))[204]
        f.write('floorDelay=%d\n'%delay)
        f.write('panelsData={\n')
        kinds=['1','2','3','4','5','_2x2','_3WAL','_3FLR']
        art={n:b for n,t,b in spe('art/chars/sect') if t==21}
        for i,obj in objects.items():
            if obj['type'].startswith('HIDDEN_WALL'):
                kind = 1+3*kinds.index(obj['type'][11:])
                data=art[f'sect{kind:04}.pcx']
                w,h=struct.unpack_from('<HH',data)
                anchor=data[5+w*h]
                life=field('hp',i)
                link=obj['links'][0] if obj['links'] else 0
                if link and objects[link]['type']=='DEATH_SENSOR':
                    link=-objects[link]['links'][0]
                f.write(' {id=%d,x=%d,y=%d,first=%d,hp=%d,locked=%s,left=%d,w=%d,h=%d},\n' %
                        (i,obj['x'],obj['y'],kind,25 if life==60 else life,link or 'false',
                         obj['x']-anchor,w,h))
        f.write('}\n')
        for i,obj in objects.items():
            if obj['type'] in ('START','NEXT_LEVEL','NEXT_LEVEL_TOP','TELE_BEAM'):
                destination=f",destination={obj['aistate']}" if obj['type']=='NEXT_LEVEL' else ''
                f.write('%s={x=%d,y=%d%s}\n'%(obj['type'],obj['x'],obj['y'],destination))

    for file,keys,w,h in [('ant',[f'aisw{i:04}.pcx' for i in range(2,7)],43,34),
                          ('chars/platform',['small_off','small_on'],62,17),
                          ('misc',['console','console2','console_on','end_port1','end_port2'],105,69),
                          ('chars/sect',[f'sect{i:04}.pcx' for i in range(1,25)],92,47),
                          ('door',[f'door{i:04}.pcx' for i in range(1,6)],62,43),
                          ('chars/teleport',['close']+[f'elec{i:04}.pcx' for i in range(1,16)]+[f'beam{i:04}.pcx' for i in range(1,6)],48,93),
                          ('gun2',['stopped','csht0001.pcx','csht0002.pcx']+
                           [f'cspn{i:04}.pcx' for i in range(1,25)],39,33),
                          ('bold',[f'bold{i:04}.pcx' for i in range(1,5)]+["bsmall"],54,45)]:
        figures = {n:b for n,t,b in spe('art/'+file) if t==21}
        sheet = Image.new('RGBA',(w*len(keys),h))
        for i,key in enumerate(keys):
            data = figures[key]
            fw,fh = struct.unpack_from('<HH',data)
            cx = data[5+fw*fh]
            ox,oy = (w-fw)//2,h-1-fh
            if file=='bold': ox=25-cx
            assert ox>=1 and oy>=1 and ox+fw<w
            mask = Image.frombytes('L',(fw,fh),data[4:4+fw*fh]).point(lambda p:255 if p else 0)
            frame = Image.new('RGBA',(w,h))
            frame.paste('white',(ox,oy,ox+fw,oy+fh),mask)
            frame.paste('white',(0,0,w,h),frame.getchannel('A').filter(ImageFilter.MaxFilter(3)))
            frame.paste(gray(data).point(lambda p:255 if p>65 else 0),(ox,oy),mask)
            sheet.paste(frame,(i*w,0))
        sheet.save(out/f'{Path(file).name}-table-{w}-{h}.png')
    for name in ('melee.lua','score.lua','rocket-pack.png','firebomb-pack.png','missiles-table-20-20.png','guns-table-64-48.png','grenade-pack.png','grenades-table-16-16.png','heart.png','ammo.png','actors-table-64-48.png','effects-table-64-56.png','traps.lua','hazards.lua','switches-table-15-13.png','doors-table-26-62.png','trapdoors-table-52-18.png'):
        copyfile(ROOT/'source'/name,out/name)
    (out/'weapons').mkdir(exist_ok=True)
    for cue in ('auto','hostile','swap','scatter','rail'):
        copyfile(ROOT/'source/weapons'/(cue+'.wav'),out/'weapons'/(cue+'.wav'))
    # Embed the playable campaign excerpt without importing its independent
    # map globals into the full-level runtime.
    source=ROOT/"source"
    modules=[]
    for module in ("map","melee","traps","effects","main"):
        code=(source/(module+".lua")).read_text()
        code="\n".join(line for line in code.splitlines() if not line.startswith('import "'))
        modules.append("do\n"+code+"\nend")
    template=(ROOT/"tools/preview.lua").read_text()
    (out/"preview.lua").write_text(template.replace("-- CAMPAIGN_MODULES","\n".join(modules)))
    asset_dir=out/"preview"
    asset_dir.mkdir()
    build_preview_steel(asset_dir)
    for asset in source.glob("*.png"):
        copyfile(asset,asset_dir/asset.name)
    copyfile(ROOT/"tests/encounters.lua",out/"encounters.lua")
    copyfile(ROOT/"tests/runner.lua",out/"runner.lua")
    copyfile(ROOT/'tests/level01.lua',out/'main.lua')
    # Keep the same launcher identity and art as the campaign.
    copytree(ROOT/'source/launcher',out/'launcher')
    info=dict(line.split('=',1) for line in (ROOT/'source/pdxinfo').read_text().splitlines() if line)
    info.update(version=VERSION,buildNumber=VERSION.split(".")[1])
    (out/'pdxinfo').write_text(''.join(f'{key}={value}\n' for key,value in info.items()))


def demo_documents():
    files={"README.txt":ROOT/"docs/demo-readme.txt"}
    for name in ("AUTHORS","COPYING","COPYING.GPL","COPYING.WTFPL"):
        files[name]=ROOT/"original"/name
    return files


def verify_sideload(archive):
    prefix="Abuse.pdx/"
    with ZipFile(archive) as packed:
        names=set(packed.namelist())
        if packed.testzip() or any(not name.startswith(prefix) for name in names):
            raise ValueError("Invalid Abuse sideload archive")
        for name,source in demo_documents().items():
            if packed.read(prefix+"docs/"+name)!=source.read_bytes():
                raise ValueError(f"Incorrect packaged document: {name}")
        info=dict(line.split("=",1) for line in packed.read(prefix+"pdxinfo").decode().splitlines() if line)
        expected={"name":"Abuse","author":"Richard Morrison","bundleID":"local.abuse.sector01","imagePath":"launcher","version":VERSION}
        for key,value in expected.items():
            if info.get(key)!=value:
                raise ValueError(f"Unexpected {key} in packaged pdxinfo")
        required={"card.pdi","icon.pdi","wrapping-pattern.pdi","launchImage.pdi",
                  "card-highlighted/animation.txt","icon-highlighted/animation.txt","launchImages/1.pdi"}
        launcher=ROOT/"source/launcher"
        for asset in launcher.rglob("*"):
            if asset.is_file() and asset.suffix in (".png",".txt"):
                relative=asset.relative_to(launcher)
                required.add(str(relative.with_suffix(".pdi") if asset.suffix==".png" else relative))
        for asset in sorted(required):
            if prefix+"launcher/"+asset not in names:
                raise ValueError(f"Missing packaged launcher asset: {asset}")


if __name__ == '__main__':
    with tempfile.TemporaryDirectory() as folder:
        build(Path(folder))
        bundle=ROOT/'lab-build'/'Abuse.pdx'
        bundle.parent.mkdir(exist_ok=True)
        subprocess.run(['pdc',folder,str(bundle)],check=True)
        docs=bundle/"docs"
        docs.mkdir(exist_ok=True)
        for name,source in demo_documents().items():
            copyfile(source,docs/name)
        # Version the download while preserving the installed app identity.
        archive=ROOT/'lab-build'/f'Abuse-v{VERSION}-Synth.pdx.zip'
        with tempfile.TemporaryDirectory(dir=archive.parent) as staging:
            candidate=Path(staging)/archive.name
            with ZipFile(candidate,'w',compression=ZIP_DEFLATED) as packed:
                for item in sorted(bundle.rglob('*')):
                    if item.is_file() and not item.name.startswith('.'):
                        packed.write(item,item.relative_to(bundle.parent))
            verify_sideload(candidate)
            candidate.replace(archive)
        print(archive)
