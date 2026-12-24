"""Read the forward hit and damage outlines used by level.cpp."""
import struct
from campaign import spe


def figure(data):
    width, height = struct.unpack_from('<HH', data)
    damage, centre, _, count = struct.unpack_from('4B', data, 4 + width * height)
    start = 8 + width * height

    def outline(offset, size):
        points = struct.unpack_from(f'{size * 2}B', data, offset)
        return '{' + ','.join(str(v - (centre if i % 2 == 0 else height - 1))
                              for i, v in enumerate(points)) + '}'

    end = start + count * 2
    return damage, outline(start, count), outline(end + 1, data[end])


def contact_data():
    ants = {n: figure(b) for n,t,b in spe('art/ant') if t == 21}
    if [n for n,(d,_,_) in ants.items() if d] != ['dive']:
        raise ValueError('Review ant attack frames')
    if any(figure(b)[0] for n,t,b in spe('art/flyer') if t == 21):
        raise ValueError('Review flyer contact damage')
    damage, _, hit = ants['dive']
    cop = {n: figure(b)[1] for n,t,b in spe('art/cop') if t == 21}
    names = {i: f'4wlk{i:04}.pcx' for i in range(1,11)}
    names.update({11:'stopped0001.pcx', 12:'jump_up', 47:'jump_down'})
    names.update({48+i:f'4jmp{i+3:04}.pcx' for i in range(3)})
    names.update({51+i:f'stopped{i+2:04}.pcx' for i in range(5)})
    rows = ''.join(f'  [{i}]={cop[name]},\n' for i,name in names.items())
    return f'antDive={{damage={damage},hit={hit}}}\nplayerBounds={{\n{rows}}}\n'
