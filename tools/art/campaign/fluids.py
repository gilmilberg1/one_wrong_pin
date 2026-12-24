"""Bake the liquids of the campaign boards with the solver of the crocodile board.
Run one of them with its name, or all of them: python3 fluids.py [name]"""
import sys, os, shutil, tempfile
from kit import *
sys.path.insert(0, os.path.join(ROOT, 'tools', 'art', 'motion'))
import fluid


def steam_steps_drop():
    tank = [(342, 560), (598, 560), (598, 836), (522, 836), (522, 890), (418, 890), (418, 836), (342, 836)]
    room = [(140, 884), (790, 884), (790, 1322), (588, 1322), (588, 1350), (352, 1350), (352, 1322), (140, 1322)]
    seed = [(342, 688), (376, 684), (420, 692), (470, 695), (530, 684), (598, 688), (598, 815), (342, 815)]
    fluid.run('steam_steps_drop', seed, fluid.filled(tank, room), (260, 672, 420, 688), (342, 598, 815, 1, .17), 2.4, 2300, .012, space=4.4, up=420, kill=(1330, 5.5, 0))


def two_lamps_water():
    """Out of the upper tank, through the neck, onto the lava below."""
    from level_17 import WATER_ROOM, LAVA_ROOM
    free = fluid.filled(WATER_ROOM, LAVA_ROOM, [(338, 600), (575, 600), (575, 653), (338, 653)]); free[846:] = False
    seed = [(338, 426), (370, 416), (410, 406), (450, 414), (490, 428), (530, 428), (575, 414), (575, 628), (338, 628)]
    fluid.run('two_lamps_water', seed, free, (328, 396, 256, 456), (338, 575, 628, 1, .17), 2.3, 2300, .012, space=4.8, up=420, kill=(826, 6., 0))


def two_lamps_lava():
    """Through the funnel, over the chest and up between the two slides."""
    from level_17 import LAVA_ROOM, FUNNEL_IN
    free = fluid.filled(LAVA_ROOM, FUNNEL_IN, [(338, 900), (575, 900), (575, 930), (338, 930)], [(314, 1196), (597, 1196), (597, 1328), (314, 1328)], [(314, 1100), (384, 1100), (384, 1200), (314, 1200)], [(528, 1100), (597, 1100), (597, 1200), (528, 1200)])
    seed = [(338, 824), (400, 818), (460, 826), (575, 824), (575, 918), (338, 918)]
    fluid.run('two_lamps_lava', seed, free, (304, 768, 304, 576), (338, 575, 918, -1, .17), 3., 1700, .45, space=3.7, drag=1.5, up=330)


def raft_lock():
    """Out of the vault, down into the empty lock and away through the tunnel."""
    free = fluid.filled([(161, 300), (419, 300), (419, 482), (161, 482)], [(239, 470), (365, 470), (365, 540), (239, 540)], [(66, 536), (858, 536), (858, 1178), (66, 1178)], [(264, 1170), (655, 1170), (655, 1424), (264, 1424)], [(640, 1262), (940, 1262), (940, 1424), (640, 1424)])
    seed = [(161, 342), (419, 342), (419, 468), (161, 468)]
    fluid.run('raft_lock', seed, free, (160, 320, 752, 1104), (161, 419, 468, -1, .17), 2.6, 2300, .012, space=4.6, up=420, out_x=912, crops={'lock_fall': (160, 320, 264, 860), 'lock_surge': (264, 1180, 648, 244)})


if __name__ == '__main__':
    work = tempfile.mkdtemp(); os.makedirs(work + '/bake'); here = os.getcwd()
    for name in sys.argv[1:] or ['steam_steps_drop', 'two_lamps_water', 'two_lamps_lava', 'raft_lock']:
        os.chdir(work); globals()[name](); os.chdir(here); [shutil.copy(f'{work}/bake/{f}', ROOT + '/art/fluids/') for f in os.listdir(work + '/bake')]
