extends Node

const SAMPLE_RATE := 44100.0

var _player: AudioStreamPlayer
var _generator: AudioStreamGenerator
var _playback: AudioStreamGeneratorPlayback
var _queue: Array = []
var _phases: Array[float] = []

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_generator = AudioStreamGenerator.new()
	_generator.mix_rate = SAMPLE_RATE
	_generator.buffer_length = 0.25
	_player.stream = _generator
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback()

static func midi_to_freq(midi_note: int) -> float:
	return 440.0 * pow(2.0, float(midi_note - 69) / 12.0)

func stop_all() -> void:
	_queue.clear()
	_phases.clear()

func play_note(midi_note: int, dur: float = 0.65) -> void:
	stop_all()
	_queue.append({"freqs": [midi_to_freq(midi_note)], "duration": dur, "elapsed": 0.0})
	_reset_phases()

func play_interval(root_midi: int, semitones: int, harmonic: bool = false) -> void:
	stop_all()
	var f1 := midi_to_freq(root_midi)
	var f2 := midi_to_freq(root_midi + semitones)
	if harmonic:
		_queue.append({"freqs": [f1, f2], "duration": 1.15, "elapsed": 0.0})
	else:
		_queue.append({"freqs": [f1], "duration": 0.56, "elapsed": 0.0})
		_queue.append({"freqs": [], "duration": 0.08, "elapsed": 0.0})
		_queue.append({"freqs": [f2], "duration": 0.72, "elapsed": 0.0})
	_reset_phases()

func play_chord(root_midi: int, offsets: Array, arpeggio: bool = true) -> void:
	stop_all()
	var freqs: Array[float] = []
	for off in offsets:
		freqs.append(midi_to_freq(root_midi + int(off)))
	if arpeggio:
		for f in freqs:
			_queue.append({"freqs": [f], "duration": 0.20, "elapsed": 0.0})
	_queue.append({"freqs": freqs, "duration": 1.25, "elapsed": 0.0})
	_reset_phases()

func play_scale(root_midi: int, offsets: Array) -> void:
	stop_all()
	for off in offsets:
		_queue.append({"freqs": [midi_to_freq(root_midi + int(off))], "duration": 0.28, "elapsed": 0.0})
	_reset_phases()

func _reset_phases() -> void:
	_phases.clear()
	if _queue.size() > 0:
		for _i in range(_queue[0]["freqs"].size()):
			_phases.append(0.0)

func _process(_delta: float) -> void:
	if _playback == null:
		return
	var frames_available := _playback.get_frames_available()
	if frames_available <= 0:
		return

	for _i in range(frames_available):
		var sample := 0.0
		if _queue.size() > 0:
			var ev: Dictionary = _queue[0]
			var freqs: Array = ev["freqs"]
			var t: float = ev["elapsed"]
			var dur: float = ev["duration"]

			if freqs.size() > 0:
				var attack := minf(1.0, t / 0.014)
				var decay := exp(-3.1 * (t / maxf(0.1, dur)))
				var release := 1.0
				if dur - t < 0.05:
					release = max(0.0, (dur - t) / 0.05)
				var env := attack * decay * release

				var mix := 0.0
				for idx in range(freqs.size()):
					if idx >= _phases.size():
						_phases.append(0.0)
					var f: float = freqs[idx]
					var p: float = _phases[idx]
					mix += sin(p * TAU) * 0.65 + sin(p * TAU * 2.0) * 0.24 + sin(p * TAU * 3.0) * 0.11
					_phases[idx] = fmod(p + f / SAMPLE_RATE, 1.0)
				sample = (mix / max(1.0, float(freqs.size()))) * env * 0.42

			ev["elapsed"] = t + (1.0 / SAMPLE_RATE)
			if ev["elapsed"] >= dur:
				_queue.pop_front()
				_reset_phases()

		_playback.push_frame(Vector2(sample, sample))
