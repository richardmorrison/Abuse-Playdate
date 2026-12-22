"""Read the object columns and one-based links stored in original SPEC levels."""
import struct


def object_table(entries):
    names = []
    data = entries['describe_names']
    while data:
        size = data[0]
        if not size or size >= len(data) or data[size] != 0:
            raise ValueError('Bad object name')
        names.append(data[1:size].decode('latin1'))
        data = data[1+size:]

    def column(name):
        raw = entries[name]
        code = ('<B', '<H', '<i')[raw[0]]
        return [v for v, in struct.iter_unpack(code, raw[1:])]

    fields = ('type', 'x', 'y', 'aistate', 'aitype', 'xvel', 'yvel')
    columns = [column(key) for key in fields]
    if len(set(map(len, columns))) != 1:
        raise ValueError('Mismatched object counts')
    objects = {}
    for index, values in enumerate(zip(*columns), 1):
        obj = dict(zip(fields, values))
        obj['type'] = names[obj['type']]
        obj['links'] = []
        objects[index] = obj

    links = entries['object_links']
    kind, count = struct.unpack_from('<BI', links)
    if kind != 2 or len(links) != 5+count*8:
        raise ValueError('Invalid object link table')
    for src, dest in struct.iter_unpack('<ii', links[5:]):
        objects[src]['links'].append(dest)
    return objects


def hanging_ants(entries, left, top, width, height):
    objects = object_table(entries)
    for obj in objects.values():
        if obj['type'] != 'ANT_ROOF' or obj['aistate'] != 15:
            continue
        x, y = obj['x']-left, obj['y']-top
        if not (0 <= x < width and 0 <= y < height):
            continue
        if len(obj['links']) != 1:
            continue
        sensor = objects.get(obj['links'][0])
        if not sensor or sensor['type'] != 'SENSOR':
            continue
        sx, sy = sensor['x']-left, sensor['y']-top
        if 0 <= sx < width and 0 <= sy < height:
            yield x, y, sx, sy, sensor['xvel'], sensor['yvel']
