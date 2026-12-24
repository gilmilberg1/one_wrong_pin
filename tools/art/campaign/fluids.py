"""Bake the falling water of level 2 with the same solver as the crocodile board."""
import sys, os, shutil, tempfile
from kit import *
sys.path.insert(0, os.path.join(ROOT, 'tools', 'art', 'motion'))
import fluid

TANK = [(342, 560), (598, 560), (598, 836), (522, 836), (522, 890), (418, 890), (418, 836), (342, 836)]
ROOM = [(140, 884), (790, 884), (790, 1322), (588, 1322), (588, 1350), (352, 1350), (352, 1322), (140, 1322)]
WATER = [(342, 688), (376, 684), (420, 692), (470, 695), (530, 684), (598, 688), (598, 815), (342, 815)]

if __name__ == '__main__':
    work = tempfile.mkdtemp(); os.makedirs(work + '/bake'); here = os.getcwd(); os.chdir(work)
    free = fluid.filled(TANK, ROOM)
    fluid.run('steam_steps_drop', WATER, free, (260, 672, 420, 688), (342, 598, 815, 1, .17), 2.4, 2300, .012, space=4.4, up=420, kill=(1330, 5.5, 0))
    os.chdir(here); shutil.copy(work + '/bake/steam_steps_drop.png', ROOT + '/art/fluids/')
