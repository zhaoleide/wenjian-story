"""Use core glTF normalized vertex attributes, without a runtime codec."""

import json
import struct


def weights(source):
    # Round cumulative influence. The final channel brings the sum to exactly
    # one, so rounding can never change the length of a blended bone matrix.
    result = bytearray()
    for row in struct.iter_unpack('<4f', source):
        total = sum(row)
        assert abs(1 - total) < 0.00001 and min(row) >= 0
        previous = 0
        value = 0
        for amount in row:
            value += amount
            current = round(255 * value / total)
            result.append(current - previous)
            previous = current
    return result


def coordinates(source):
    result = bytearray()
    for u, v in struct.iter_unpack('<2f', source):
        # Repeating brush strokes use coordinates outside the base tile.
        if not (0 <= u <= 1 and 0 <= v <= 1):
            return None
        result.extend(struct.pack('<2H', round(u * 65535), round(v * 65535)))
    return result


def pack(path):
    data = path.read_bytes()
    magic, version, size, n, kind = struct.unpack_from('<5I', data)
    assert (magic, version, size, kind) == (0x46546C67, 2, len(data), 0x4E4F534A)
    doc = json.loads(data[20 : 20 + n])
    binary = memoryview(data)[28 + n :]
    assert len(doc['buffers']) == 1
    contents = []
    for view in doc['bufferViews']:
        start = view.get('byteOffset', 0)
        contents.append(binary[start : start + view['byteLength']])

    for mesh in doc['meshes']:
        for primitive in mesh['primitives']:
            for name, convert, component in [('WEIGHTS_0', weights, 5121), ('TEXCOORD_0', coordinates, 5123)]:
                attr = primitive['attributes'].get(name)
                if attr is None:
                    continue
                accessor = doc['accessors'][attr]
                if accessor['componentType'] != 5126:
                    continue
                index = accessor['bufferView']
                # Blender writes one tightly packed stream per base attribute.
                # Keep sparsely encoded expression deltas and animations intact.
                assert not accessor.get('byteOffset') and not doc['bufferViews'][index].get('byteStride')
                assert 'sparse' not in accessor and 'min' not in accessor and 'max' not in accessor
                packed = convert(contents[index])
                if packed is not None:
                    assert len(packed) == accessor['count'] * 4
                    contents[index] = packed
                    accessor.update(componentType=component, normalized=True)

    result = bytearray()
    for view, stream in zip(doc['bufferViews'], contents):
        view.update(byteOffset=len(result), byteLength=len(stream))
        result.extend(stream)
        result.extend(bytes(-len(result) % 4))
    doc['buffers'][0]['byteLength'] = len(result)
    meta = json.dumps(doc, separators=(',', ':'), ensure_ascii=False).encode()
    meta += b' ' * (-len(meta) % 4)
    header = struct.pack('<5I', magic, version, 28 + len(meta) + len(result), len(meta), kind)
    path.write_bytes(header + meta + struct.pack('<2I', len(result), 0x004E4942) + result)
