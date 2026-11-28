"""Import Rex for Mac's program glyphs (the SuperBlockIcons asset catalog).

    uv run --no-project --with pyliblzfse python -I scripts/import-rex-glyphs.py \
        /path/to/Rex.app/Contents/Resources/SuperBlockIcons_SuperBlockIcons.bundle/Contents/Resources/Assets.car

Only reads the catalog; nothing from the app runs. Writes:
  app/resources/glyphs/<name>.svg   glyphs drawn in their own colors
  app/qml/Glyphs.js                 one-color glyphs as templates, plus the name list
"""
import json
import os
import re
import struct
import sys

import liblzfse

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def be32(b, o):
    return struct.unpack_from('>I', b, o)[0]


class Bom:
    """Just enough of the BOM store format to walk an asset catalog's trees."""

    def __init__(self, data):
        if data[:8] != b'BOMStore':
            sys.exit('not an asset catalog')
        self.d = data
        _ver, _n, idx_off, _idx_len, vars_off, _vars_len = struct.unpack_from('>6I', data, 8)
        count = be32(data, idx_off)
        self.blocks = [struct.unpack_from('>II', data, idx_off + 4 + i * 8) for i in range(count)]
        self.vars = {}
        o = vars_off + 4
        for _ in range(be32(data, vars_off)):
            index, length = be32(data, o), data[o + 4]
            self.vars[data[o + 5:o + 5 + length].decode()] = index
            o += 5 + length

    def block(self, i):
        addr, length = self.blocks[i]
        return self.d[addr:addr + length]

    def tree(self, name):
        node = self.block(be32(self.block(self.vars[name]), 8))
        while struct.unpack_from('>H', node, 0)[0] == 0:
            node = self.block(be32(node, 12))
        while True:
            _leaf, count, forward, _back = struct.unpack_from('>HHII', node, 0)
            for k in range(count):
                value, key = struct.unpack_from('>II', node, 12 + k * 8)
                yield self.block(key), self.block(value)
            if not forward:
                return
            node = self.block(forward)


def p3_to_hex(match):
    r, g, b = (float(x) for x in match.group(1).split()[:3])
    return '#%02x%02x%02x' % tuple(round(max(0.0, min(1.0, v)) * 255) for v in (r, g, b))


def svgs(path):
    bom = Bom(open(path, 'rb').read())
    kf = bom.block(bom.vars['KEYFORMAT'])
    nattr = struct.unpack_from('<I', kf, 8)[0]
    attrs = struct.unpack_from('<%dI' % nattr, kf, 12)
    names = {}
    for key, val in bom.tree('FACETKEYS'):
        n = struct.unpack_from('<H', val, 4)[0]
        pairs = dict(struct.unpack_from('<HH', val, 6 + i * 4) for i in range(n))
        names[pairs.get(17)] = key.decode()
    for key, val in bom.tree('RENDITIONS'):
        attr = dict(zip(attrs, struct.unpack_from('<%dH' % nattr, key, 0)))
        name = names.get(attr.get(17), '')
        if not name.startswith('block-glyph-') or val[:4] != b'ISTC' or attr.get(7, 0) != 0:
            continue
        if struct.pack('>I', struct.unpack_from('<I', val, 24)[0]) != b'SVG ':
            continue
        tlv_len, _u, _z, length = struct.unpack_from('<IIII', val, 168)
        payload = val[184 + tlv_len:184 + tlv_len + length]
        start = payload.find(b'bvx')
        if start >= 0:
            payload = liblzfse.decompress(payload[start:payload.rfind(b'bvx$') + 4])
        else:
            payload = payload[payload.find(b'<'):]
        yield name[len('block-glyph-'):], payload.decode('utf-8')


def main():
    out_dir = os.path.join(ROOT, 'app', 'resources', 'glyphs')
    os.makedirs(out_dir, exist_ok=True)
    for f in os.listdir(out_dir):
        if f.endswith('.svg'):
            os.remove(os.path.join(out_dir, f))
    mono, color = {}, []
    for name, svg in sorted(svgs(sys.argv[1])):
        # Qt's SVG renderer doesn't read display-p3 colors.
        svg = re.sub(r'color\(display-p3 ([0-9. ]+)\)', p3_to_hex, svg)
        svg = re.sub(r'<\?xml[^>]*>\s*', '', svg)
        svg = re.sub(r'\s*<title>[^<]*</title>', '', svg)
        fills = set(re.findall(r'(?:fill|stroke|stop-color)="([^"]*)"', svg)) - {'none'}
        fills |= set(re.findall(r'(?:fill|stroke|stop-color):\s*([^;"]+)', svg))
        # Gradients count by their stops, which are in the set already.
        fills = {f.lower().strip() for f in fills if not f.startswith('url(')} - {'none'}
        one = fills <= {'#000000', 'currentcolor'} or fills <= {'#ffffff', '#fff', 'white'}
        if '<image' not in svg and one:
            # One color: keep it as a template the app tints. Rex draws some
            # marks in white only, which would vanish on a light theme's
            # tiles, so those become templates too.
            template = re.sub(r'(?i)="(#000000|currentColor|#ffffff|#fff|white)"', '="{{c}}"', svg)
            template = re.sub(r'(?i)(fill|stroke|stop-color):\s*(#000000|currentColor|#ffffff|#fff|white)', r'\1:{{c}}', template)
            mono[name] = re.sub(r'>\s+<', '><', template).strip()
        else:
            color.append(name)
            with open(os.path.join(out_dir, name + '.svg'), 'w') as f:
                f.write(svg)
    with open(os.path.join(ROOT, 'app', 'qml', 'Glyphs.js'), 'w') as f:
        f.write('.pragma library\n\n')
        f.write('// Generated by scripts/import-rex-glyphs.py from Rex for Mac. Do not edit.\n\n')
        f.write('// One-color glyphs; {{c}} is replaced with the color to draw in.\n')
        f.write('var mono = ' + json.dumps(mono, indent=0, sort_keys=True) + ';\n\n')
        f.write('// Glyphs drawn in their own colors, under resources/glyphs/.\n')
        f.write('var color = ' + json.dumps(sorted(color)) + ';\n')
    print(f'{len(mono)} one-color glyphs, {len(color)} in color')


main()
