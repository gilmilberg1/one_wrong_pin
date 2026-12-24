"""Write the scenes of boards 110 to 115 from short descriptions.
python3 tools/scenes.py [board ...]   The board scripts hold all the motion."""
import os, sys, re
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHEST = (308, 295)


def v(x):
    if isinstance(x, bool): return 'true' if x else 'false'
    if isinstance(x, tuple): return {2: 'Vector2', 4: 'Color'}[len(x)] + '(' + ', '.join(f'{q:g}' for q in x) + ')'
    if isinstance(x, dict): return '{' + ', '.join(f'"{k}": {q}' for k, q in x.items()) + '}'
    if isinstance(x, list): return 'PackedStringArray(' + ', '.join(f'"{q}"' for q in x) + ')'
    return f'{x:g}' if isinstance(x, float) else str(x)


class Scene:
    def __init__(s, board, **props):
        s.board = board; s.ext = {}; s.sub = {}; s.out = []; s.paths = {}
        s.out.append(f'[node name="Level{board}" type="Node2D"]\nscript = {s.res(f"scripts/level_{board}.gd")}\nlevel = {board}\n' + ''.join(f'{k} = {v(q)}\n' for k, q in props.items()))

    def res(s, path):
        kind = {'gd': 'Script', 'gdshader': 'Shader', 'png': 'Texture2D'}[path.rsplit('.', 1)[1]]
        if path not in s.ext: s.ext[path] = (len(s.ext) + 1, kind)
        return f'ExtResource("{s.ext[path][0]}")'

    def material(s, name):
        """smooth, add, or shader:param=value|... with pictures as params."""
        if name not in s.sub:
            i = f'm{len(s.sub)}'
            if name == 'add': t = f'[sub_resource type="CanvasItemMaterial" id="{i}"]\nblend_mode = 1\n'
            else:
                shader, _, rest = name.partition(':'); shader = {'smooth': 'smooth_art'}.get(shader, shader); t = f'[sub_resource type="ShaderMaterial" id="{i}"]\nshader = {s.res(f"shaders/{shader}.gdshader")}\n'
                for p in filter(None, rest.split('|')): k, q = p.split('='); t += f'shader_parameter/{k} = {s.res(q) if q.endswith(".png") else q}\n'
            s.sub[name] = (i, t)
        return f'SubResource("{s.sub[name][0]}")'

    def node(s, path, type='Node2D', **props):
        parent, _, name = path.rpartition('/'); s.paths[path] = 1; t = f'[node name="{name}" type="{type}" parent="{parent or "."}"]\nunique_name_in_owner = true\n'
        for k, q in props.items(): t += f'{k} = {q if isinstance(q, str) else v(q)}\n'
        s.out.append(t)

    def pic(s, path, tex, at, k=1., mat='smooth', corner=True, **props):
        """A picture. corner: at is its top left, otherwise its middle."""
        p = dict(texture=s.res(tex))
        if corner: p['centered'] = False
        p['position'] = at
        if k != 1.: p['scale'] = k if isinstance(k, tuple) else (k, k)
        if mat: p['material'] = s.material(mat)
        p.update(props); s.node(path, 'Sprite2D', **p)

    def script(s, path, script, **props): s.node(path, script=s.res(script), **props)

    def clip(s, path, x0, y0, x1, y1):
        """Things inside disappear behind the edge of a rectangle. Use path/Inside, in board coordinates."""
        s.node(path, 'Control', layout_direction=2, clip_contents=True, offset_left=float(x0), offset_top=float(y0), offset_right=float(x1), offset_bottom=float(y1), mouse_filter=2); s.node(path + '/' + path.rsplit('/', 1)[-1] + 'Inside', position=(-x0, -y0))

    def rope(s, path, at, length, k=1., tex='art/shared/chain.png', **props):
        w = 19 if 'chain' in tex else 8; s.node(path, 'Sprite2D', texture=s.res(tex), centered=False, position=at, region_enabled=True, texture_repeat=2, region_rect=f'Rect2(0, 0, {w}, {length:g})', offset=(-w / 2., 0.), **({'scale': (k, k)} if k != 1. else {}), **props)

    def light(s, lanterns=(), clear=0):
        """The hall's lights: chest, helmet, and lanterns as (x, y, reach)."""
        s.node('Light')
        for i, (x, y, r) in enumerate(lanterns):
            if i == 0: s.node('Light/Lanterns')
            s.pic(f'Light/Lanterns/Flame{i}', 'art/shared/glow_soft.png', (x, y), r / 128., 'add', corner=False, modulate=(.42, .23, .08, 1.))

    def treasure(s, x, y, k, shut=False):
        """The chest standing on y with its left edge at x, its glow and its shadow."""
        top = y - 289.3 * k; s.pic('Light/ChestRays', 'art/level_13/glow_chest.png', (x - 86.2 * k, top - 140.5 * k), 1.5266 * k, 'add')
        s.pic('Treasure/ChestShadow', 'art/shared/glow_soft.png', (x + 17.55 * k, top + 256.5 * k), (1.12988 * k, .16794 * k), None, modulate=(0., 0., 0., .75))
        if shut:
            q = k * 1.42; s.pic('Treasure/ChestShut', 'art/level_14/chest_shut.png', (x + 4 * k, y - 221 * q), q); s.pic('Treasure/Chest', 'art/level_14/chest_open.png', (x + 4 * k, y - 221 * q), q, visible=False)
        else: s.pic('Treasure/Chest', 'art/shared/chest.png', (x, top), k)

    def hero(s, x, y, size=.47, pace=170., name='Miner', script='miner', glow='LampGlow', shadow='MinerShadow', parent='Heroes', **props):
        s.pic('Light/' + glow, 'art/shared/glow_soft.png', (0., 0.), 1., 'add', modulate=(.5, .29, .12, 1.)); s.pic(f'{parent}/{shadow}', 'art/shared/glow_soft.png', (x, y), 1., None, modulate=(0., 0., 0., .8)); s.script(f'{parent}/{name}', f'scripts/{script}.gd', position=(x, y), size=size, pace=pace, **props)

    def save(s):
        t = '[gd_scene format=3]\n\n' + ''.join(f'[ext_resource type="{k}" path="res://{p}" id="{i}"]\n' for p, (i, k) in s.ext.items()) + '\n' + '\n'.join(q[1] for q in s.sub.values()) + '\n' + '\n'.join(s.out)
        open(f'{ROOT}/scenes/level_{s.board}.tscn', 'w').write(t)


def coins(x, y, k): return (x + 152.7 * k, y - 289.3 * k + 128.2 * k)


def board_111():
    s = Scene(111, gate_pins=['gate', 'floor'], pin_scales=dict(dock=.62, gate=.60, key=.66, latch=.60, floor=.50), gate_slot_y=690., ledge_y=1010., treasure_x=700., gate_lift=420., coins_at=coins(738, 650, .40))
    s.node('Scenery'); s.pic('Scenery/Hall', 'art/level_111/hall.png', (0, 170), mat=None)
    s.light([(150, 878, 150), (640, 520, 150), (186, 1210, 150)]); s.node('Treasure'); s.node('Heroes')
    s.pic('Light/KeyBeam', 'art/shared/key_beam.png', (346, 236), mat='add')
    s.node('Shaft'); s.rope('Shaft/WeightChain', (716, 740), 200); s.pic('Shaft/Weight', 'art/level_14/stone.png', (716, 838), .50, corner=False)
    s.node('Lift', position=(452, 1240)); s.rope('Lift/ChainLeft', (-92, 6), 1000, scale=(1., -1.)); s.rope('Lift/ChainRight', (92, 6), 1000, scale=(1., -1.))
    s.pic('Lift/LeafLeft', 'art/level_111/leaf.png', (-112, -14), offset=(0, 0)); s.pic('Lift/LeafRight', 'art/level_111/leaf.png', (112, -14), (-1., 1.))
    s.pic('Lift/Collar', 'art/level_111/collar.png', (-92, -262), corner=False)
    s.treasure(738, 650, .40, True)
    s.pic('Treasure/KeyGlow', 'art/shared/glow_soft.png', (0, 0), .62, 'add'); s.pic('Treasure/Key', 'art/level_14/key.png', (452, 440), .72, corner=False)
    s.node('Steam'); s.hero(140, 1010); s.node('Pins'); s.node('Front'); s.save()


if __name__ == '__main__':
    for b in sys.argv[1:] or [k[6:] for k in list(globals()) if k.startswith('board_')]: globals()['board_' + b]()
