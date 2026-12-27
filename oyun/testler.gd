extends SceneTree
## Çalıştırma: godot --headless --path . -s res://oyun/testler.gd

const Hesap = preload("res://oyun/hesap.gd")
const Durum = preload("res://oyun/durum.gd")
var hata: int = 0


func _init() -> void:
	var P: Dictionary = Durum.PARCALAR
	var k: Resource = P.kolon
	var o: Resource = P.oda
	var p: Resource = P.perde
	var f := {"tur": "firtina", "yon": 1, "guc": 2}
	var yok := Vector2i(-1, -1)

	var b: Array = [[k, o, o], [], [], [], [], []]
	esit(Hesap.yuk(b, 0, 1, f, {}), 7, "fırtına: perdesiz daire 7")
	esit(Hesap.siradaki_kirik(b, f, {}), Vector2i(0, 1), "perdesiz daire kırılır")
	esit(Hesap.siradaki_kirik(b, f, {"duvar": 1}), yok, "kalın duvar kurtarır")
	esit(Hesap.siradaki_kirik(b, f, {"kalkan": 1}), yok, "rüzgâr kalkanı kurtarır")
	b = [[k, o, o], [k, p], [], [], [], []]
	esit(Hesap.siradaki_kirik(b, f, {}), yok, "perdeli bina ayakta")

	var d1 := {"tur": "deprem", "yon": 1, "guc": 4}
	b = [[k, o, o], [k, p, o], [], [], [], []]
	esit(Hesap.yuk(b, 0, 0, d1, {}), 11, "deprem: 5 + 4 + 2 = 11")
	esit(Hesap.yuk(b, 1, 0, d1, {}), 8, "deprem: perdeli sütun 5 + 3 = 8")
	esit(Hesap.yuk(b, 0, 1, d1, {}), 4, "deprem üst katı etkilemez")

	var sel := {"tur": "sel", "yon": 1, "guc": 4}
	esit(Hesap.kapasite(k, 1, sel, {}), 4, "sel alt katı zayıflatır")
	esit(Hesap.kapasite(k, 2, sel, {}), 8, "sel üst katı etkilemez")
	esit(Hesap.kapasite(k, 0, sel, {"temel": 1}), 6, "derin temel seli azaltır")

	b = [[P.dukkan, P.bahce, P.teras], [o, o], [], [], [], []]
	esit(Hesap.kira(b, 0, 0, {}), 14, "zemin dükkân 14")
	esit(Hesap.kira(b, 0, 1, {}), 12, "bahçe 3 komşu 12")
	esit(Hesap.kira(b, 0, 2, {}), 10, "teras 3. katta 10")
	esit(Hesap.toplam_kira(b, {"luks": 1}), 58, "toplam kira, lüks ile")

	var d := Durum.new()
	d.basla()
	d.teklif = [k, o, p]
	esit(d.yerlestir(0, 0), true, "yerleşir")
	esit(d.yerlestir(0, 0), false, "aynı teklif iki kez olmaz")
	d.geri_al()
	esit([d.para, d.bina[0].size(), d.teklif[0]], [100, 0, k], "geri alma tam döner")
	esit(d.yenile(), true, "yenileme olur")
	esit([d.para, d.yenileme_ucreti(), d.geri_alinabilir()], [95, 10, false], "yenileme ücreti artar")
	d.teklif = [o, k, p]
	d.yerlestir(0, 0)
	d.yerlestir(1, 0)
	esit(d.para, 65, "daire ve kolon alındı")
	d.eline_al(0, 0)
	esit([d.bina[0].size(), d.bina[0][0].id], [1, "kolon"], "alınca üstteki aşağı iner")
	d.elden_koy(0)
	esit([d.bina[0][1].id, d.para], ["oda", 65], "yeni parça bedava taşınır")
	d.eline_al(0, 1)
	esit([d.elden_sat(), d.para], [20, 85], "yeni parça tam fiyata satılır")
	d.geri_al()
	esit([d.bina[0].size(), d.para], [2, 65], "satış geri alınır")
	d.eline_al(0, 0)
	d.vazgec()
	esit([d.bina[0].size(), d.bina[0][0].id, d.para], [2, "kolon", 65], "vazgeçince eski haline döner")
	d.bina[0][1].yeni = false
	d.eline_al(0, 1)
	d.elden_koy(0)
	esit(d.para, 65, "aynı yere koymak bedava")
	d.eline_al(0, 1)
	d.elden_koy(3)
	esit([d.para, d.bina[3].size()], [60, 1], "eski parçayı taşımak 5 para")
	d.eline_al(3, 0)
	esit(d.elden_sat(), 10, "eski parça yarı fiyata satılır")
	d.guclendir("toptan")
	esit(d.fiyat(k), 7, "toplu alım indirimi")
	esit(d.sabah(0), "odasiz", "dairesiz kaybeder")
	d = Durum.new()
	d.basla()
	d.bina[0] = [k, o, o]
	d.olaylar[0] = f
	esit(d.beklenen_kira(), 0, "tahmin yıkımı hesaba katar")
	esit(d.bina[0].size(), 3, "tahmin binayı değiştirmez")
	d = Durum.new()
	d.basla()
	d.bina[0].append(o)
	d.taksitler = [20]
	d.para = 0
	esit(d.sabah(0), "borc", "taksit ödenmezse kaybeder")
	d.para = 500
	d.gun = d.gece_sayisi
	esit(d.sabah(0), "kazandin", "son gece kazanır")

	d = Durum.new()
	d.basla()
	d.teklif = [k, o, p]
	d.yerlestir(0, 2)
	d.yerlestir(1, 2)
	d.guclendir("luks")
	var y := Durum.new()
	esit(y.kayittan_yukle(str_to_var(var_to_str(d.kayda_cevir()))), true, "kayıt yüklenir")
	esit(y.kayda_cevir(), d.kayda_cevir(), "yüklenen oyun aynı")
	esit([y.bina[2][1].id, y.teklif[0], y.teklif[2].id, y.para], ["oda", null, "perde", 70], "parçalar ve para doğru")
	esit(Durum.new().kayittan_yukle({}), false, "bozuk kayıt reddedilir")

	# Kar, çatı, kaya
	var kar := {"tur": "kar", "yon": 1, "guc": 4}
	b = [[k, o, o], [k, o, P.cati], [P.kaya, o], [], [], []]
	esit([Hesap.yuk(b, 0, 0, kar, {}), Hesap.yuk(b, 0, 2, kar, {})], [9, 6], "kar bütün katlara biner")
	esit(Hesap.yuk(b, 1, 0, kar, {}), 6, "çatı karı yarılar")
	esit(Hesap.yuk(b, 0, 0, kar, {"isitma": 1}), 7, "ısıtmalı çatı karı azaltır")
	esit(Hesap.kira(b, 1, 2, {}), 3, "çatı kirası")
	esit(Hesap.kapasite(P.kaya, 0, sel, {}), 99, "kaya selden etkilenmez")
	# Bölümler
	var bozuk: Array = []
	for i in Durum.Bolumler.sayi():
		d = Durum.new()
		d.bolum_basla(i)
		var tamam: bool = d.olaylar.size() == d.gece_sayisi and d.taksitler.size() == d.gece_sayisi and d.guclendirme_sec().size() == 3
		tamam = tamam and Array(d.havuz).all(func(id: String) -> bool: return P.has(id)) and d.acik.count(true) >= 3
		y = Durum.new()
		tamam = tamam and y.kayittan_yukle(d.kayda_cevir()) and y.kayda_cevir() == d.kayda_cevir()
		if not tamam:
			bozuk.append(i)
	esit(bozuk, [], "bütün bölümler açılır ve kaydedilir")
	d = Durum.new()
	d.bolum_basla(2)
	esit([d.konabilir(0, 0), d.konabilir(0, 1)], [false, true], "kapalı sütuna konmaz")
	d = Durum.new()
	d.bolum_basla(8)
	d.teklif = [k, k, k]
	d.bina[0] = [k, k, k, k]
	esit(d.konabilir(0, 0), false, "kat sınırı uygulanır")

	d = Durum.new()
	d.bolum_basla(0)
	var gereksiz: bool = false
	for i in 60:
		gereksiz = gereksiz or "alasim" in d.guclendirme_sec()
	esit(gereksiz, false, "işe yaramayan güçlendirme önerilmez")

	_ceviri_testi()

	print("SONUÇ: ", "TÜM TESTLER GEÇTİ" if hata == 0 else "%d HATA" % hata)
	quit(hata)


func esit(gelen: Variant, beklenen: Variant, ad: String) -> void:
	var tamam: bool = gelen == beklenen
	if not tamam:
		hata += 1
	print("  [%s] %s%s" % ["ok" if tamam else "HATA", ad, "" if tamam else "  beklenen %s, gelen %s" % [beklenen, gelen]])


## Kodda ve verilerde geçen her Türkçe yazının bütün dillerde karşılığı olmalı.
func _ceviri_testi() -> void:
	const Dil = preload("res://oyun/dil.gd")
	var yazilar: Dictionary = {}
	for b: Dictionary in Durum.Bolumler.BOLUMLER:
		yazilar[b.ad] = 1
		yazilar[b.not] = 1
	for b: Dictionary in Durum.Bolumler.BOLGELER:
		yazilar[b.ad] = 1
		yazilar[b.yeni] = 1
	for g: Array in Durum.GUCLENDIRMELER.values():
		yazilar[g[0]] = 1
		yazilar[g[1]] = 1
	for p: Resource in Durum.PARCALAR.values():
		yazilar[p.ad] = 1
		yazilar[p.aciklama] = 1
	var r := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var harf := RegEx.create_from_string("[çğıöşüÇĞİÖŞÜ]|^[A-ZÇĞİÖŞÜ%][^/_]*[a-zçğıöşü]{2}")
	var haric: Array = ["Music", "Stormstack", "Simurg Studio", "SIL Open Font License 1.1"]
	for f: String in ["oyun", "pencereler", "harita", "ayar", "bolumler"]:
		for s: String in FileAccess.get_file_as_string("res://oyun/%s.gd" % f).split("\n"):
			if s.strip_edges().begins_with("#"):
				continue
			for m: RegExMatch in r.search_all(s.get_slice(" # ", 0)):
				if harf.search(m.get_string(1)) and m.get_string(1) not in haric:
					yazilar[m.get_string(1)] = 1
	for kod: String in Dil.DILLER:
		if kod == "tr":
			continue
		var c: Dictionary = Dil.DILLER[kod][1]
		var eksik: Array = yazilar.keys().filter(func(y: String) -> bool: return not c.has(y))
		esit(eksik, [], "%s: %d yazının hepsi çevrili" % [kod, yazilar.size()])
		var isaret := RegEx.create_from_string("%[ds]")
		var bozuk: Array = c.keys().filter(func(y: String) -> bool:
			var al := func(m: RegExMatch) -> String: return m.get_string()
			return isaret.search_all(y).map(al) != isaret.search_all(c[y]).map(al))
		esit(bozuk, [], "%s: %%d ve %%s işaretleri doğru" % kod)
