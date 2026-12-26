"""Films every disaster of the album from its recipe, with sound, for the share sheet.

python3 tools/film.py [part of a slug ...]   needs godot, xvfb-run and ffmpeg

Writes clips/SLUG.mp4 (540 x 960), clips/SLUG.still, a JPEG file, and, for the short versions, the
picture of the album page in art/album. Film again after any change to a scene."""
import os, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FPS = 30
# slug, title, board, pulls, reason, picture at this share of the clip, middle and width of the page picture
FILMS = [
    ("13_crocodile", "BLESS YOU", 13, "gate", "crocodile", 0.94, (470, 935), 941),
    ("13_solid_plug_above_crocodile", "THE LAST DROP", 13, "water", "solid_plug_above_crocodile", 0.76, (300, 960), 760),
    ("13_hot_trench", "BLOWN OUT", 13, "lava,gate", "hot_trench", 0.46, (330, 930), 800),
    ("15_bridge_collapsed", "MIND THE STEP", 15, "bridge", "bridge_collapsed", 0.84, (520, 1240), 800),
    ("14_crusher_passed_stop_slot", "THE COAT RACK", 14, "gate", "crusher_passed_stop_slot", 0.80, (400, 930), 780),
    ("106_runaway_cart", "SPARE WHEEL", 106, "ore", "runaway_cart", 0.90, (300, 1010), 700),
]
LONG = ["13_crocodile", "13_solid_plug_above_crocodile", "13_hot_trench"]


def run(*args, **more):
    return subprocess.run(args, check=True, capture_output=True, text=True, **more).stdout


def caption(title, path):
    """The name of the disaster and of the game, on the dark water below the board."""
    image = Image.new("RGBA", (941, 1672), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    face = next(os.path.join(d, f) for d, _, fs in os.walk(os.path.join(ROOT, "art")) for f in fs if f.endswith((".ttf", ".otf", ".woff2")) and not f.endswith(".woff2"))
    for words, size, y, color in ((title, 62, 1548, (255, 214, 120)), ("ONE WRONG PIN", 36, 1610, (243, 232, 208))):
        font = ImageFont.truetype(face, size)
        draw.text((470, y), words, font=font, fill=color, anchor="mm", stroke_width=7, stroke_fill=(8, 12, 20))
    image.save(path)


def film(job):
    slug, title, board, pulls, reason, share, middle, wide, variant = job
    title = {"13_crocodile_long": "THE NEW HAT"}.get(slug + ("_long" if variant == "encore" else ""), title)
    name = slug + ("_long" if variant == "encore" else "")
    with tempfile.TemporaryDirectory() as folder:
        movie, plate = folder + "/raw.avi", folder + "/caption.png"
        log = subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 941x1672x24", "godot", "--path", ".", "--language", "he", "--rendering-driver", "opengl3",
            "--resolution", "941x1672", "--write-movie", movie, "--fixed-fps", str(FPS), "--script", "tools/record.gd", "--",
            f"board:{board}", f"tape:{board}:{pulls}:{reason}:{variant}"], cwd=ROOT, capture_output=True, text=True).stdout
        start, end = (int(re.search(r"FILM %s (\d+)" % word, log).group(1)) / FPS for word in ("from", "to"))
        start, end = max(start - 0.45, 0), end - 0.10
        caption(title, plate)
        long = end - start
        out = os.path.join(ROOT, "clips", name)
        run("ffmpeg", "-y", "-v", "error", "-ss", f"{start:.3f}", "-t", f"{long:.3f}", "-i", movie, "-i", plate, "-filter_complex",
            f"[0:v][1:v]overlay,scale=540:960:flags=lanczos,tpad=stop_mode=clone:stop_duration=0.7,format=yuv420p[v];[0:a]apad=pad_dur=0.7,afade=t=out:st={long + 0.3:.2f}:d=0.4,loudnorm=I=-17:TP=-2:LRA=11,aresample=44100[a]",
            "-map", "[v]", "-map", "[a]", "-t", f"{long + 0.7:.3f}", "-r", str(FPS), "-c:v", "libx264", "-preset", "slow", "-crf", "27", "-profile:v", "main",
            "-c:a", "aac", "-b:a", "96k", "-movflags", "+faststart", "-map_metadata", "-1", out + ".mp4")
        run("ffmpeg", "-y", "-v", "error", "-ss", f"{long * share:.3f}", "-i", out + ".mp4", "-frames:v", "1", "-q:v", "4", "-f", "image2", "-c:v", "mjpeg", out + ".still")
        if variant == "quick":
            still = folder + "/still.png"
            run("ffmpeg", "-y", "-v", "error", "-ss", f"{start + long * share:.3f}", "-i", movie, "-frames:v", "1", still)
            high = wide * 210 / 408
            box = [middle[0] - wide / 2, middle[1] - high / 2]
            box = [min(max(box[0], 0), 941 - wide), min(max(box[1], 0), 1672 - high)]
            Image.open(still).convert("RGB").crop((box[0], box[1], box[0] + wide, box[1] + high)).resize((612, 315), Image.LANCZOS).save(os.path.join(ROOT, "art/album", slug + ".jpg"), quality=88)
        return f"{name}: {long + 0.7:.1f} s, {os.path.getsize(out + '.mp4') // 1024} KB" + ("  ERRORS" if "SCRIPT ERROR" in log else "")


jobs = [f + ("quick",) for f in FILMS] + [f + ("encore",) for f in FILMS if f[0] in LONG]
if len(sys.argv) > 1:
    jobs = [j for j in jobs if ("--short" not in sys.argv or j[-1] == "quick") and any(a in j[0] + ("_long" if j[-1] == "encore" else "") for a in sys.argv[1:])]
os.makedirs(os.path.join(ROOT, "clips"), exist_ok=True)
with ThreadPoolExecutor(3) as pool:
    for line in pool.map(film, jobs):
        print(line, flush=True)
