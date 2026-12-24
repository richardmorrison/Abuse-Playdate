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
service_crop=(14,85,67,30)
grid_crop=(26,14,29,16)

def inventory():
    from collections import Counter
    from level_objects import object_table

    crops = {1: service_crop, 4: grid_crop}
    crops.update({n: (x, y-12, length, 16) for n,x,y,length,*_ in rooms})
    counts = Counter()
    totals = Counter()
    print('| Level | Map tiles | Crop tiles | Objects | In crop | Links | Types |')
    print('|---|---:|---:|---:|---:|---:|---:|')
    for n in range(22):
        entries = {name: data for name,_,data in spe(f'levels/level{n:02}')}
        width,height = struct.unpack_from('<II', entries['fgmap'])
        objects = list(object_table(entries).values())
        left,top,w,h = crops[n]
        inside = sum(left*30 <= obj['x'] < (left+w)*30 and
                     top*15 <= obj['y'] < (top+h)*15 for obj in objects)
        types = Counter(obj['type'] for obj in objects)
        counts.update(types)
        links = sum(len(obj['links']) for obj in objects)
        totals.update(tiles=width*height, crop=w*h, objects=len(objects), inside=inside, links=links)
        print(f'| {n:02} | {width} × {height} | {w} × {h} | {len(objects)} | {inside} | {links} | {len(types)} |')
    print('| Total | {tiles:,} | {crop:,} | {objects:,} | {inside:,} | {links:,} |'.format(**totals),len(counts),'|')
    print('\n### Object counts by source type\n')
    for name,count in counts.most_common():
        print(f'- `{name}` × {count}')


if __name__ == '__main__':
    inventory()
