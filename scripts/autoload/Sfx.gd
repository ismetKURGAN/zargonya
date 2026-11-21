extends Node
## Ses: gerçek kağıt/kart kayıtlarından efektler (Kenney, CC0; assets/audio/sfx) ve
## tools/ses_uret.py ile üretilen kalimba ezgileri ile döngülü ana müzik.
## Bir efektin birden çok kaydı varsa (kagit_1, kagit_2…) her seferinde rastgele biri çalar.
## Ayarlar (efekt / müzik açık-kapalı) user://ayarlar.json'da saklanır.
##   Sfx.play("kat")            efekt çal (hafif perde oynamasıyla, her seferinde biraz farklı)
##   Sfx.set_music_on(false)    müziği kapat

const SETTINGS_PATH := "user://ayarlar.json"
const SFX_NAMES := ["kagit", "kat", "sayfa", "tik", "muhur", "vuss", "para", "zar", "konfeti", "hafta"]
const TUNE_NAMES := ["basari", "olmadi", "son"] # kalimba ezgileri
var SOUNDS := {} # ad -> [AudioStream, …] (açılışta yüklenir)
const MUSIC_PATH := "res://assets/audio/muzik_ana.ogg"
# Efektlerin birbirine göre ses düzeyi (dB)
const LEVELS := { "tik": -9.0, "kagit": -4.0, "hafta": -5.0, "sayfa": -3.0, "kat": -2.0, "muhur": 0.0, "vuss": -3.0,
	"para": -3.0, "zar": -3.0, "konfeti": -5.0, "basari": -7.0, "olmadi": -8.0, "son": -4.0 }
const POOL := 8
const MUSIC_DB := -17.0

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
	for n in SFX_NAMES:
		var list: Array = []
		for i in range(1, 9):
			var path := "res://assets/audio/sfx/%s_%d.ogg" % [n, i]
			if ResourceLoader.exists(path):
				list.append(load(path))
		if not list.is_empty():
			SOUNDS[n] = list
	for n in TUNE_NAMES:
		var path := "res://assets/audio/%s.ogg" % n
		if ResourceLoader.exists(path):
			SOUNDS[n] = [load(path)]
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
	var list: Array = SOUNDS[sound]
	p.stream = list[randi() % list.size()]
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
