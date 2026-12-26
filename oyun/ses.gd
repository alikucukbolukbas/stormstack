extends Node
## Bütün sesler. Dosyalar bu oyun için kodla üretildi, lisans gerekmez.

const SESLER: Dictionary = {
	"koy": preload("res://oyun/ses/koy.wav"), "tik": preload("res://oyun/ses/tik.wav"),
	"al": preload("res://oyun/ses/al.wav"), "hata": preload("res://oyun/ses/hata.wav"),
	"catla": preload("res://oyun/ses/catla.wav"), "yikil": preload("res://oyun/ses/yikil.wav"),
	"para": preload("res://oyun/ses/para.wav"), "gok": preload("res://oyun/ses/gok.wav"),
	"sabah": preload("res://oyun/ses/sabah.wav"), "sec": preload("res://oyun/ses/sec.wav"),
	"gicirti": preload("res://oyun/ses/gicirti.wav"), "sat": preload("res://oyun/ses/sat.wav"),
	"kazan": preload("res://oyun/ses/kazan.wav"), "kaybet": preload("res://oyun/ses/kaybet.wav"),
}
const DONGULER: Dictionary = {
	"muzik": preload("res://oyun/ses/muzik.wav"), "firtina": preload("res://oyun/ses/ruzgar.wav"),
	"deprem": preload("res://oyun/ses/gumbur.wav"), "sel": preload("res://oyun/ses/su.wav"),
	"yagmur": preload("res://oyun/ses/yagmur.wav"),
}

## Stüdyo açılışı sürerken müzik susar.
var bekle: bool = false
var _calarlar: Array[AudioStreamPlayer] = []
var _sira: int = 0
var _dongu: Dictionary = {}
var _hedef: Dictionary = {"muzik": 0.5}


func _ready() -> void:
	for i in 10:
		var c := AudioStreamPlayer.new()
		c.bus = "SFX"
		add_child(c)
		_calarlar.append(c)
	for ad: String in DONGULER:
		var akis: AudioStreamWAV = DONGULER[ad].duplicate()
		akis.loop_mode = AudioStreamWAV.LOOP_FORWARD
		akis.loop_end = int(akis.get_length() * akis.mix_rate)
		var c := AudioStreamPlayer.new()
		c.stream = akis
		c.bus = "Music" if ad == "muzik" else "SFX"
		c.volume_db = -80.0
		add_child(c)
		c.play()
		_dongu[ad] = c


func cal(ad: String, perde: float = 1.0, db: float = 0.0) -> void:
	_sira = (_sira + 1) % _calarlar.size()
	var c: AudioStreamPlayer = _calarlar[_sira]
	c.stream = SESLER[ad]
	c.pitch_scale = perde
	c.volume_db = db
	c.play()


## Oyun durunca fırtına ve yıkım sesleri de durur, müzik sürer.
func duraklat(d: bool) -> void:
	for ad: String in _dongu:
		if ad != "muzik":
			_dongu[ad].stream_paused = d


## tur boşsa afet sesi susar, müzik geri gelir.
func gece(tur: String) -> void:
	if tur == "kar":
		_hedef = {"muzik": 0.12, "firtina": 0.5}
		return
	_hedef = {"muzik": 0.5} if tur == "" else {"muzik": 0.08, tur: 0.9}
	if tur == "firtina":
		_hedef["yagmur"] = 0.55
	elif tur == "sel":
		_hedef["yagmur"] = 0.35


func _process(delta: float) -> void:
	for ad: String in _dongu:
		var h: float = _hedef.get(ad, 0.0) if not bekle else 0.0
		var simdi: float = db_to_linear(_dongu[ad].volume_db)
		_dongu[ad].volume_db = linear_to_db(maxf(0.0001, move_toward(simdi, h, delta * 0.35)))
