extends RefCounted
## Kalıcı ayarlar ve ses kanalları. Kanal adları (Music, SFX) Maaack şablonuyla aynıdır.

const Dil = preload("res://oyun/dil.gd")
const DOSYA: String = "user://stormstack_ayar.cfg"
const HIZLAR: Array[float] = [0.75, 1.0, 1.5]
const HIZ_AD: Array[String] = ["Sakin", "Normal", "Hızlı"]

static var muzik: float = 0.8
static var efekt: float = 1.0
static var titresim: bool = true
static var sarsinti: bool = true
static var hiz: int = 1
static var rekor: int = 0
static var dil: String = ""   # boş: cihazın dili


static func yukle() -> void:
	var k := ConfigFile.new()
	if k.load(DOSYA) == OK:
		muzik = clampf(k.get_value("ayar", "muzik", 0.8), 0.0, 1.0)
		efekt = clampf(k.get_value("ayar", "efekt", 1.0), 0.0, 1.0)
		titresim = k.get_value("ayar", "titresim", true)
		sarsinti = k.get_value("ayar", "sarsinti", true)
		hiz = clampi(k.get_value("ayar", "hiz", 1), 0, 2)
		rekor = k.get_value("ayar", "rekor", 0)
		dil = k.get_value("ayar", "dil", "")
	elif k.load("user://ayakta_kal.cfg") == OK:
		rekor = k.get_value("oyun", "rekor", 0) # eski sürümden
	uygula()


static func kaydet() -> void:
	var k := ConfigFile.new()
	for a: Array in [["muzik", muzik], ["efekt", efekt], ["titresim", titresim], ["sarsinti", sarsinti], ["hiz", hiz], ["rekor", rekor], ["dil", dil]]:
		k.set_value("ayar", a[0], a[1])
	k.save(DOSYA)


static func uygula() -> void:
	Dil.ayarla(dil)
	for a: Array in [["Music", muzik], ["SFX", efekt]]:
		var i: int = AudioServer.get_bus_index(a[0])
		if i < 0:
			AudioServer.add_bus()
			i = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, a[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, a[1])))
		AudioServer.set_bus_mute(i, a[1] < 0.01)
