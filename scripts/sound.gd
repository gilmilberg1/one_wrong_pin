class_name Sound
extends Node
## Everything that can be heard or felt. Boards and scenes only say what happened,
## Sound.play("chomp"), at the moment it can be seen. Main owns the one node.
##
## Quiet by design: while a board is warmed up or caught up behind the shade, while
## the app is in the background, and for whatever the player switched off. A restart
## cuts off what still rings, a pause holds it.

const FOLDER := "res://audio/%s.ogg"
const VOICES := 14
## Balance of the effects in dB. Whatever is missing plays at 0.
const LEVELS := {
	"ring_touch": -13.0, "ring_arm": -7.0, "pin_out": -3.0, "gate": -3.0, "tap": -13.0, "strain": -5.0, "grip": -11.0,
	"plip": -4.0, "blink": -9.0, "sniff": -4.0, "breath": -11.0, "hiss": -8.0, "water_pour": -6.0, "lava_pour": -3.0,
	"stone_set": -7.0, "fuse": -13.0, "coins": -7.0, "photo": -7.0, "step": -15.0, "whoosh_near": -5.0, "whoosh_up": -9.0,
	"flood": -5.0, "flush": -2.0, "music": -13.0, "squirt": -9.0, "bubble": -7.0, "creak": -6.0, "lamp_click": -9.0,
}
## The music plays one round, then the cave is quiet for a while.
const REST := 26.0

## Set while nothing may be heard: behind the shade, or in the background.
static var hushed := true
static var effects_on := true
static var music_on := true
static var touch_on := true
## What was played, newest last, for the tests: [name, board or null].
static var log: Array = []
static var pulses: Array = []
## Room 3 as it was in 0.21.0 had no sound. Main sets this for the comparison.
static var silent_board := false
static var _heard := {}

static var _me: Sound
static var _files := {}
## One strong pulse per outcome. A new pull allows the next one.
static var _spent := false

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _tune := AudioStreamPlayer.new()
var _wanted := false
var _rest := 0.0
var _fade: Tween
var _still := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_me = self
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	add_child(_tune)
	_tune.stream = _file("music")
	_tune.finished.connect(func() -> void: _rest = REST)


func _exit_tree() -> void:
	if _me == self:
		_me = null
		_files.clear()


func _process(delta: float) -> void:
	var still := get_tree().paused
	if still != _still:
		# What rings now waits for the end of the pause. Buttons are still heard.
		_still = still
		for voice in _voices:
			voice.stream_paused = still
	if _wanted and music_on and not hushed and not _tune.playing and not still:
		_rest -= delta / maxf(Engine.time_scale, 0.01)
		if _rest <= 0.0:
			_tune.volume_db = LEVELS.music
			_tune.play()


## Read the switches of the player again.
static func apply_options() -> void:
	effects_on = not Progress.option("no_effects")
	music_on = not Progress.option("no_music")
	touch_on = not Progress.option("no_touch")
	if _me != null and not music_on:
		_me._tune.stop()
		_me._rest = 0.6


## Let something be heard now. volume is on top of the balance above.
static func play(what: String, volume := 0.0, pitch := 1.0) -> void:
	if hushed or silent_board:
		return
	log.append(what)
	if log.size() > 400:
		log = log.slice(200)
	if not effects_on or _me == null:
		return
	var stream := _file(what)
	if stream == null:
		push_error("No sound called " + what)
		return
	var voice := _me._voices[_me._next]
	_me._next = (_me._next + 1) % VOICES
	voice.stop()
	voice.stream_paused = false
	voice.stream = stream
	voice.volume_db = LEVELS.get(what, 0.0) + volume - 3.0
	voice.pitch_scale = pitch
	voice.play()


## The same for things that happen many times at once, like falling stones: one of
## them is heard within the given milliseconds.
static func some(what: String, volume := 0.0, pitch := 1.0, gap := 140) -> void:
	var now := Time.get_ticks_msec()
	if hushed or now - int(_heard.get(what, -10000)) < gap:
		return
	_heard[what] = now
	play(what, volume, pitch)


## Cut off every effect, for a restart.
static func stop() -> void:
	if _me != null:
		for voice in _me._voices:
			voice.stop()


## A light tick in the hand, at the notch.
static func tick() -> void:
	_pulse(14, 0.35)


## The one strong pulse of an outcome. Any later one of the same pull is left out.
static func thump(ms := 70, strength := 0.9) -> void:
	if not _spent and not hushed:
		_spent = true
		_pulse(ms, strength)


## A new pull, so the next outcome may be felt again.
static func fresh() -> void:
	_spent = false


static func _pulse(ms: int, strength: float) -> void:
	if hushed or silent_board or not touch_on:
		return
	pulses.append(ms)
	if pulses.size() > 100:
		pulses = pulses.slice(50)
	Input.vibrate_handheld(ms, strength)


## Whether the music may play. It sinks away within the given time.
static func music(on: bool, seconds := 0.25) -> void:
	if _me == null or _me._wanted == on:
		return
	_me._wanted = on
	if _me._fade != null:
		_me._fade.kill()
	if not _me._tune.playing:
		_me._rest = minf(_me._rest, 0.4) if on else _me._rest
		return
	_me._fade = _me.create_tween()
	_me._fade.tween_property(_me._tune, "volume_db", LEVELS.music if on else -60.0, seconds if not on else 0.8)


## Nothing at all while the app is in the background.
static func sleep(on: bool) -> void:
	if _me != null:
		_me._tune.stream_paused = on
		if on:
			stop()


static func _file(what: String) -> AudioStream:
	if not _files.has(what):
		var path := FOLDER % what
		_files[what] = load(path) if ResourceLoader.exists(path) else null
	return _files[what]
