"""Write the scenes of boards 16 and 110 to 120 from short descriptions.
python3 tools/scenes.py [board ...]   The board scripts hold all the motion."""
import os, sys, re, math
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


def channel(s, x, y, k, glow=1.):
    """The hot channel of level 2 at any size. x is its middle, y where boots stand."""
    s.pic('Light/ChannelGlow', 'art/shared/glow_soft.png', (x - 320 * k, y - 211 * k), (2.5 * k, 1.45 * k), 'add', modulate=(.46 * glow, .145 * glow, .035 * glow, 1.))
    if 'Channel' not in s.paths: s.node('Channel')
    s.pic('Channel/Lava', 'art/level_102/lava.png', (x - 122 * k, y - 32 * k), k, 'painted_fluid:swell=1.2|drift=2.2|speed=0.7|pulse=0.22'); s.pic('Channel/Crust', 'art/level_102/bridge.png', (x - 122 * k, y - 14 * k), k, 'cooling_rock:heat_map=art/level_102/bridge_heat.png', visible=False)
    s.node('Channel/Embers', 'CPUParticles2D', position=(x, y - 4), material=s.material('add'), texture=s.res('art/shared/ember.png'), amount=12, lifetime=2., preprocess=3., seed=11, use_fixed_seed=True, emission_shape=3, emission_rect_extents=(100. * k, 4.), direction=(.1, -1.), spread=20., gravity=(0., -4.), initial_velocity_min=16., initial_velocity_max=58., scale_amount_min=.35, scale_amount_max=.8)


def cart(s, path, x, y, k, pads=('art/shared/pads.png', (-66, -98), .88)):
    """The mine cart with stuffed padding along its rim. Things that fall in go to Load."""
    s.node(path, position=(x, y), scale=(k, k))
    if 'pads' in pads[0]: s.pic(path + '/PadsBack', 'art/shared/pads.png', (-66, -108), .88, modulate=(.55, .5, .55, 1.))
    s.node(path + '/Load'); s.pic(path + '/Pads', *pads); s.pic(path + '/Body', 'art/level_106/cart.png', (-69, -88), .49)
    s.pic(path + '/WheelBack', 'art/level_106/wheel.png', (-36, -18), .295, corner=False); s.pic(path + '/WheelFront', 'art/level_106/wheel.png', (34, -18), .295, corner=False)


def coins(x, y, k): return (x + 152.7 * k, y - 289.3 * k + 128.2 * k)


def points(*xy): return 'PackedVector2Array(' + ', '.join(f'{x:g}, {y:g}' for x, y in xy) + ')'


def pool(s, path, room, **props): s.script(path, 'scripts/pool.gd', room=points(*room), **props)


def stream(s, path, x, y, w, h, **props): s.script(path, 'scripts/stream.gd', position=(float(x), float(y)), size=(float(w), float(h)), **props)


def board_16():
    s = Scene(16, gate_pins=['hero', 'chest'], pin_scales=dict(water=.62, lava=.62, water_in=.60, lava_in=.60, water_out=.58, lava_out=.58, basin=.60, drain=.60, hero=.60, chest=.60), gate_slot_y=900., ledge_y=1258., treasure_x=664., gate_lift=420., coins_at=coins(728, 1258, .34))
    s.node('Scenery'); s.pic('Scenery/Hall', 'art/level_16/hall.png', (0, 170), mat=None); s.light([(112, 1040, 150), (829, 1040, 150), (300, 1138, 110), (641, 1138, 110), (470, 596, 130)]); s.pic('Light/BowlGlow', 'art/shared/glow_soft.png', (470, 820), 2.2, 'add', corner=False)
    s.node('Shaft'); s.pic('Shaft/Pillar', 'art/level_16/pillar.png', (430, 1392)); s.pic('Shaft/Lift', 'art/level_16/lift.png', (351, 1322)); s.pic('Shaft/Slab', 'art/level_16/slab.png', (352, 800), mat='cooling_rock:heat_map=art/level_16/slab_heat.png', visible=False)
    s.node('Pipes'); w = 262 / 259.
    s.pic('Pipes/WaterTank', 'art/level_108/tank.png', (160, 328), (w, 1.03), 'tank:level=1.0'); s.pic('Pipes/LavaTank', 'art/level_102/lava.png', (519, 356), (262 / 244., 1.0), 'tank:level=1.0|swell=1.2')
    for n, k, l in (('Water', 1, False), ('Lava', -1, True)):
        x = lambda q: q if k > 0 else 941 - q; e = dict(lava=True) if l else {}
        stream(s, f'Pipes/{n}Fall', x(318), 486, 44, 160, **e); stream(s, f'Pipes/{n}Slide', x(303), 700, 24, 92, narrow=1., rotation=-.70 * k, **e); stream(s, f'Pipes/{n}Drop', x(372), 762, 40, 116, **e); stream(s, f'Pipes/{n}Out', x(168), 772, 38, 470, **e)
    m = lambda p: [(941 - x, y) for x, y in p]; neck = [(282, 484), (398, 484), (398, 643), (282, 643)]; bowl = [(300, 660), (641, 660), (641, 700), (591, 766), (591, 881), (350, 881), (350, 766), (300, 700)]
    pool(s, 'Pipes/WaterNeck', neck); pool(s, 'Pipes/LavaNeck', m(neck), lava=True, swell=1.2); pool(s, 'Pipes/LavaBowl', bowl, lava=True, swell=1.2); pool(s, 'Pipes/WaterBowl', bowl)
    stream(s, 'Pipes/WaterSpill', 470, 884, 210, 440, narrow=.86); stream(s, 'Pipes/LavaSpill', 470, 884, 210, 440, narrow=.86, lava=True)
    s.node('Mould'); s.pic('Mould/LeafLeft', 'art/level_16/leaf.png', (348, 868)); s.pic('Mould/LeafRight', 'art/level_16/leaf.png', (593, 868), (-1., 1.)); s.pic('Mould/LiningLeft', 'art/level_16/lining.png', (262, 640)); s.pic('Mould/LiningRight', 'art/level_16/lining.png', (679, 640), (-1., 1.))
    s.node('Treasure'); s.treasure(728, 1258, .34); s.pic('Treasure/Cover', 'art/level_102/bridge.png', (718, 1176), (.52, .84), 'cooling_rock:heat_map=art/level_102/bridge_heat.png', visible=False); s.node('Heroes'); s.node('Steam'); s.hero(166, 1258, .43); s.node('Pins')
    s.node('Over'); s.pic('Over/PipeLeft', 'art/level_16/pipe.png', (142, 566), modulate=(.42, .52, .68, 1.)); s.pic('Over/PipeRight', 'art/level_16/pipe.png', (799, 566), (-1., 1.), modulate=(.42, .52, .68, 1.)); s.node('Front'); s.save()


LOG = 'art/level_108/log.png'


def dock_parts(s, x0, x1, chain_x, chain_top, seat, fall, roof=1306, end=912):
    """What boards 117 and 119 share: shutters of the drain, the stone on its chain, the water of the channel."""
    s.pic('Masonry/ShutterLeft', 'art/level_108/shutter.png', (404, 1425)); s.pic('Masonry/ShutterRight', 'art/level_108/shutter.png', (512, 1425), (-1., 1.)); s.pic('Masonry/Socket', 'art/level_108/socket.png', (chain_x, 1409), (1.12, 1.2), corner=False)
    s.rope('Masonry/Chain', (chain_x, chain_top), seat - chain_top, .9); s.pic('Masonry/Anchor', 'art/level_14/stone.png', (chain_x, seat), .27, corner=False)
    s.clip('Drop', -300, -600, end, 1500); s.node('Drop/DropInside/Raft')
    s.node('Flow'); stream(s, 'Flow/Fall', *fall, 46, 300); s.clip('Hole', 404, 1424, 512, 1506); stream(s, 'Hole/HoleInside/Leak', 458, 1420, 100, 90, narrow=1.)
    pool(s, 'Flow/Channel', [(x0, 1170), (x1, 1170), (x1, roof), (end, roof), (end, 1424), (x0, 1424)], swell=2.8)


def explorers(s, x, xe, y, size, pace=160.): s.hero(x, y, size, pace); s.hero(xe, y, size, pace, 'Explorer', 'explorer', 'ExplorerGlow', 'ExplorerShadow')


def line(s, path, width=7., rope=True, **props):
    """A rope or cable drawn along points by the script."""
    s.node(path, 'Line2D', width=width, texture_mode=1, joint_mode=2, texture_repeat=2, **{'texture': s.res('art/level_113/cord.png'), 'default_color': (.82, .74, .66, 1.), **props})


def board_117():
    s = Scene(117, gate_pins=['left', 'right'], pin_scales=dict(anchor=.60, raft=.60, water=.62, left=.60, right=.60, dock=.58, drain=.60, **{'return': .58}), gate_slot_y=700., ledge_y=1180., treasure_x=392., gate_lift=420., coins_at=coins(424, 1076, .30))
    s.node('Scenery'); s.pic('Scenery/Hall', 'art/level_117/hall.png', (0, 170), mat=None); s.pic('Scenery/Tank', 'art/level_108/tank.png', (110, 350), (290 / 259., 1.02), 'tank:level=1.0'); s.light([(72, 1058, 120), (870, 1058, 120), (470, 1040, 130), (730, 410, 120)])
    for i, x in enumerate((352, 588)): s.pic(f'Light/IsleGlow{i}', 'art/shared/glow_soft.png', (x, 906), 1.5, 'add', corner=False); s.pic(f'Scenery/IsleLamp{i}', 'art/shared/lantern.png', (x, 902), .60, corner=False)
    s.node('Masonry'); s.pic('Masonry/PulleyTop', 'art/shared/pulley.png', (768, 268), corner=False)
    dock_parts(s, 52, 884, 768, 268, 462, (330, 520)); s.node('Cable'); line(s, 'Cable/RopeLeft', 10.); line(s, 'Cable/RopeRight', 10.)
    for n, x, k in (('Left', 134, .54), ('Right', 806, .45)): s.pic(f'Cable/Wheel{n}', 'art/shared/pulley.png', (x, 1246), .80, corner=False); s.pic(f'Cable/Bag{n}', 'art/level_112/sandbag.png', (0, 0), k, corner=False)
    s.rope('Cable/HangLeft', (196, 704), 90, tex='art/shared/rope.png'); s.rope('Cable/HangRight', (276, 704), 90, tex='art/shared/rope.png')
    s.node('Treasure'); s.treasure(424, 1076, .30); s.node('Heroes'); s.node('Steam'); explorers(s, 88, 853, 1180, .38, 150.); s.node('Pins'); s.node('Front'); s.save()


def board_118():
    s = Scene(118, gate_pins=['north', 'south', 'exit', 'cart', 'catch', 'floor'], pin_scales=dict(north=.56, south=.56, key=.60, rocks=.60, bell=.58, cart=.50, catch=.50, exit=.60, floor=.52), gate_slot_y=230., ledge_y=1326., treasure_x=196., gate_lift=420., coins_at=coins(58, 1326, .30))
    s.node('Scenery'); s.pic('Scenery/Hall', 'art/level_118/hall.png', (0, 170), mat=None); s.light([(490, 1040, 170), (420, 1200, 130), (128, 622, 150), (676, 618, 130), (748, 860, 140), (214, 1168, 140)]); s.pic('Light/KeyBeam', 'art/shared/key_beam.png', (110, 236), mat='add')
    s.node('Trap')
    for i in range(3): s.pic(f'Trap/Plank{i}', 'art/level_115/road.png', (458 + 32 * i, 1341), corner=False, region_enabled=True, region_rect=f'Rect2({32 * i}, 0, 32, 58)')
    s.node('Links'); line(s, 'Links/KeyLine', 10., default_color=(1., .96, .88, 1.)); line(s, 'Links/PlateLine', 13., texture=s.res('art/shared/chain_along.png'), default_color=(1., 1., 1., 1.))
    for i, (x, y) in enumerate(((799, 1344), (213, 1344), (207, 1182), (150, 1182))): s.pic(f'Links/Turn{i}', 'art/shared/pulley.png', (x, y), .46, corner=False)
    s.pic('Links/Lockbox', 'art/level_118/lockbox.png', (104, 760), 1.2, offset=(-31, -57)); s.pic('Links/Pedal', 'art/level_114/button.png', (676, 726), .72, offset=(-64, 0), region_enabled=True, region_rect='Rect2(26, 0, 144, 55)'); line(s, 'Links/Leash', 8.)
    s.pic('Links/Plate', 'art/shared/button_plain.png', (790, 948), .8, offset=(-90, 0), region_enabled=True, region_rect='Rect2(0, 0, 170, 47)'); s.pic('Links/Hook', 'art/level_14/stone.png', (852, 842), .24, corner=False)
    s.pic('Links/Winch', 'art/level_112/wheel.png', (490, 312), .66, corner=False)
    [s.pic(f'Links/LiftTurn{i}', 'art/shared/pulley.png', (x, 384), .62, corner=False) for i, x in enumerate((394, 586))]; s.node('Lift', position=(490, 512)); s.rope('Lift/ChainLeft', (-96, 4), 900, scale=(.9, -.9)); s.rope('Lift/ChainRight', (96, 4), 900, scale=(.9, -.9)); s.pic('Lift/LeafLeft', 'art/level_111/leaf.png', (-105, -14), (.94, 1.)); s.pic('Lift/LeafRight', 'art/level_111/leaf.png', (105, -14), (-.94, 1.))
    s.pic('Rock', 'art/level_15/boulder_2.png', (790, 454), .58, corner=False); cart(s, 'Cart', 668, 980, .72, ('art/level_115/straw_heap.png', (-75, -152)))
    s.node('Treasure'); s.treasure(58, 1326, .30); s.pic('Treasure/KeyGlow', 'art/shared/glow_soft.png', (0, 0), .62, 'add'); s.pic('Treasure/Key', 'art/level_14/key.png', (216, 426), .62, corner=False)
    s.clip('Doorway', 52, 1194, 186, 1330); s.pic('Doorway/DoorwayInside/Door', 'art/level_109/bars.png', (53, 1177), (.465, .40), modulate=(1.7, 1.65, 1.6, 1.))
    s.node('Heroes'); s.node('Steam'); explorers(s, 440, 540, 512, .36, 170.); s.node('Pins'); s.node('Front'); s.save()


def crusher(s, x, y, stone):
    """The plate of level 5 turned over and hung on two chains, the wheel that lets it down and the stone that can jam it.
    No rod: a golden bar behind the golden pin would draw a cross."""
    s.script('Crusher', 'scripts/crusher.gd', position=(x, y)); s.node('Crusher/Rig'); [s.rope(f'Crusher/Rig/Rig{side}', (at, -4), 60, .8) for side, at in (('Left', -56), ('Right', 56))]
    s.rope('Crusher/Rig/RigTop', (56, -88), 140, .8, rotation=1.5708)
    s.pic('Crusher/Plate', 'art/level_14/press.png', (87, 0), .40, rotation=1.5708); s.pic('Crusher/RigWheel', 'art/shared/pulley.png', (-56, -66), 1.05, corner=False)
    s.pic('Crusher/Gear', 'art/level_14/gear.png', (52, -66), .36, corner=False); s.pic('Crusher/Stone', 'art/level_14/stone.png', (62, stone - y), .27, corner=False)


def board_119():
    s = Scene(119, gate_pins=['gate', 'raft', 'chain'], pin_scales=dict(stop=.60, raft=.56, chain=.56, fuse=.56, flood=.60, gate=.60, key=.58, lift=.56, drain=.60), gate_slot_y=600., ledge_y=1180., treasure_x=726., gate_lift=420., award_at=(420., 452.), coins_at=coins(792, 640, .27))
    s.node('Scenery'); s.pic('Scenery/Hall', 'art/level_119/hall.png', (0, 170), mat=None); s.pic('Scenery/Tank', 'art/level_108/tank.png', (90, 354), (216 / 259., .96), 'tank:level=1.0'); s.light([(92, 1026, 140), (515, 936, 180), (364, 498, 120), (700, 1036, 120), (840, 552, 110)]); s.pic('Light/FlameGlow', 'art/shared/glow_soft.png', (520, 410), .8, 'add', corner=False); s.pic('Light/KeyBeam', 'art/shared/key_beam.png', (622, 186), mat='add')
    s.node('Masonry'); s.pic('Masonry/PulleyTop', 'art/shared/pulley.png', (620, 650), corner=False); dock_parts(s, 264, 655, 620, 650, 884, (297, 512)); s.pic('Drop/DropInside/Raft/Strap', 'art/level_108/strap.png', (-80, -100)); s.pic('Flow/Seal', 'art/level_119/seal.png', (266, 566), .86, offset=(-5, -9)); pool(s, 'Flow/Stuck', [(270, 512), (322, 512), (322, 562), (270, 562)])
    s.node('Clock'); s.pic('Clock/Anvil', 'art/level_113/anvil.png', (524, 418), .8, corner=False); s.node('Clock/Barrels'); s.pic('Clock/Barrels/Barrel', 'art/level_113/barrel.png', (590, 540), .92, corner=False)
    s.node('Clock/Cord', 'Line2D', width=8., texture=s.res('art/level_113/cord.png'), texture_mode=1, joint_mode=2, texture_repeat=2)
    s.node('Clock/Drum', position=(426, 420), scale=(.66, .66))
    for i in range(5): a = math.radians(-36 - 72 * i); s.pic(f'Clock/Drum/Tooth{i}', 'art/level_113/tooth.png', (86 * math.cos(a), 86 * math.sin(a)), offset=(-26, -46), rotation=a + math.pi / 2)
    s.pic('Clock/Drum/Wheel', 'art/level_113/drum.png', (0, 0), corner=False); burning(s, 'Clock/Flame', (520, 410))
    crusher(s, 144, 862, 626)
    [s.pic(f'Masonry/LiftTurn{i}', 'art/shared/pulley.png', (x, 482), .56, corner=False) for i, x in enumerate((673, 781))]; s.node('Lift', position=(727, 1180)); s.rope('Lift/ChainLeft', (-54, 4), 1000, scale=(.8, -.8)); s.rope('Lift/ChainRight', (54, 4), 1000, scale=(.8, -.8)); s.pic('Lift/LeafLeft', 'art/level_111/leaf.png', (-64, -10), (.57, .8)); s.pic('Lift/LeafRight', 'art/level_111/leaf.png', (64, -10), (-.57, .8)); s.pic('Lift/Collar', 'art/level_111/collar.png', (54, -350), .9, corner=False)
    s.node('Treasure'); s.treasure(792, 640, .27, True); s.pic('Treasure/KeyGlow', 'art/shared/glow_soft.png', (0, 0), .62, 'add'); s.pic('Treasure/Key', 'art/level_14/key.png', (727, 362), .60, corner=False)
    s.node('Heroes'); s.node('Steam'); s.hero(140, 1180, .42, 165.); s.node('Pins'); s.node('Front'); s.save()


def board_120():
    s = Scene(120, gate_pins=['partner', 'scout', 'bridge'], pin_scales=dict(stop=.58, bait=.58, cage=.58, lava=.56, water=.56, scout=.58, key=.58, partner=.56, winch=.56, bridge=.52, spill=.56), gate_slot_y=820., ledge_y=1200., treasure_x=720., gate_lift=420., coins_at=coins(740, 464, .27), award_at=(470., 700.))
    s.node('Lair'); s.pic('Lair/PenWall', 'art/level_120/pen.png', (270, 1000), mat=None); s.node('Lair/Stage'); s.node('Scenery')
    s.pic('Scenery/Hall', 'art/level_120/hall.png', (0, 170), mat=None); s.light([(92, 1048, 130), (302, 962, 140), (587, 884, 150), (830, 1068, 130), (728, 888, 120), (476, 1094, 100)]); s.pic('Light/Dawn', 'art/shared/glow_soft.png', (781, 420), 2.6, 'add', corner=False, modulate=(.34, .20, .10, 1.)); s.pic('Light/ChannelGlow', 'art/shared/glow_soft.png', (587, 580), 1.7, 'add', corner=False)
    s.pic('Scenery/Door', 'art/level_109/bars.png', (274, 598), .60); [s.pic(f'Scenery/WinchTurn{i}', 'art/shared/pulley.png', (x, 356), .56, corner=False) for i, x in enumerate((703, 859))]
    s.node('Gap'); s.pic('Gap/Trap', 'art/level_113/bed.png', (517, 1268), (.73, .9)); s.pic('Gap/Crust', 'art/level_102/bridge.png', (513, 1187), (.545, .84), 'cooling_rock:heat_map=art/level_102/bridge_heat.png', visible=False); s.pic('Gap/Plug', 'art/level_102/bridge.png', (512, 520), (.615, .92), 'cooling_rock:heat_map=art/level_102/bridge_heat.png', visible=False)
    s.pic('Gap/WaterTank', 'art/level_108/tank.png', (512, 350), (150 / 259., .66), 'tank:level=1.0'); s.pic('Gap/LavaTank', 'art/level_102/lava.png', (512, 520), (150 / 244., .80), 'tank:level=1.0|swell=1.2')
    stream(s, 'Gap/LavaFall', 587, 616, 56, 640, lava=True); stream(s, 'Gap/WaterFall', 587, 446, 44, 750); pool(s, 'Gap/Trough', [(521, 1186), (640, 1186), (640, 1270), (521, 1270)], lava=True, swell=1.2)
    s.pic('Gap/Pipe', 'art/level_113/vent.png', (781, 1366), (.62, -.56), offset=(-48, 0)); stream(s, 'Gap/Jet', 781, 1230, 60, 230, rotation=math.pi, narrow=1.3)
    s.node('Road'); s.script('Road/Beast', 'scripts/beast.gd', position=(356, 1212), scale=(.35, .35)); s.pic('Road/Beast/BeastShadow', 'art/shared/glow_soft.png', (-190, -22), (3., .26), None, modulate=(0., 0., 0., .8)); s.pic('Road/Beast/Tail', 'art/level_109/tail.png', (302, -22), offset=(0, -55)); s.script('Road/Beast/Crocodile', 'scripts/crocodile.gd')
    s.node('Catch', position=(362, 498)); s.rope('Catch/Line', (0, -78), 40, tex='art/shared/rope.png', scale=(.75, 1.)); s.pic('Catch/Fish', 'art/level_109/fish.png', (0, 0), .60, corner=False, rotation=-1.5708)
    crusher(s, 146, 916, 718)
    s.node('Winch', position=(781, 1200)); s.rope('Winch/ChainLeft', (-78, 4), 1000, scale=(.8, -.8)); s.rope('Winch/ChainRight', (78, 4), 1000, scale=(.8, -.8)); s.pic('Winch/Car', 'art/level_120/car.png', (-86, -7), (.977, 1.)); s.pic('Winch/Step', 'art/level_114/button.png', (-44, -20), .5, offset=(-64, 0), region_enabled=True, region_rect='Rect2(26, 0, 144, 48)'); s.pic('Winch/Collar', 'art/level_111/collar.png', (78, -300), .8, corner=False)
    s.pic('Chute', 'art/level_120/chute.png', (867, 756), offset=(-77, -12))
    s.node('Treasure'); s.treasure(740, 464, .27, True); s.pic('Treasure/KeyGlow', 'art/shared/glow_soft.png', (0, 0), .62, 'add'); s.pic('Treasure/Key', 'art/level_14/key.png', (820, 640), .56, corner=False)
    s.node('Heroes'); s.node('Steam'); s.hero(196, 1200, .36, 175.); s.hero(88, 1200, .36, 175., 'Explorer', 'explorer', 'ExplorerGlow', 'ExplorerShadow'); s.node('Pins'); s.node('Front'); s.save()


def board_111():
    s = Scene(111, gate_pins=['gate', 'floor'], pin_scales=dict(dock=.62, gate=.60, key=.66, latch=.60, floor=.50), gate_slot_y=690., ledge_y=1010., treasure_x=700., gate_lift=420., award_at=(338., 452.), coins_at=coins(738, 650, .40))
    s.node('Scenery'); s.pic('Scenery/Hall', 'art/level_111/hall.png', (0, 170), mat=None)
    s.light([(150, 878, 150), (640, 520, 150), (186, 1210, 150)]); s.node('Treasure'); s.node('Heroes')
    s.pic('Light/KeyBeam', 'art/shared/key_beam.png', (346, 236), mat='add')
    s.node('Shaft'); s.rope('Shaft/WeightChain', (716, 740), 200); s.pic('Shaft/Weight', 'art/level_14/stone.png', (716, 838), .50, corner=False)
    s.node('Lift', position=(452, 1240)); s.rope('Lift/ChainLeft', (-92, 6), 1000, scale=(1., -1.)); s.rope('Lift/ChainRight', (92, 6), 1000, scale=(1., -1.))
    s.pic('Lift/LeafLeft', 'art/level_111/leaf.png', (-112, -14), offset=(0, 0)); s.pic('Lift/LeafRight', 'art/level_111/leaf.png', (112, -14), (-1., 1.))
    line(s, 'Shaft/Link', 14., texture=s.res('art/shared/chain_along.png'), default_color=(1., 1., 1., 1.), points=points((560, 596), (690, 611), (702, 615), (711, 624), (715, 636), (715, 656))); s.pic('Shaft/PulleyWeight', 'art/shared/pulley.png', (693, 634), .8, corner=False); s.pic('Shaft/PulleyLeft', 'art/shared/pulley.png', (360, 588), corner=False); s.pic('Shaft/PulleyRight', 'art/shared/pulley.png', (544, 588), corner=False)
    s.pic('Lift/Collar', 'art/level_111/collar.png', (-92, -262), corner=False)
    s.treasure(738, 650, .40, True)
    s.pic('Treasure/KeyGlow', 'art/shared/glow_soft.png', (0, 0), .62, 'add'); s.pic('Treasure/Key', 'art/level_14/key.png', (452, 440), .72, corner=False)
    s.node('Steam'); s.hero(140, 1010); s.node('Pins'); s.node('Front'); s.save()


def board_110():
    s = Scene(110, gate_pins=['gate', 'shield'], pin_scales=dict(switch=.60, cart=.60, rocks=.62, shield=.58, water=.62, gate=.62, bridge=.60), gate_slot_y=640., ledge_y=1040., treasure_x=744., gate_lift=430., award_at=(566., 372.), coins_at=coins(784, 1150, .34),
              guard_at=(560, 985), alcove_at=(560, 984), guard_size=.44, alcove_size=.30, cart_stop=566., rock_seat=(0., -92.))
    s.node('Scenery'); s.pic('Scenery/Hall', 'art/level_110/hall.png', (0, 170), mat=None); s.light([(120, 902, 150), (806, 782, 170), (400, 780, 150)]); s.node('Treasure'); s.node('Heroes')
    s.node('Pipes'); s.pic('Pipes/Water', 'art/level_108/tank.png', (96, 379), (220 / 259., .86), 'tank:level=1.0'); s.pic('Pipes/Pipe', 'art/level_110/pipe.png', (352, 508)); s.script('Pipes/Stream', 'scripts/stream.gd', position=(570, 1122), size=(34., 118.))
    s.node('Den'); channel(s, 569, 1240, .60)
    s.pic('Pipes/Shield', 'art/level_110/shield.png', (446, 1060))
    s.node('Track'); s.rope('Track/DeckChainLeft', (470, 640), 350, .8, modulate=(.55, .55, .6, 1.)); s.rope('Track/DeckChainRight', (690, 640), 350, .8, modulate=(.55, .55, .6, 1.)); s.pic('Track/Deck', 'art/level_110/deck.png', (435, 972))
    s.rope('Track/Chain', (350, 716), 284, .9, rotation=-.292); s.node('Track/Plank', position=(280, 1040)); s.pic('Track/Plank/Boards', 'art/level_110/plank.png', (-66, -13)); half = dict(region_enabled=True, visible=False)
    s.pic('Track/HalfLeft', 'art/level_110/plank.png', (247, 1056), corner=False, region_rect='Rect2(0, 0, 66, 58)', **half); s.pic('Track/HalfRight', 'art/level_110/plank.png', (313, 1056), corner=False, region_rect='Rect2(66, 0, 66, 58)', **half)
    s.pic('Track/Tongue', 'art/level_110/tongue.png', (345, 1046), offset=(-12, -20))
    s.script('Giant', 'scripts/giant.gd', position=(560, 985)); s.pic('Rock', 'art/level_15/boulder_2.png', (560, 488), .62, corner=False); cart(s, 'Cart', 690, 985, .82)
    s.treasure(784, 1150, .34); s.node('Steam'); s.hero(118, 1040, .42); s.node('Pins'); s.node('Front'); s.save()


def board_112():
    s = Scene(112, gate_pins=[], pin_scales=dict(left=.58, right=.58, sand=.60, bell=.58, catch=.58, axle=.58), gate_slot_y=640., ledge_y=1150., treasure_x=134., coins_at=coins(56, 1150, .30))
    s.node('Scenery'); s.pic('Scenery/Hall', 'art/level_112/hall.png', (0, 170), mat=None); s.light([(116, 980, 160), (822, 890, 170), (620, 812, 120)]); s.node('Treasure'); s.node('Heroes')
    s.pic('Scenery/Dial', 'art/level_112/dial.png', (352, 981)); s.rope('Scenery/FlapChain', (177, 738), 495, .7)
    s.rope('Scenery/BellChain', (510, 292), 40); s.pic('Scenery/Bell', 'art/level_109/bell.png', (510, 326), .92, offset=(-75, -6))
    s.node('Machine'); s.pic('Machine/Wheel', 'art/level_112/wheel.png', (500, 1131), corner=False); s.pic('Machine/Pawl', 'art/level_112/pawl.png', (608, 1164), offset=(-58, -18), rotation=.55)
    s.pic('Machine/PanLeft', 'art/level_112/pan.png', (258, 1079), .92, offset=(-95, -14)); s.pic('Machine/PanRight', 'art/level_112/pan.png', (742, 1079), .92, offset=(-95, -14))
    s.node('Machine/Scale', position=(500, 1131)); s.pic('Machine/Scale/Needle', 'art/level_112/needle.png', (0, 0), offset=(-14, -108)); s.pic('Machine/Scale/Beam', 'art/level_112/beam.png', (-260, -38))
    s.pic('Machine/Flap', 'art/level_112/flap.png', (166, 1156), offset=(-9, -18), rotation=-1.45); s.pic('Machine/Sand', 'art/level_112/sandbag.png', (738, 626), .86, corner=False)
    s.treasure(56, 1150, .30); s.node('Steam'); s.hero(214, 692, .40, 150.); s.hero(340, 692, .40, 150., 'Explorer', 'explorer', 'ExplorerGlow', 'ExplorerShadow'); s.node('Pins'); s.node('Front'); s.save()


def burning(s, path, at, **props):
    """Embers that fly from one spot, off until the script lights them."""
    base = dict(position=at, material=s.material('add'), texture=s.res('art/shared/ember.png'), emitting=False, amount=16, lifetime=.5, direction=(0., -1.), spread=180., gravity=(0., 300.), initial_velocity_min=30., initial_velocity_max=130., scale_amount_min=.3, scale_amount_max=.8); base.update(props); s.node(path, 'CPUParticles2D', **base)


def board_113():
    s = Scene(113, gate_pins=['gate', 'trolley'], pin_scales=dict(key=.60, guard=.60, fuse=.60, trolley=.50, gate=.62, vent=.58), gate_slot_y=780., ledge_y=1326., treasure_x=390., gate_lift=480., coins_at=coins(452, 1271, .30))
    s.node('Scenery'); s.pic('Scenery/Hall', 'art/level_113/hall.png', (0, 170), mat=None); s.pic('Scenery/Rails', 'art/level_113/rails.png', (430, 1314))
    s.light([(104, 1120, 160), (540, 1050, 170), (772, 384, 170), (110, 672, 120)]); s.pic('Light/KeyBeam', 'art/shared/key_beam.png', (62, 296), mat='add')
    s.pic('Light/RainGlow', 'art/shared/glow_soft.png', (472, 1302), (2.0, .6), 'add', corner=False); s.pic('Light/FlameGlow', 'art/shared/glow_soft.png', (682, 456), .8, 'add', corner=False)
    s.node('Clock'); s.pic('Clock/Anvil', 'art/level_113/anvil.png', (644, 450), corner=False); s.node('Clock/Barrels'); s.pic('Clock/Barrels/BarrelBack', 'art/level_113/barrel.png', (796, 583), .92, corner=False, modulate=(.78, .74, .78, 1.)); s.pic('Clock/Barrels/BarrelFront', 'art/level_113/barrel.png', (738, 592), .98, corner=False)
    s.node('Clock/Cord', 'Line2D', width=8., texture=s.res('art/level_113/cord.png'), texture_mode=1, joint_mode=2, texture_repeat=2)
    s.node('Clock/Drum', position=(492, 450), scale=(.95, .95))
    for i in range(3): a = math.radians(-60 - 120 * i); s.pic(f'Clock/Drum/Tooth{i}', 'art/level_113/tooth.png', (86 * math.cos(a), 86 * math.sin(a)), offset=(-26, -46), rotation=a + math.pi / 2)
    s.pic('Clock/Drum/Wheel', 'art/level_113/drum.png', (0, 0), corner=False)
    burning(s, 'Clock/Flame', (682, 456)); s.clip('Clock/Fall', 380, 686, 590, 1332); burning(s, 'Clock/Fall/FallInside/Rain', (472, 688), amount=30, lifetime=1.24, emission_shape=3, emission_rect_extents=(62., 4.), direction=(0., 1.), spread=12., gravity=(0., 640.), initial_velocity_min=50., initial_velocity_max=150., scale_amount_min=.35, scale_amount_max=.85)
    s.node('Treasure'); w = [('WheelBack', 697), ('WheelFront', 793)]
    s.pic('Treasure/Bed', 'art/level_113/bed.png', (659, 1265)); [s.pic('Treasure/' + n, 'art/level_106/wheel.png', (x, 1307), .30, corner=False) for n, x in w]
    s.treasure(697, 1271, .30, True)
    s.pic('Steam/Canopy' if False else 'Clock/Canopy', 'art/level_113/canopy.png', (598, 915), offset=(-206, -17), rotation=1.5); s.pic('Clock/Vent', 'art/level_113/vent.png', (700, 912))
    s.node('Heroes'); s.node('Steam'); s.pic('Clock/KeyGlow', 'art/shared/glow_soft.png', (0, 0), .62, 'add'); s.pic('Clock/Key', 'art/level_14/key.png', (166, 486), .66, corner=False)
    s.hero(136, 1326, .47); s.node('Pins'); s.node('Front'); s.save()


def board_114():
    s = Scene(114, gate_pins=['gate'], pin_scales=dict(bucket=.58, water=.60, gate=.62, tip=.58, drain=.56, hook=.58), gate_slot_y=640., ledge_y=1326., treasure_x=722., gate_lift=480., coins_at=coins(760, 1326, .29))
    s.node('Scenery'); s.pic('Scenery/Hall', 'art/level_114/hall.png', (0, 170), mat=None); s.light([(104, 1206, 150), (462, 1040, 180), (806, 1090, 170), (560, 366, 140)]); channel(s, 622, 1326, .74, .8)
    s.node('Pipes'); s.pic('Pipes/Water', 'art/level_108/tank.png', (98, 348), (298 / 259., 1.), 'tank:level=1.0'); s.pic('Pipes/Tap', 'art/level_114/tap.png', (418, 420)); s.script('Pipes/TapStream', 'scripts/stream.gd', position=(452, 476), size=(26., 166.))
    s.pic('ButtonFrame', 'art/level_114/button_frame.png', (252, 1304), mat='smooth')
    s.node('Haul', 'Line2D', width=11., texture=s.res('art/level_113/cord.png'), texture_mode=1, joint_mode=2, texture_repeat=2, default_color=(1., .96, .88, 1.)); s.pic('Treadle', 'art/level_114/button.png', (240, 1279), mat='smooth'); s.pic('ButtonBar', 'art/level_114/button_bar.png', (252, 1328), mat='smooth')
    s.node('Track', position=(240, 650)); s.pic('Track/Rail', 'art/level_114/track.png', (-10, -14), (.97, 1.)); s.pic('Track/PulleyLeft', 'art/shared/pulley.png', (31, 50), corner=False); s.pic('Track/PulleyRight', 'art/shared/pulley.png', (566, 50), corner=False)
    s.rope('Track/WeightChain', (516, 74), 70, .9); s.pic('Track/WeightPulley', 'art/shared/pulley.png', (516, 72), .72, corner=False); s.pic('Track/Weight', 'art/level_14/stone.png', (516, 186), .36, corner=False)
    s.node('Track/Hanger', position=(90, 0)); s.pic('Track/Hanger/Yoke', 'art/level_114/yoke.png', (-68, -24)); [s.pic(f'Track/Hanger/Roller{i}', 'art/shared/pulley.png', (x, -12), .72, corner=False) for i, x in enumerate((-46, 46))]
    s.node('Track/Hanger/Load', position=(0, 40)); [s.rope(f'Track/Hanger/Load/Rope{i}', (x, 4), 54, tex='art/shared/rope.png') for i, x in enumerate((-55, 55))]
    s.node('Track/Hanger/Load/Bucket', position=(0, 70)); s.pic('Track/Hanger/Load/Bucket/Tub', 'art/level_114/bucket.png', (-64, -16)); s.pic('Track/Hanger/Load/Bucket/Fill', 'art/level_114/bucket_water.png', (0, 2), corner=False, modulate=(1., 1., 1., 0.))
    s.node('Fall'); s.script('Fall/Stream', 'scripts/stream.gd', position=(330, 702), size=(34., 100.)); s.script('Fall/Pour', 'scripts/stream.gd', position=(618, 920), size=(46., 404.)); s.pic('Fall/Spout', 'art/level_114/spout.png', (302, 548), .78)
    s.node('Treasure'); s.treasure(760, 1326, .29); s.node('Heroes'); s.node('Steam'); s.hero(118, 1326, .47); s.node('Pins'); s.node('Front'); s.save()


def board_115():
    s = Scene(115, gate_pins=['gate', 'cart', 'bridge'], pin_scales=dict(bait=.56, cage=.58, cart=.50, rocks=.60, gate=.60, bridge=.50), gate_slot_y=900., ledge_y=1150., treasure_x=752., gate_lift=420., coins_at=coins(790, 1150, .27),
              guard_at=(626, 1150), alcove_at=(626, 1146), guard_size=.41, alcove_size=.25, cart_stop=540., rock_seat=(2., -122.), bounce=(.56, 64.))
    s.node('Lair'); s.pic('Lair/PenWall', 'art/level_115/pen.png', (226, 924), mat=None); s.node('Lair/Stage'); s.pic('Lair/Door', 'art/level_109/bars.png', (217, 650), .80, modulate=(1.7, 1.65, 1.6, 1.)); s.node('Scenery')
    s.pic('Scenery/Hall', 'art/level_115/hall.png', (0, 170), mat=None); s.light([(102, 1032, 130), (252, 776, 150), (808, 940, 180), (560, 892, 120)])
    s.rope('Scenery/BellChain', (334, 262), 92); s.pic('Scenery/Bell', 'art/level_109/bell.png', (334, 348), .84, offset=(-75, -6)); s.rope('Scenery/BellRope', (334, 482), 300, tex='art/shared/rope.png')
    s.node('Den'); s.clip('Doorway', 558, 940, 694, 1152); s.node('Bridge')
    for i in range(3): s.pic(f'Bridge/Plank{i}', 'art/level_115/road_cracked.png', (466 + 32 * i, 1166 + (1, 5, 2)[i]), corner=False, rotation=(.05, -.04, .06)[i], region_enabled=True, region_rect=f'Rect2({32 * i}, 0, 32, 58)')
    s.node('Road'); s.node('Road/Beast', position=(322, 1162), scale=(.40, .40)); s.pic('Road/Beast/BeastShadow', 'art/shared/glow_soft.png', (-190, -22), (3., .26), None, modulate=(0., 0., 0., .8)); s.pic('Road/Beast/Tail', 'art/level_109/tail.png', (302, -22), offset=(0, -55)); s.script('Road/Beast/Crocodile', 'scripts/crocodile.gd')
    s.node('Catch', position=(338, 868)); s.rope('Catch/Line', (0, -78), 40, tex='art/shared/rope.png', scale=(.75, 1.)); s.pic('Catch/Fish', 'art/level_109/fish.png', (0, 0), .66, corner=False, rotation=-1.5708)
    s.script('Giant', 'scripts/giant.gd', position=(626, 1150)); s.pic('Rock', 'art/level_15/boulder_2.png', (626, 520), .62, corner=False); s.node('Treasure'); s.treasure(790, 1150, .27); cart(s, 'Cart', 742, 1150, .76, ('art/level_115/straw_heap.png', (-75, -152)))
    s.node('Heroes'); s.node('Steam'); s.hero(118, 1150, .42, 160.); s.node('Pins'); s.node('Front'); s.save()


if __name__ == '__main__':
    for b in sys.argv[1:] or [k[6:] for k in list(globals()) if k.startswith('board_')]: globals()['board_' + b]()
