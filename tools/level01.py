"""Build the isolated Playdate Level 01 inspection bundle from the local SPEC files."""
import struct
import tempfile
import subprocess
from pathlib import Path
from shutil import copyfile
from PIL import Image, ImageFilter
from campaign import ROOT, DATA, spe
from level_objects import object_table, local_values, trap_circuit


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
    rows = []
    for y in range(height):
        row = ''
        for x,num in enumerate(struct.unpack_from('<100H',raw,8+y*200)):
            tile = tiles[num & 16383]
            mask = Image.frombytes("L",(30,15),tile[4:454]).point(lambda v:255 if v else 0)
            scene.paste(gray(tile),(30*x,15*y),mask)
            row += '#' if tile[457] else '.'
        rows.append(row)
    # Keep the texture of the original masonry and highlight collision edges.
    scene = scene.point(lambda v:min(255,v*1.55)).convert('1')
    for y,row in enumerate(rows):
        for x,cell in enumerate(row):
            if cell=='#' and y and rows[y-1][x]=='.':
                scene.paste(255,(30*x,15*y,30*x+30,15*y+1))
    for y in range(4):
        for x in range(5):
            scene.crop((600*x,450*y,600*x+600,450*y+450)).save(out/f'room{x}_{y}.png')

    with (out/'level.lua').open('w') as f:
        for name,items in [('inputs',controls),('actors',actors),
                           ('upperDoors',trap_circuit(entries,0,0,True)),
                           ('upperHatches',trap_circuit(entries,0,0))]:
            f.write(name+'={\n')
            for i,node in items:
                f.write(' {id='+str(i)+','+','.join(f'{k}={v}' for k,v in node.items())+'},\n')
            f.write('}\n')
        f.write('terrain={\n'+''.join(f'"{row}",\n' for row in rows)+'}\n')
        objects = object_table(entries)
        f.write('restarts={'+','.join('{x=%d,y=%d}'%(obj['x'],obj['y'])
                for obj in objects.values() if obj['type']=='RESTART_POSITION')+'}\n')
        for i,obj in objects.items():
            if obj['type'] in ('START','NEXT_LEVEL'):
                f.write('%s={x=%d,y=%d}\n'%(obj['type'],obj['x'],obj['y']))

    for file,keys,w,h in [('gun2',['stopped','csht0001.pcx','csht0002.pcx']+
                           [f'cspn{i:04}.pcx' for i in range(1,25)],39,33),
                          ('bold',[f'bold{i:04}.pcx' for i in range(1,5)],54,45)]:
        figures = {n:b for n,t,b in spe('art/'+file) if t==21}
        sheet = Image.new('RGBA',(w*len(keys),h))
        for i,key in enumerate(keys):
            data = figures[key]
            fw,fh = struct.unpack_from('<HH',data)
            cx = data[5+fw*fh]
            ox,oy = (25 if file=='bold' else 19)-cx,h-1-fh
            assert ox>=1 and oy>=1 and ox+fw<w
            mask = Image.frombytes('L',(fw,fh),data[4:4+fw*fh]).point(lambda p:255 if p else 0)
            frame = Image.new('RGBA',(w,h))
            frame.paste('white',(ox,oy,ox+fw,oy+fh),mask)
            frame.paste('white',(0,0,w,h),frame.getchannel('A').filter(ImageFilter.MaxFilter(3)))
            frame.paste(gray(data).point(lambda p:255 if p>65 else 0),(ox,oy),mask)
            sheet.paste(frame,(i*w,0))
        sheet.save(out/f'{file}-table-{w}-{h}.png')
    for name in ('traps.lua','hazards.lua','switches-table-15-13.png','doors-table-26-62.png','trapdoors-table-52-18.png'):
        copyfile(ROOT/'source'/name,out/name)
    copyfile(ROOT/'tests/level01.lua',out/'main.lua')
    (out/'pdxinfo').write_text('name=Abuse Level 01 Lab\nauthor=Local prototype\nbundleID=local.abuse.level01lab\nversion=0.44\nbuildNumber=44\n')


if __name__ == '__main__':
    with tempfile.TemporaryDirectory() as folder:
        build(Path(folder))
        subprocess.run(['pdc',folder,str(ROOT/'Level01.pdx')],check=True)
