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


def local_values(raw, count):
    """Read each object's ordered Lisp fields as in level.cpp load_vars."""
    values = {}
    offset = 0
    for index in range(1, count + 1):
        if offset + 2 > len(raw):
            raise ValueError("Truncated lvars count")
        size, = struct.unpack_from('<H', raw, offset)
        offset += 2
        row = []
        for _ in range(size):
            if offset + 5 > len(raw) or raw[offset] != 2:
                raise ValueError("Expected an RC_32 local variable")
            row.append(struct.unpack_from('<i', raw, offset + 1)[0])
            offset += 5
        values[index] = row
    if offset != len(raw):
        raise ValueError("Unexpected trailing lvars data")
    return values


def field_circuit(entries, left, top, width, height):
    """Follow in-crop FORCE_FIELD inputs through delay gates to sensors."""
    objects = object_table(entries)
    values = local_values(entries['lvars'], len(objects))
    nodes = {}
    visiting = set()

    def visit(index):
        if index in nodes:
            return
        if index in visiting:
            raise ValueError("Cycle in force field circuit")
        visiting.add(index)
        obj = objects[index]
        kind = obj['type']
        x, y = obj['x'] - left, obj['y'] - top
        if kind == 'SENSOR':
            def column(key):
                raw = entries[key]
                code = ('<B', '<H', '<i')[raw[0]]
                return struct.unpack_from(code, raw, 1 + (index-1)*struct.calcsize(code))[0]
            if column('hp') or values[index] != [0]:
                raise ValueError("Expected a reversible proximity sensor")
            node = dict(sx=x, sy=y, rx=obj['xvel'], ry=obj['yvel'],
                        offX=column('xacel'), offY=column('yacel'))
        else:
            source, = obj['links']
            visit(source)
            if kind == 'GATE_DELAY':
                delay, = values[index]
                if delay <= 0:
                    raise ValueError("Invalid delay")
                node = dict(source=source, delay=delay)
            elif kind == 'FORCE_FIELD':
                node = dict(source=source, x=x, y=y)
            else:
                raise ValueError(f"Unsupported force field input {kind}")
        visiting.remove(index)
        nodes[index] = node

    for index, obj in objects.items():
        if (obj['type']=='FORCE_FIELD' and left <= obj['x'] < left+width
                and top <= obj['y'] < top+height):
            visit(index)
    return sorted(nodes.items())


def trap_circuit(entries, left, top, switch_doors=False):
    """Collect Level 01 doors and their shared control inputs in SPEC order."""
    objects = object_table(entries)
    values = local_values(entries['lvars'], len(objects))
    nodes = {}
    visiting = set()

    def visit(index):
        if index in nodes:
            return
        if index in visiting or index not in objects:
            raise ValueError('Invalid trapdoor link')
        visiting.add(index)
        obj = objects[index]
        kind = obj['type']
        position = dict(x=obj['x'] - left, y=obj['y'] - top)
        if obj['aistate']:
            raise ValueError('Expected inactive trapdoor circuit')
        if kind == 'SENSOR':
            # Sensor links wake nearby objects. They are not logic inputs.
            def field(name):
                raw = entries[name]
                fmt = ('<B','<H','<i')[raw[0]]
                return struct.unpack_from(fmt, raw, 1+(index-1)*struct.calcsize(fmt))[0]
            if field('hp') or values[index] != [0]:
                raise ValueError('Expected reversible door sensor')
            node = dict(rx=obj['xvel'], ry=obj['yvel'], offX=field('xacel'),
                        offY=field('yacel'), **position)
        elif kind == 'GATE_XOR':
            a,b = obj['links']
            visit(a)
            visit(b)
            node = dict(a=a,b=b)
        elif kind == 'SWITCH':
            node = dict(toggle=1, **position)
        elif kind == 'SWITCH_ONCE':
            node = position
        else:
            source, = obj['links']
            visit(source)
            if kind == 'GATE_DELAY':
                delay, = values[index]
                if delay <= 0:
                    raise ValueError('Invalid trapdoor delay')
                node = dict(source=source, delay=delay)
            elif kind == 'GATE_PULSE':
                remaining,speed = values[index]
                if remaining or speed < 0:
                    raise ValueError('Invalid pulse timer')
                node = dict(source=source,pulse=speed)
            elif kind == 'SWITCH_DOOR':
                node = dict(source=source,first=15,frames=6,**position)
            elif kind in ('TRAP_DOOR2', 'TRAP_DOOR3'):
                node = dict(source=source, first=1 if kind == 'TRAP_DOOR2' else 8, **position)
            else:
                raise ValueError(f'Unsupported trapdoor input {kind}')
        visiting.remove(index)
        nodes[index] = node

    kinds = ('SWITCH_DOOR',) if switch_doors else ('TRAP_DOOR2','TRAP_DOOR3')
    for index, obj in objects.items():
        if obj['type'] in kinds:
            visit(index)
    return sorted(nodes.items())
