extends Node
## Ses: kağıt temalı efektler ve döngülü ana müzik. Hepsi tools/ses_uret.py ile koddan üretildi.
## Ayarlar (efekt / müzik açık-kapalı) user://ayarlar.json'da saklanır.
##   Sfx.play("kat")            efekt çal (hafif perde oynamasıyla, her seferinde biraz farklı)
##   Sfx.set_music_on(false)    müziği kapat

const SETTINGS_PATH := "user://ayarlar.json"
const SOUND_NAMES := ["kagit", "kat", "sayfa", "tik", "muhur", "vuss", "para", "basari", "olmadi", "zar", "konfeti", "hafta", "son"]
var SOUNDS := {} # ad -> AudioStream (açılışta yüklenir)
const MUSIC_PATH := "res://assets/audio/muzik_ana.ogg"
# Efektlerin birbirine göre ses düzeyi (dB)
const LEVELS := { "tik": -10.0, "kagit": -6.0, "hafta": -8.0, "sayfa": -5.0, "kat": -4.0, "zar": -6.0, "konfeti": -6.0 }
const POOL := 8
const MUSIC_DB := -14.0

var sfx_on := true
var music_on := true
var _pool: Array = []
var _next := 0
var _music: AudioStreamPlayer
var _last_play := {} # aynı efektin üst üste binip gürültü yapmaması için


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	# Ekransız çalışmada (testler, sunucu) ses yok: hiçbir şey yükleme
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	# preload yerine açılışta yükle: içe aktarma sırası yüzünden derleme hatası olmasın
	for n in SOUND_NAMES:
		var path := "res://assets/audio/%s.ogg" % n
		if ResourceLoader.exists(path):
			SOUNDS[n] = load(path)
	for i in range(POOL):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	if ResourceLoader.exists(MUSIC_PATH):
		var stream: AudioStream = (load(MUSIC_PATH) as AudioStream).duplicate()
		if stream is AudioStreamOggVorbis:
			stream.loop = true
		_music.stream = stream
	_music.volume_db = MUSIC_DB
	add_child(_music)
	if music_on and _music.stream:
		_music.play()


func play(sound: String, volume_db := 0.0, pitch_var := 0.06) -> void:
	if not sfx_on or not SOUNDS.has(sound) or _pool.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_play.get(sound, -1000)) < 45:
		return
	_last_play[sound] = now
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = SOUNDS[sound]
	p.volume_db = float(LEVELS.get(sound, 0.0)) + volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


func set_sfx_on(on: bool) -> void:
	sfx_on = on
	_save_settings()


func set_music_on(on: bool) -> void:
	music_on = on
	if _music:
		if on and not _music.playing and _music.stream:
			_music.play()
		elif not on:
			_music.stop()
	_save_settings()


## Hayatın sonunda müzik kısılır, kapanış ezgisi çalar; yeni hayatta geri gelir.
func ending() -> void:
	if _music and _music.playing:
		var tw := create_tween()
		tw.tween_property(_music, "volume_db", -40.0, 1.5)
		tw.tween_callback(_music.stop)
	play("son")


func new_life() -> void:
	if _music and music_on and _music.stream:
		_music.volume_db = MUSIC_DB
		if not _music.playing:
			_music.play()


func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if data is Dictionary:
		sfx_on = bool(data.get("sfx", true))
		music_on = bool(data.get("muzik", true))


func _save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({ "sfx": sfx_on, "muzik": music_on }))
		f.close()


func _exit_tree() -> void:
	# Çıkışta ses kaynaklarını bırak (aksi halde motor 'kaynak hâlâ kullanımda' uyarısı yazar)
	for p in _pool:
		p.stop()
		p.stream = null
	if _music:
		_music.stop()
		_music.stream = null
	SOUNDS.clear()
