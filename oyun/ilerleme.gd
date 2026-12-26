extends RefCounted
## Haritadaki ilerleme: her bölüm için kazanılan yıldızlar (1, 2, 4 bitleri).

const Bolumler = preload("res://oyun/bolumler.gd")
const DOSYA: String = "user://stormstack_ilerleme.cfg"

static var yildiz: Array[int] = []


static func yukle() -> void:
	yildiz.clear()
	yildiz.resize(Bolumler.sayi())
	yildiz.fill(0)
	var k := ConfigFile.new()
	if k.load(DOSYA) == OK:
		var a: Array = k.get_value("harita", "yildiz", [])
		for i in mini(a.size(), yildiz.size()):
			yildiz[i] = a[i]


static func kaydet() -> void:
	var k := ConfigFile.new()
	k.set_value("harita", "yildiz", yildiz)
	k.save(DOSYA)


static func sifirla() -> void:
	yildiz.fill(0)
	kaydet()


## Sıradaki bölüm: tamamlanmamış ilk bölüm. Hepsi bittiyse sonuncusu.
static func siradaki() -> int:
	for i in yildiz.size():
		if yildiz[i] == 0:
			return i
	return yildiz.size() - 1


static func acik_mi(i: int) -> bool:
	return i <= siradaki()


static func toplam() -> int:
	var t: int = 0
	for y in yildiz:
		t += say(y)
	return t


static func say(y: int) -> int:
	return (y & 1) + ((y >> 1) & 1) + ((y >> 2) & 1)


## Yeni kazanılan yıldızları ekler, eklenenleri döndürür.
static func ekle(i: int, sonuc: Array[bool]) -> int:
	var b: int = 0
	for n in 3:
		if sonuc[n]:
			b |= 1 << n
	var yeni: int = b & ~yildiz[i]
	yildiz[i] |= b
	kaydet()
	return yeni
