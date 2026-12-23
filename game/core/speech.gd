extends Node
## Everything the game says. Lines come from content/voice/lines.csv by key (with {word},
## {Word}, {a_word}, {uk_word} and {uk_acc} filled from the word database). Each spoken text plays its
## generated voice file (audio/voice/<lang>/<hash>.ogg, made by audio_gen/generate_voices.py);
## a text with no file falls back to the operating system's text-to-speech.
## English immersion: a line with Ukrainian is said in Ukrainian + English the first time
## (remembered in the save once he has heard it to the end), English only after that.

signal queue_finished

const LANG_UK: StringName = &"uk"
const LANG_EN: StringName = &"en"
const LINES_PATH: String = "res://content/voice/lines.csv"
const VOICE_DIR: String = "res://audio/voice"
const TTS_VOLUME: int = 85
const TTS_RATE: float = 0.9
## Silence between two queued lines: a calm pace without slowing the voice itself.
const LINE_GAP: float = 0.5
## The voices have a bus of their own, so its loudness can move the speaker's mouth.
const BUS: StringName = &"Voice"
## Decibels that bring both languages to the same loudness (about -18.5 LUFS): the English voice files are
## much softer than the Ukrainian ones.
const EVEN: Dictionary[StringName, float] = {LANG_UK: -5.0, LANG_EN: 3.5}

var _voices: Dictionary[StringName, String] = {}
var _tts: bool = false
var _volume: int = TTS_VOLUME
var _lines: Dictionary[String, PackedStringArray] = {}
## What is still to be said: [text, language, speaker, what he meets for the first time in it ("" = nothing)].
var _queue: Array[PackedStringArray] = []
var _player: AudioStreamPlayer
var _tts_busy: bool = false
var _tts_wait: float = 0.0
var _speaker: String = ""
var _gap: float = 0.0
## The first meeting in the text that is heard now ("" = none).
var _meeting: String = ""
var _held: bool = false
## A voice file was cut in the middle by hold().
var _waits: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bus: int = AudioServer.bus_count
	AudioServer.add_bus(bus)
	AudioServer.set_bus_name(bus, BUS)
	_player = AudioStreamPlayer.new()
	_player.bus = BUS
	add_child(_player)
	_load_lines()
	apply_volume()
	_tts = DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)
	if _tts:
		for lang: StringName in [LANG_UK, LANG_EN]:
			var ids: PackedStringArray = DisplayServer.tts_get_voices_for_language(String(lang))
			if not ids.is_empty():
				_voices[lang] = ids[0]


## Says a catalogue line. word fills the placeholders. first_key names what "the first time"
## means (defaults to the line key; e.g. "word:duck" so the first meeting of a word counts).
func line(key: String, word: WordEntry = null, interrupt: bool = false, first_key: String = "") -> void:
	var uk: String = text(key, LANG_UK, word)
	var en: String = text(key, LANG_EN, word)
	var speaker: String = speaker_of(key)
	if uk.is_empty():
		say(en, LANG_EN, interrupt, speaker)
		return
	say_first(first_key if not first_key.is_empty() else key, uk, en, interrupt, speaker)


## Who says a catalogue line ("" = Tygrytsa; e.g. "postman").
func speaker_of(key: String) -> String:
	return _lines[key][2] if _lines.has(key) and _lines[key].size() > 2 else ""


## The filled-in text of a catalogue line in one language ("" when the line has none).
func text(key: String, lang: StringName, word: WordEntry = null) -> String:
	if not _lines.has(key):
		push_warning("Speech: unknown line '%s'" % key)
		return ""
	var raw: String = _lines[key][0 if lang == LANG_UK else 1]
	if word == null or raw.is_empty():
		return raw
	return (
		raw
		. replace("{Word}", word.en.capitalize())
		. replace("{word}", word.en)
		. replace("{a_word}", with_article(word.en))
		. replace("{uk_word}", word.uk)
		. replace("{uk_acc}", word.uk_acc)
	)


## Ukrainian + English the first time this key is met, English only after. It counts as met (kept in the
## save) when the Ukrainian has been heard to its end: a line that was cut short is explained again.
func say_first(key: String, uk: String, en: String, interrupt: bool = false, speaker: String = "") -> bool:
	if interrupt:
		stop()
	if SaveSystem.has_encountered(key) or _is_coming(key):
		say(en, LANG_EN, false, speaker)
		return false
	# The Ukrainian first-time line is always Tygrytsa's (she explains); then the speaker's English.
	say(uk, LANG_UK, false, "", key)
	if not en.is_empty():
		say(en, LANG_EN, false, speaker)
	return true


func _is_coming(key: String) -> bool:
	return _meeting == key or _queue.any(func(item: PackedStringArray) -> bool: return item[3] == key)


## True while he hears something explained for the first time, in Ukrainian.
func is_explaining() -> bool:
	return not _meeting.is_empty()


## Queues one text. interrupt clears whatever is playing or waiting. `meeting`: what counts as met once this
## has been heard to its end.
func say(
	spoken: String,
	lang: StringName = LANG_EN,
	interrupt: bool = false,
	speaker: String = "",
	meeting: String = ""
) -> void:
	if spoken.is_empty():
		return
	EventLog.log_event(&"voice", {"text": spoken, "lang": String(lang), "speaker": speaker})
	if interrupt:
		stop()
	_queue.append(PackedStringArray([spoken, String(lang), speaker, meeting]))


func stop() -> void:
	_queue.clear()
	_gap = 0.0
	_meeting = ""
	_waits = false
	_player.stop()
	if _tts and _tts_busy:
		DisplayServer.tts_stop()
	_tts_busy = false


## Waits in the middle of a word (the pause screen, the parent's screen) and goes on from there.
func hold(on: bool) -> void:
	if on == _held:
		return
	_held = on
	_waits = on and _player.playing
	_player.stream_paused = on
	if _tts and _tts_busy:
		if on:
			DisplayServer.tts_pause()
		else:
			DisplayServer.tts_resume()


## Also while it is held: there is more to come.
func is_speaking() -> bool:
	return not _queue.is_empty() or _player.playing or _waits or _tts_busy


## How far the speaker's mouth is open right now, 0..1, from how loud the voice is ("" = Tygrytsa).
func mouth_open(speaker: String = "") -> float:
	if speaker != _speaker or _held:
		return 0.0
	if _tts_busy:
		return 0.5 + 0.5 * sin(Time.get_ticks_msec() / 55.0)
	if not _player.playing:
		return 0.0
	var loud: float = AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(BUS), 0)
	return smoothstep(-34.0, -8.0, loud)


## True when this language can be heard at all (a file or a system voice).
func can_speak(lang: StringName) -> bool:
	return _tts and _voices.has(lang) or DirAccess.dir_exists_absolute("%s/%s" % [VOICE_DIR, lang])


## Applies the parent's volume to the voice and the master bus.
func apply_volume() -> void:
	var v: float = clampf(float(SaveSystem.settings.get("volume", 0.85)), 0.0, 1.0)
	_volume = roundi(v * 100.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.001)))


## The generated voice file for a text; the generator uses the same naming.
## A speaker other than Tygrytsa has its own voice, so its name is part of the hash.
static func voice_path(spoken: String, lang: StringName, speaker: String = "") -> String:
	var key: String = "%s|%s" % [lang, spoken] if speaker.is_empty() else "%s|%s|%s" % [lang, speaker, spoken]
	return "%s/%s/%s.ogg" % [VOICE_DIR, lang, key.sha1_text().substr(0, 16)]


static func with_article(word: String) -> String:
	return ("an " if "aeiou".contains(word.substr(0, 1).to_lower()) else "a ") + word


func _process(delta: float) -> void:
	if _held:
		return
	if _tts_busy:
		_tts_wait += delta
		# The system voice reports speaking a moment after the request.
		if _tts_wait > 0.3 and not DisplayServer.tts_is_speaking():
			_tts_busy = false
			_gap = LINE_GAP
		return
	if _player.playing:
		_gap = LINE_GAP
		return
	_meet()
	if _queue.is_empty():
		return
	if _gap > 0.0:
		_gap -= delta
		return
	var item: PackedStringArray = _queue.pop_front()
	var lang: StringName = StringName(item[1])
	_speaker = item[2]
	_meeting = item[3]
	var path: String = voice_path(item[0], lang, _speaker)
	if ResourceLoader.exists(path):
		_player.stream = load(path)
		_player.volume_db = EVEN[lang]
		_player.play()
	elif _tts and _voices.has(lang):
		DisplayServer.tts_speak(item[0], _voices[lang], _volume, 1.0, TTS_RATE, 0, false)
		_tts_busy = true
		_tts_wait = 0.0
	if _queue.is_empty() and not _player.playing and not _tts_busy:
		queue_finished.emit()


## The text that was heard has come to its end.
func _meet() -> void:
	if _meeting.is_empty():
		return
	var key: String = _meeting
	_meeting = ""
	SaveSystem.mark_encountered(key)


func _load_lines() -> void:
	var file: FileAccess = FileAccess.open(LINES_PATH, FileAccess.READ)
	if file == null:
		push_warning("Speech: cannot open %s" % LINES_PATH)
		return
	file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3 and not row[0].is_empty():
			var speaker: String = row[3] if row.size() > 3 else ""
			_lines[row[0]] = PackedStringArray([row[1], row[2], speaker])
