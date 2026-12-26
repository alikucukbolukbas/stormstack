extends RefCounted
## Oyunun durumu ve gün döngüsü. Ekranla ilgili hiçbir şey bilmez.

const Yuk = preload("res://prototip/yuk_hesabi.gd")
const Parca = preload("res://prototip/parca_verisi.gd")
const PARCALAR: Array = [
	preload("res://prototip/parcalar/kolon.tres"),
	preload("res://prototip/parcalar/oda.tres"),
	preload("res://prototip/parcalar/perde.tres"),
]

const SUTUN: int = 6
const KAT: int = 10

# --- Denge ayarları ---
var gece_sayisi: int = 3
var para: int = 100
var ilk_ruzgar: int = 3
var ruzgar_artisi: int = 2
## Her sabah ödenen kredi taksiti. Dizide gün yoksa son değer kullanılır.
var taksitler: Array[int] = [5, 15, 25]

var gun: int = 1
var sutunlar: Array = []
## Bugünün 3 parçası. Kullanılan yer null olur.
var teklif: Array = []
var ruzgar_yonu: int = 1
var ruzgar_gucu: int = 0
var rng := RandomNumberGenerator.new()


func basla() -> void:
	sutunlar.clear()
	for i in SUTUN:
		sutunlar.append([])
	gun = 1
	_gunu_hazirla()


func _gunu_hazirla() -> void:
	ruzgar_yonu = 1 if rng.randf() < 0.5 else -1
	ruzgar_gucu = ilk_ruzgar + (gun - 1) * ruzgar_artisi
	teklif = [_rastgele_parca(), _rastgele_parca(), _rastgele_parca()]
	if oda_sayisi() == 0:
		teklif[0] = PARCALAR[1] # Elinde oda yoksa mutlaka bir oda gelsin.


func _rastgele_parca() -> Resource:
	var toplam: float = 0.0
	for p: Resource in PARCALAR:
		toplam += p.sans
	var zar: float = rng.randf() * toplam
	for p: Resource in PARCALAR:
		zar -= p.sans
		if zar <= 0.0:
			return p
	return PARCALAR[0]


func konabilir(i: int, s: int) -> bool:
	return s >= 0 and s < SUTUN and teklif[i] != null \
		and para >= teklif[i].fiyat and sutunlar[s].size() < KAT


func yerlestir(i: int, s: int) -> bool:
	if not konabilir(i, s):
		return false
	para -= teklif[i].fiyat
	sutunlar[s].append(teklif[i])
	teklif[i] = null
	return true


func taksit() -> int:
	return taksitler[mini(gun, taksitler.size()) - 1]


func oda_sayisi() -> int:
	var n: int = 0
	for sutun: Array in sutunlar:
		for p: Resource in sutun:
			if p.kira > 0:
				n += 1
	return n


func kira_geliri() -> int:
	var n: int = 0
	for sutun: Array in sutunlar:
		for p: Resource in sutun:
			n += p.kira
	return n


## Gece bitince çağrılır. "kazandin", "odasiz", "borc" ya da "devam" döndürür.
func sabah() -> String:
	para += kira_geliri()
	if oda_sayisi() == 0:
		return "odasiz"
	if para < taksit():
		return "borc"
	para -= taksit()
	if gun >= gece_sayisi:
		return "kazandin"
	gun += 1
	_gunu_hazirla()
	return "devam"
