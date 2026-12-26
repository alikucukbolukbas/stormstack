extends RefCounted
## Oyunun durumu ve gün döngüsü. Ekranla ilgili hiçbir şey bilmez.

const Hesap = preload("res://oyun/hesap.gd")
const Bolumler = preload("res://oyun/bolumler.gd")
const PARCALAR: Dictionary = {
	"kolon": preload("res://oyun/parcalar/kolon.tres"),
	"oda": preload("res://oyun/parcalar/oda.tres"),
	"perde": preload("res://oyun/parcalar/perde.tres"),
	"dukkan": preload("res://oyun/parcalar/dukkan.tres"),
	"bahce": preload("res://oyun/parcalar/bahce.tres"),
	"celik": preload("res://oyun/parcalar/celik.tres"),
	"teras": preload("res://oyun/parcalar/teras.tres"),
	"cati": preload("res://oyun/parcalar/cati.tres"),
	"kaya": preload("res://oyun/parcalar/kaya.tres"),
}
const GUCLENDIRMELER: Dictionary = {
	"beton": ["Güçlü Beton", "Kolonlar 3 fazla taşır"],
	"duvar": ["Kalın Duvar", "Daire, dükkân ve teras 2 fazla taşır"],
	"alasim": ["Özel Alaşım", "Çelik ve perde 4 fazla taşır"],
	"kalkan": ["Rüzgâr Kalkanı", "Fırtınanın gücü 2 azalır"],
	"temel": ["Derin Temel", "Deprem ve selin gücü 2 azalır"],
	"isitma": ["Isıtmalı Çatı", "Karın gücü 2 azalır"],
	"luks": ["Lüks Daireler", "Her daire 3 fazla kira getirir"],
	"carsi": ["Çarşı", "Her dükkân 6 fazla kira getirir"],
	"yesil": ["Yeşil Bina", "Bahçeler komşu başına 2 fazla kazanır"],
	"toptan": ["Toplu Alım", "Bütün parçalar 3 daha ucuz"],
	"sigorta": ["Sigorta", "Yıkılan her parça için 10 para al"],
	"hibe": ["Hibe", "Hemen 60 para al"],
}
const SUTUN: int = 6
const KAT: int = 10

# --- Denge ayarları ---
var gece_sayisi: int = 10
var para: int = 100
var taksitler: Array[int] = [5, 12, 20, 28, 36, 45, 55, 65, 75, 90]
var yenileme_fiyati: int = 5
## Önceki günlerden kalan parçayı taşıma ücreti. Bugün konan bedava taşınır.
var tasima_fiyati: int = 5

## -1: klasik mod. Diğerleri haritadaki bölüm.
var bolum: int = -1
var kat_siniri: int = KAT
## Sütun açık mı?
var acik: Array[bool] = [true, true, true, true, true, true]
## Dükkânda çıkabilecek parçalar. Boşsa klasik kural (ilk_gun) geçerlidir.
var havuz: PackedStringArray = []
var toplam_kayip: int = 0

var gun: int = 1
var bina: Array = []
var teklif: Array = []
var guc_l: Dictionary = {}
## olaylar[gun - 1]: o günün gecesi. Baştan belli ki yarın da gösterilebilsin.
var olaylar: Array[Dictionary] = []
var puan: int = 0
var gunluk_yenileme: int = 0
var _gecmis: Array = []
## Oyuncunun binadan alıp henüz bırakmadığı parça.
var elde: Resource = null
var _elde_oncesi: Array = []
var _elde_yer := Vector2i(-1, -1)
## Her değişiklikte artar, ekran tahminleri buna bakıp yeniler.
var surum: int = 0
var _sayac: int = 0
var rng := RandomNumberGenerator.new()


func basla() -> void:
	bina.clear()
	for i in SUTUN:
		bina.append([])
	olaylar.clear()
	for g in range(1, gece_sayisi + 1):
		olaylar.append(_olay_uret(g))
	gun = 1
	_gunu_hazirla()


func bolum_basla(i: int) -> void:
	bolum = i
	var b: Dictionary = Bolumler.BOLUMLER[i]
	olaylar = Bolumler.olaylar(i)
	gece_sayisi = olaylar.size()
	taksitler = Bolumler.taksitler(i)
	para = Bolumler.PARA[Bolumler.bolge(i)]
	kat_siniri = b.get("kat", KAT)
	havuz = b.parca.split(" ")
	for o in olaylar:
		o.yon = 1 if rng.randf() < 0.5 else -1
	bina.clear()
	var arsa: String = Bolumler.arsa(i)
	var hazir: Array = b.get("bina", ["", "", "", "", "", ""])
	for s in SUTUN:
		acik[s] = arsa[s] != "0"
		var sutun: Array = []
		if arsa[s] == "k":
			sutun.append(kopya(PARCALAR["kaya"]))
		for id: String in hazir[s].split(" ", false):
			sutun.append(kopya(PARCALAR[id]))
		bina.append(sutun)
	gun = 1
	_gunu_hazirla()


func bolge() -> int:
	return 4 if bolum < 0 else Bolumler.bolge(bolum)


## [bitirdi, daire hedefi, kayıp hedefi]
func yildizlar() -> Array[bool]:
	if bolum < 0:
		return []
	var h: Array[int] = Bolumler.hedefler(bolum)
	return [true, Hesap.daire_sayisi(bina) >= h[0], toplam_kayip <= h[1]]


func _olay_uret(g: int) -> Dictionary:
	# İlk günler afetleri tek tek tanıtır, 5. ve son gece büyük fırtınadır.
	var tur: String = "firtina"
	if g == 3:
		tur = "sel"
	elif g == 4:
		tur = "deprem"
	elif g > 5 and g < gece_sayisi:
		tur = ["firtina", "sel", "deprem"][rng.randi() % 3]
	var buyuk: bool = g == 5 or g == gece_sayisi
	var guc: int = 3 + g * 4 / 10
	if tur == "sel":
		guc = 2 + g / 3
	elif tur == "deprem":
		guc = 1 + g / 2
	return {"tur": tur, "yon": 1 if rng.randf() < 0.5 else -1, "guc": guc + (2 if buyuk else 0), "buyuk": buyuk}


func olay() -> Dictionary:
	return olaylar[gun - 1]


func _gunu_hazirla() -> void:
	gunluk_yenileme = 0
	for sutun: Array in bina:
		for p: Resource in sutun:
			p.yeni = false
	_teklif_uret()


func _teklif_uret() -> void:
	surum += 1
	_gecmis.clear()
	teklif = [_rastgele_parca(), _rastgele_parca(), _rastgele_parca()]
	if Hesap.daire_sayisi(bina) == 0:
		teklif[0] = PARCALAR["oda"]


func _rastgele_parca() -> Resource:
	var secilir: Array = PARCALAR.values().filter(func(p: Resource) -> bool: return p.id in havuz if not havuz.is_empty() else p.ilk_gun <= gun)
	var toplam: float = 0.0
	for p: Resource in secilir:
		toplam += p.sans
	var zar: float = rng.randf() * toplam
	for p: Resource in secilir:
		zar -= p.sans
		if zar <= 0.0:
			return p
	return secilir[0]


func fiyat(p: Resource) -> int:
	return maxi(5, p.fiyat - 3 * guc_l.get("toptan", 0))


func konabilir(i: int, s: int) -> bool:
	return s >= 0 and s < SUTUN and teklif[i] != null and para >= fiyat(teklif[i]) and bina[s].size() < kat_siniri and acik[s]


## Dükkân kartından binaya konacak ayrı kopya.
func kopya(p: Resource) -> Resource:
	var y: Resource = p.duplicate()
	_sayac += 1
	y.tohum = (_sayac * 3) % 10
	return y


func yerlestir(i: int, s: int) -> bool:
	if not konabilir(i, s):
		return false
	_gecmis.append(_anlik())
	var y: Resource = kopya(teklif[i])
	y.yeni = true
	y.odenen = fiyat(teklif[i])
	para -= y.odenen
	bina[s].append(y)
	teklif[i] = null
	surum += 1
	return true


func _anlik() -> Array:
	return [bina.map(func(s: Array) -> Array: return s.duplicate()), para, teklif.duplicate()]


func _don(a: Array) -> void:
	bina = a[0]
	para = a[1]
	teklif = a[2]
	surum += 1


func geri_alinabilir() -> bool:
	return not _gecmis.is_empty()


func geri_al() -> void:
	_don(_gecmis.pop_back())


# --- Taşıma ve satma ---

func tasima_ucreti(p: Resource) -> int:
	return 0 if p.yeni else tasima_fiyati


func satis_fiyati(p: Resource) -> int:
	return p.odenen if p.yeni else p.fiyat / 2


## Parçayı binadan eline alır. Üstündekiler bir kat aşağı iner.
func eline_al(s: int, kat: int) -> void:
	_elde_oncesi = _anlik()
	_elde_yer = Vector2i(s, kat)
	elde = bina[s].pop_at(kat)
	surum += 1


func elden_konabilir(s: int) -> bool:
	return s >= 0 and s < SUTUN and bina[s].size() < kat_siniri and acik[s] and para >= elden_ucret(s)


## Aynı yere geri koymak bedavadır.
func elden_ucret(s: int) -> int:
	return 0 if s == _elde_yer.x and bina[s].size() == _elde_yer.y else tasima_ucreti(elde)


func elden_koy(s: int) -> bool:
	if not elden_konabilir(s):
		return false
	if s == _elde_yer.x and bina[s].size() == _elde_yer.y:
		vazgec()
		return true
	_gecmis.append(_elde_oncesi)
	para -= elden_ucret(s)
	bina[s].append(elde)
	elde = null
	surum += 1
	return true


func elden_sat() -> int:
	var f: int = satis_fiyati(elde)
	_gecmis.append(_elde_oncesi)
	para += f
	elde = null
	surum += 1
	return f


func vazgec() -> void:
	elde = null
	_don(_elde_oncesi)


func yenileme_ucreti() -> int:
	return yenileme_fiyati * (gunluk_yenileme + 1)


func yenile() -> bool:
	if para < yenileme_ucreti():
		return false
	para -= yenileme_ucreti()
	gunluk_yenileme += 1
	_teklif_uret()
	return true


func gece_baslar() -> void:
	_gecmis.clear()


func taksit() -> int:
	return taksitler[mini(gun, taksitler.size()) - 1]


## Bu gecenin yıkımı hesaba katılarak sabah gelecek kira.
func beklenen_kira() -> int:
	var b: Array = bina.duplicate(true)
	while true:
		var y: Vector2i = Hesap.siradaki_kirik(b, olay(), guc_l)
		if y.x < 0:
			break
		Hesap.kir(b, y)
	return Hesap.toplam_kira(b, guc_l)


func sigorta(kayip: int) -> int:
	return kayip * 10 * guc_l.get("sigorta", 0)


## "kazandin", "odasiz", "borc" ya da "devam" döndürür. Devam ise ertesi gün hazırdır.
func sabah(kayip: int) -> String:
	toplam_kayip += kayip
	var k: int = Hesap.toplam_kira(bina, guc_l)
	para += k + sigorta(kayip)
	puan += k * 10
	if Hesap.daire_sayisi(bina) == 0:
		return "odasiz"
	if para < taksit():
		return "borc"
	para -= taksit()
	puan += 100 * gun
	if gun >= gece_sayisi:
		puan += para * 5
		return "kazandin"
	gun += 1
	_gunu_hazirla()
	return "devam"


func guclendirme_sec() -> Array:
	var h: Array = GUCLENDIRMELER.keys()
	# İşe yaramayacak olanları gösterme.
	var turler: Array = olaylar.slice(gun - 1).map(func(o: Dictionary) -> String: return o.tur)
	for a: Array in [["kalkan", "firtina"], ["isitma", "kar"]]:
		if a[1] not in turler:
			h.erase(a[0])
	if "sel" not in turler and "deprem" not in turler:
		h.erase("temel")
	if not havuz.is_empty():
		for a: Array in [["carsi", "dukkan"], ["yesil", "bahce"]]:
			if a[1] not in havuz:
				h.erase(a[0])
		if "celik" not in havuz and "perde" not in havuz:
			h.erase("alasim")
	elif gun < 3:
		h = h.filter(func(x: String) -> bool: return x not in ["alasim", "carsi", "yesil"])
	var sonuc: Array = []
	while sonuc.size() < 3:
		sonuc.append(h.pop_at(rng.randi() % h.size()))
	return sonuc


func guclendir(id: String) -> void:
	surum += 1
	if id == "hibe":
		para += 60
	else:
		guc_l[id] = guc_l.get(id, 0) + 1


# --- Kayıt ---

func kayda_cevir() -> Dictionary:
	return {
		"surum": 2, "bolum": bolum, "kayip": toplam_kayip, "gun": gun, "para": para, "puan": puan, "guc_l": guc_l.duplicate(), "olaylar": olaylar.duplicate(true),
		"yenileme": gunluk_yenileme, "sayac": _sayac, "zar": rng.state,
		"teklif": teklif.map(func(p: Resource) -> String: return p.id if p != null else ""),
		"bina": bina.map(func(s: Array) -> Array: return s.map(func(p: Resource) -> Array: return [p.id, p.tohum, p.yeni, p.odenen])),
	}


## Kayıt bozuk ya da eski biçimdeyse false döner.
func kayittan_yukle(k: Dictionary) -> bool:
	if k.get("surum", 0) == 1: # haritadan önceki klasik kayıt
		k = k.merged({"surum": 2, "bolum": -1, "kayip": 0}, true)
	if k.get("surum", 0) != 2 or k.bolum >= Bolumler.sayi():
		return false
	if k.bolum >= 0:
		bolum_basla(k.bolum)
	toplam_kayip = k.kayip
	if k.olaylar.size() != gece_sayisi or k.bina.size() != SUTUN or k.gun < 1 or k.gun > gece_sayisi:
		return false
	gun = k.gun
	para = k.para
	puan = k.puan
	guc_l = k.guc_l.duplicate()
	olaylar.assign(k.olaylar)
	gunluk_yenileme = k.yenileme
	_sayac = k.sayac
	rng.state = k.zar
	teklif = k.teklif.map(func(id: String) -> Resource: return PARCALAR.get(id))
	bina = []
	for s: Array in k.bina:
		var sutun: Array = []
		for a: Array in s:
			if not PARCALAR.has(a[0]):
				return false
			var p: Resource = PARCALAR[a[0]].duplicate()
			p.tohum = a[1]
			p.yeni = a[2]
			p.odenen = a[3]
			sutun.append(p)
		bina.append(sutun)
	surum += 1
	return true
