"""Write the scenes of boards 110 to 115 from short descriptions.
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


def cart(s, path, x, y, k):
    """The mine cart with stuffed padding along its rim. Things that fall in go to Load."""
    s.node(path, position=(x, y), scale=(k, k)); s.pic(path + '/PadsBack', 'art/shared/pads.png', (-66, -108), .88, modulate=(.55, .5, .55, 1.)); s.node(path + '/Load'); s.pic(path + '/Pads', 'art/shared/pads.png', (-66, -98), .88); s.pic(path + '/Body', 'art/level_106/cart.png', (-69, -88), .49)
    s.pic(path + '/WheelBack', 'art/level_106/wheel.png', (-36, -18), .295, corner=False); s.pic(path + '/WheelFront', 'art/level_106/wheel.png', (34, -18), .295, corner=False)


def coins(x, y, k): return (x + 152.7 * k, y - 289.3 * k + 128.2 * k)


def board_111():
    s = Scene(111, gate_pins=['gate', 'floor'], pin_scales=dict(dock=.62, gate=.60, key=.66, latch=.60, floor=.50), gate_slot_y=690., ledge_y=1010., treasure_x=700., gate_lift=420., coins_at=coins(738, 650, .40))
    s.node('Scenery'); s.pic('Scenery/Hall', 'art/level_111/hall.png', (0, 170), mat=None)
    s.light([(150, 878, 150), (640, 520, 150), (186, 1210, 150)]); s.node('Treasure'); s.node('Heroes')
    s.pic('Light/KeyBeam', 'art/shared/key_beam.png', (346, 236), mat='add')
    s.node('Shaft'); s.rope('Shaft/WeightChain', (716, 740), 200); s.pic('Shaft/Weight', 'art/level_14/stone.png', (716, 838), .50, corner=False)
    s.node('Lift', position=(452, 1240)); s.rope('Lift/ChainLeft', (-92, 6), 1000, scale=(1., -1.)); s.rope('Lift/ChainRight', (92, 6), 1000, scale=(1., -1.))
    s.pic('Lift/LeafLeft', 'art/level_111/leaf.png', (-112, -14), offset=(0, 0)); s.pic('Lift/LeafRight', 'art/level_111/leaf.png', (112, -14), (-1., 1.))
    s.pic('Shaft/PulleyLeft', 'art/shared/pulley.png', (360, 588), corner=False); s.pic('Shaft/PulleyRight', 'art/shared/pulley.png', (544, 588), corner=False)
    s.pic('Lift/Collar', 'art/level_111/collar.png', (-92, -262), corner=False)
    s.treasure(738, 650, .40, True)
    s.pic('Treasure/KeyGlow', 'art/shared/glow_soft.png', (0, 0), .62, 'add'); s.pic('Treasure/Key', 'art/level_14/key.png', (452, 440), .72, corner=False)
    s.node('Steam'); s.hero(140, 1010); s.node('Pins'); s.node('Front'); s.save()


def board_110():
    s = Scene(110, gate_pins=['gate', 'shield'], pin_scales=dict(switch=.60, cart=.60, rocks=.62, shield=.58, water=.62, gate=.62, bridge=.60), gate_slot_y=640., ledge_y=1040., treasure_x=744., gate_lift=430., coins_at=coins(784, 1150, .34),
              guard_at=(560, 985), alcove_at=(560, 984), guard_size=.44, alcove_size=.30, cart_stop=566., rock_seat=(0., -92.))
    s.node('Scenery'); s.pic('Scenery/Hall', 'art/level_110/hall.png', (0, 170), mat=None); s.light([(120, 902, 150), (806, 782, 170), (400, 780, 150)]); s.node('Treasure'); s.node('Heroes')
    s.node('Pipes'); s.pic('Pipes/Water', 'art/level_108/tank.png', (96, 379), (220 / 259., .86), 'tank:level=1.0'); s.pic('Pipes/Pipe', 'art/level_110/pipe.png', (352, 508)); s.script('Pipes/Stream', 'scripts/stream.gd', position=(570, 1122), size=(34., 118.))
    s.node('Den'); channel(s, 569, 1240, .60)
    s.pic('Pipes/Shield', 'art/level_110/shield.png', (446, 1012))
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
    s.rope('Treasure/Coupling', (827, 1288), 36, .8, rotation=-1.35); s.treasure(697, 1271, .30, True)
    s.pic('Steam/Canopy' if False else 'Clock/Canopy', 'art/level_113/canopy.png', (598, 915), offset=(-206, -17), rotation=1.5); s.pic('Clock/Vent', 'art/level_113/vent.png', (700, 912))
    s.node('Heroes'); s.node('Steam'); s.pic('Clock/KeyGlow', 'art/shared/glow_soft.png', (0, 0), .62, 'add'); s.pic('Clock/Key', 'art/level_14/key.png', (166, 486), .66, corner=False)
    s.hero(136, 1326, .47); s.node('Pins'); s.node('Front'); s.save()


def board_114():
    s = Scene(114, gate_pins=['gate'], pin_scales=dict(bucket=.58, water=.60, gate=.62, tip=.58, drain=.56, hook=.58), gate_slot_y=640., ledge_y=1326., treasure_x=722., gate_lift=480., coins_at=coins(760, 1326, .29))
    s.node('Scenery'); s.pic('Scenery/Hall', 'art/level_114/hall.png', (0, 170), mat=None); s.light([(104, 1206, 150), (462, 1040, 180), (806, 1090, 170), (560, 366, 140)]); channel(s, 622, 1326, .74, .8)
    s.node('Pipes'); s.pic('Pipes/Water', 'art/level_108/tank.png', (98, 348), (298 / 259., 1.), 'tank:level=1.0'); s.pic('Pipes/Tap', 'art/level_114/tap.png', (418, 420)); s.script('Pipes/TapStream', 'scripts/stream.gd', position=(452, 476), size=(26., 166.))
    s.node('Haul', 'Line2D', width=7., texture=s.res('art/level_113/cord.png'), texture_mode=1, joint_mode=2, texture_repeat=2, default_color=(.82, .74, .66, 1.)); s.pic('Treadle', 'art/level_114/treadle.png', (268, 1306), mat='smooth')
    s.node('Track', position=(240, 650)); s.pic('Track/Rail', 'art/level_114/track.png', (-10, -14), (.97, 1.)); s.pic('Track/PulleyLeft', 'art/shared/pulley.png', (31, 50), corner=False); s.pic('Track/PulleyRight', 'art/shared/pulley.png', (566, 50), corner=False)
    s.rope('Track/WeightChain', (516, 74), 70, .9); s.pic('Track/WeightPulley', 'art/shared/pulley.png', (516, 72), .72, corner=False); s.pic('Track/Weight', 'art/level_14/stone.png', (516, 186), .36, corner=False)
    s.node('Track/Hanger', position=(90, 0)); s.pic('Track/Hanger/Yoke', 'art/level_114/yoke.png', (-68, -24)); [s.pic(f'Track/Hanger/Roller{i}', 'art/shared/pulley.png', (x, -12), .72, corner=False) for i, x in enumerate((-46, 46))]
    s.node('Track/Hanger/Load', position=(0, 40)); [s.rope(f'Track/Hanger/Load/Rope{i}', (x, 4), 54, tex='art/shared/rope.png') for i, x in enumerate((-55, 55))]
    s.node('Track/Hanger/Load/Bucket', position=(0, 70)); s.pic('Track/Hanger/Load/Bucket/Tub', 'art/level_114/bucket.png', (-64, -16)); s.pic('Track/Hanger/Load/Bucket/Fill', 'art/level_114/bucket_water.png', (0, 2), corner=False, modulate=(1., 1., 1., 0.))
    s.node('Fall'); s.script('Fall/Stream', 'scripts/stream.gd', position=(330, 702), size=(34., 100.)); s.script('Fall/Pour', 'scripts/stream.gd', position=(618, 920), size=(46., 404.)); s.pic('Fall/Spout', 'art/level_114/spout.png', (302, 548), .78)
    s.node('Treasure'); s.treasure(760, 1326, .29); s.node('Heroes'); s.node('Steam'); s.hero(118, 1326, .47); s.node('Pins'); s.node('Front'); s.save()


def board_115():
    s = Scene(115, gate_pins=['gate', 'cart', 'bridge'], pin_scales=dict(bait=.56, cage=.58, cart=.50, rocks=.60, gate=.60, bridge=.50), gate_slot_y=900., ledge_y=1150., treasure_x=752., gate_lift=420., coins_at=coins(790, 1150, .27),
              guard_at=(626, 1150), alcove_at=(626, 1148), guard_size=.41, alcove_size=.29, cart_stop=632., rock_seat=(0., -92.))
    s.node('Lair'); s.pic('Lair/PenWall', 'art/level_115/pen.png', (226, 924), mat=None); s.node('Lair/Stage'); s.pic('Lair/Door', 'art/level_109/bars.png', (217, 650), .80); s.node('Scenery')
    s.pic('Scenery/Hall', 'art/level_115/hall.png', (0, 170), mat=None); s.light([(102, 1032, 130), (252, 776, 150), (808, 940, 180), (560, 892, 120)])
    s.rope('Scenery/BellChain', (334, 262), 92); s.pic('Scenery/Bell', 'art/level_109/bell.png', (334, 348), .84, offset=(-75, -6)); s.rope('Scenery/BellRope', (334, 482), 300, tex='art/shared/rope.png')
    s.node('Den'); s.node('Bridge')
    for i in range(3): s.pic(f'Bridge/Plank{i}', 'art/level_115/road.png', (450 + 16 + 32 * i, 1166), corner=False, region_enabled=True, region_rect=f'Rect2({32 * i}, 0, 32, 58)')
    s.node('Road'); s.node('Road/Beast', position=(322, 1162), scale=(.40, .40)); s.pic('Road/Beast/BeastShadow', 'art/shared/glow_soft.png', (-190, -22), (3., .26), None, modulate=(0., 0., 0., .8)); s.pic('Road/Beast/Tail', 'art/level_109/tail.png', (302, -22), offset=(0, -55)); s.script('Road/Beast/Crocodile', 'scripts/crocodile.gd')
    s.node('Catch', position=(338, 868)); s.rope('Catch/Line', (0, -78), 40, tex='art/shared/rope.png', scale=(.75, 1.)); s.pic('Catch/Fish', 'art/level_109/fish.png', (0, 0), .66, corner=False, rotation=-1.5708)
    s.script('Giant', 'scripts/giant.gd', position=(626, 1150)); s.pic('Rock', 'art/level_15/boulder_2.png', (626, 520), .62, corner=False); s.node('Treasure'); s.treasure(790, 1150, .27); cart(s, 'Cart', 742, 1150, .76)
    s.node('Heroes'); s.node('Steam'); s.hero(118, 1150, .42, 160.); s.node('Pins'); s.node('Front'); s.save()


if __name__ == '__main__':
    for b in sys.argv[1:] or [k[6:] for k in list(globals()) if k.startswith('board_')]: globals()['board_' + b]()
