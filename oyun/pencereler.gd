extends RefCounted
## Duraklatma, ayarlar, nasıl oynanır, hakkında ve onay pencereleri.
## Çizer ve dokunulacak yerleri oyun.tiklar ile oyun.surgular listelerine yazar.

const F = preload("res://oyun/firca.gd")
const Dil = preload("res://oyun/dil.gd")
const Ayar = preload("res://oyun/ayar.gd")
const Bolumler = preload("res://oyun/bolumler.gd")
const Ilerleme = preload("res://oyun/ilerleme.gd")
const Parca = preload("res://oyun/parca_cizim.gd")

const TURUNCU := Color("ef6a3a")
const GRI := Color("6474a8")
const KOYU_YAZI := Color("5b6682")


static func ciz(o: Control, ad: String, t: float) -> void:
	o.draw_rect(Rect2(Vector2.ZERO, o.size), Color(0.05, 0.07, 0.14, 0.74 * clampf(t * 5.0, 0.0, 1.0)))
	var boy: float = {"bolum": 800.0, "klasik": 530.0 if o.kayit_var() else 430.0, "duraklat": 720.0 if o.durum.bolum >= 0 else 640.0, "ayarlar": 940.0, "yardim": 924.0, "hakkinda": 640.0, "onay": 420.0}[ad]
	var r := Rect2(o.size.x * 0.5 - 310, o.size.y * 0.5 - boy * 0.5 + pow(1.0 - clampf(t * 4.0, 0.0, 1.0), 3.0) * 70.0, 620, boy)
	F.kutu(o, r, F.BEYAZ, 34, 14)
	var baslik: String = {"bolum": Dil.c("Bölüm %s") % Bolumler.no(o.secili_bolum), "klasik": "Klasik mod", "duraklat": "Duraklatıldı", "ayarlar": "Ayarlar", "yardim": "Nasıl oynanır", "hakkinda": "Hakkında", "onay": "Emin misin?"}[ad]
	F.yaz(o, baslik, Rect2(r.position + Vector2(90, 22), Vector2(440, 70)), 50, F.KOYU, 0, 800)
	if ad != "onay":
		_kapat(o, Rect2(r.end.x - 82, r.position.y + 26, 58, 58))
	match ad:
		"bolum": _bolum(o, r)
		"klasik": _klasik(o, r)
		"duraklat": _duraklat(o, r)
		"ayarlar": _ayarlar(o, r)
		"yardim": _yardim(o, r)
		"hakkinda": _hakkinda(o, r)
		"onay": _onay(o, r)


static func _kapat(o: Control, r: Rect2) -> void:
	F.kutu(o, r, Color("e6eaf4"), 20)
	var m: Vector2 = r.get_center()
	o.draw_line(m + Vector2(-10, -10), m + Vector2(10, 10), KOYU_YAZI, 5.0, true)
	o.draw_line(m + Vector2(10, -10), m + Vector2(-10, 10), KOYU_YAZI, 5.0, true)
	o.tiklar.append([r, "geri_don"])


static func _duraklat(o: Control, r: Rect2) -> void:
	var y: float = r.position.y + 118
	var b: int = o.durum.bolum
	if b >= 0:
		var h: Array[int] = Bolumler.hedefler(b)
		F.yaz(o, "%s  %s, %s" % [Bolumler.no(b), Dil.c(Bolumler.BOLUMLER[b].ad), Dil.c(Bolumler.BOLGELER[Bolumler.bolge(b)].ad)], Rect2(r.position.x + 40, y - 22, 540, 36), 26, F.KOYU, 0, 800)
		F.yaz(o, Dil.c("Kiralık yer %d/%d      Kayıp %d (en çok %d)") % [o.Hesap.daire_sayisi(o.durum.bina), h[0], o.durum.toplam_kayip, h[1]], Rect2(r.position.x + 40, y + 14, 540, 34), 23, KOYU_YAZI)
		y += 66
	for a: Array in [["Devam et", TURUNCU, "geri_don"], ["Ayarlar", GRI, "p_ayarlar"], ["Nasıl oynanır", GRI, "p_yardim"], ["Baştan başla", GRI, "sor_yeni"]]:
		o._dugme(Rect2(r.position.x + 50, y, 520, 72), a[0], a[1], a[2], true, 30)
		y += 88
	if b >= 0:
		o._dugme(Rect2(r.position.x + 50, y, 252, 72), "Harita", Color("4a7be8"), "harita", true, 30)
		o._dugme(Rect2(r.position.x + 318, y, 252, 72), "Ana menü", GRI, "ana_menu", true, 30)
	else:
		o._dugme(Rect2(r.position.x + 50, y, 520, 72), "Ana menü", Color("4a7be8"), "ana_menu", true, 30)
	F.yaz(o, "Gece çıkarsan aynı günün sabahından devam edersin" if o.gece_mi() else "Oyunun kayıtlı, kaldığın yerden devam edersin", Rect2(r.position.x + 40, y + 88, 540, 36), 22, KOYU_YAZI)


static func _bolum(o: Control, r: Rect2) -> void:
	var i: int = o.secili_bolum
	var b: Dictionary = Bolumler.BOLUMLER[i]
	var bolge: Dictionary = Bolumler.BOLGELER[Bolumler.bolge(i)]
	F.yaz(o, b.ad, Rect2(r.position.x + 40, r.position.y + 88, 540, 50), 38, bolge.renk.darkened(0.1), 0, 800)
	F.yaz(o, bolge.ad, Rect2(r.position.x + 40, r.position.y + 136, 540, 32), 23, KOYU_YAZI)
	# Geceler
	var ol: Array[Dictionary] = Bolumler.olaylar(i)
	var w: float = minf(92.0, 540.0 / ol.size())
	var x0: float = r.get_center().x - w * ol.size() * 0.5
	for n in ol.size():
		var k := Rect2(x0 + n * w + 4, r.position.y + 186, w - 8, 104)
		F.kutu(o, k, Color("c2404a") if ol[n].buyuk else Color("33406b"), 18)
		F.yaz(o, Dil.c("%d. gece") % (n + 1), Rect2(k.position + Vector2(3, 6), Vector2(k.size.x - 6, 24)), 17, Color(1, 1, 1, 0.75))
		F.olay_simgesi(o, ol[n].tur, 1, k.position + Vector2(k.size.x * 0.5, 50), 15, F.SARI)
		F.yaz(o, Dil.c("Güç %d") % ol[n].guc, Rect2(k.position + Vector2(3, 72), Vector2(k.size.x - 6, 26)), 19, F.BEYAZ, 0, 800)
	# Not
	var ilk: bool = i % Bolumler.BOLGE_BOYU == 0
	var nr := Rect2(r.position.x + 40, r.position.y + 308, 540, 96 if ilk else 60)
	F.kutu(o, nr, Color("fff1d6"), 18)
	if ilk:
		o.draw_multiline_string(F.yazi(700), nr.position + Vector2(20, 37), Dil.c(bolge.yeni), HORIZONTAL_ALIGNMENT_CENTER, 500, 23, 3, Color("8a5a12"))
	else:
		F.yaz(o, b.not, nr.grow_individual(-14, 0, -14, 0), 24, Color("8a5a12"))
	# Hedefler
	var h: Array[String] = Bolumler.hedef_yazilari(i)
	for n in 3:
		var y: float = r.position.y + 424 + n * 50
		F.yildiz(o, Vector2(r.position.x + 74, y + 22), 18, Ilerleme.yildiz[i] & (1 << n) != 0)
		F.yaz(o, h[n], Rect2(r.position.x + 108, y, 470, 44), 26, F.KOYU, -1)
	var suren: bool = o.kayitli_bolum == i
	o._dugme(Rect2(r.position.x + 50, r.position.y + 598, 520, 92), "Devam et" if suren else "Oyna", TURUNCU, "bolum_oyna", true, 42)
	var alt: String = "Yarım kalan oyunun var" if suren else ("Tekrar oynayıp eksik yıldızları toplayabilirsin" if Ilerleme.yildiz[i] != 0 else Dil.c("Başlangıç parası %d") % Bolumler.PARA[Bolumler.bolge(i)])
	F.yaz(o, alt, Rect2(r.position.x + 40, r.position.y + 716, 540, 40), 23, KOYU_YAZI)


static func _klasik(o: Control, r: Rect2) -> void:
	F.yaz(o, "10 gece, üç afet, tek bina.", Rect2(r.position.x + 40, r.position.y + 104, 540, 40), 27, KOYU_YAZI)
	F.yaz(o, "Rekor", Rect2(r.position.x + 40, r.position.y + 158, 540, 32), 23, KOYU_YAZI)
	F.yaz(o, str(Ayar.rekor), Rect2(r.position.x + 40, r.position.y + 184, 540, 84), 70, Color("d98a10"), 0, 800)
	var var_mi: bool = o.kayit_var()
	o._dugme(Rect2(r.position.x + 50, r.position.y + 300, 520, 88), "Devam et" if var_mi else "Oyna", TURUNCU, "klasik_devam" if var_mi else "klasik_yeni", true, 38)
	if var_mi:
		o._dugme(Rect2(r.position.x + 50, r.position.y + 410, 520, 72), "Yeni oyun", GRI, "klasik_yeni", true, 29)


static func _surgu(o: Control, r: Rect2, y: float, ad: String, anahtar: String, deger: float) -> void:
	F.yaz(o, ad, Rect2(r.position.x + 44, y, 300, 40), 29, F.KOYU, -1)
	F.yaz(o, "%d" % roundi(deger * 100.0), Rect2(r.end.x - 144, y, 100, 40), 27, KOYU_YAZI, 1)
	var c := Rect2(r.position.x + 58, y + 58, 504, 12)
	F.kutu(o, c, Color("dbe1ef"), 6)
	F.kutu(o, Rect2(c.position, Vector2(maxf(12.0, c.size.x * deger), 12)), TURUNCU, 6)
	var m := Vector2(c.position.x + c.size.x * deger, c.get_center().y)
	o.draw_circle(m + Vector2(0, 3), 19, Color(0, 0, 0, 0.18), true, -1.0, true)
	o.draw_circle(m, 18, Color.WHITE, true, -1.0, true)
	o.draw_circle(m, 11, TURUNCU, true, -1.0, true)
	o.surgular.append([c, anahtar])


static func _anahtar(o: Control, r: Rect2, y: float, ad: String, kimlik: String, acik: bool) -> void:
	F.yaz(o, ad, Rect2(r.position.x + 44, y, 380, 52), 29, F.KOYU, -1)
	var k := Rect2(r.end.x - 138, y + 3, 94, 46)
	F.kutu(o, k, Color("36b87a") if acik else Color("b4bdd1"), 23)
	o.draw_circle(Vector2(k.end.x - 23 if acik else k.position.x + 23, k.get_center().y), 18, Color.WHITE, true, -1.0, true)
	o.tiklar.append([Rect2(r.position.x + 30, y - 4, 560, 60), kimlik])


static func _ayarlar(o: Control, r: Rect2) -> void:
	var y: float = r.position.y + 112
	_surgu(o, r, y, "Müzik", "muzik", Ayar.muzik)
	_surgu(o, r, y + 104, "Ses efektleri", "efekt", Ayar.efekt)
	_anahtar(o, r, y + 220, "Titreşim", "a_titresim", Ayar.titresim)
	_anahtar(o, r, y + 290, "Ekran sarsıntısı", "a_sarsinti", Ayar.sarsinti)
	F.yaz(o, "Oyun hızı", Rect2(r.position.x + 44, y + 366, 300, 40), 29, F.KOYU, -1)
	for i in 3:
		var secili: bool = Ayar.hiz == i
		var b := Rect2(r.position.x + 44 + i * 180, y + 416, 172, 62)
		F.kutu(o, b, TURUNCU if secili else Color("e6eaf4"), 20)
		F.yaz(o, Ayar.HIZ_AD[i], b, 27, F.BEYAZ if secili else KOYU_YAZI, 0, 800)
		o.tiklar.append([b, "a_hiz%d" % i])
	F.yaz(o, "Dil / Language", Rect2(r.position.x + 44, y + 494, 300, 40), 29, F.KOYU, -1)
	var kodlar: Array = Dil.DILLER.keys()
	var w: float = (532.0 - 8.0 * (kodlar.size() - 1)) / kodlar.size()
	for i in kodlar.size():
		var secili: bool = Dil.secili == kodlar[i]
		var b := Rect2(r.position.x + 44 + i * (w + 8), y + 544, w, 62)
		F.kutu(o, b, TURUNCU if secili else Color("e6eaf4"), 20)
		F.yaz(o, Dil.DILLER[kodlar[i]][0], b, 27, F.BEYAZ if secili else KOYU_YAZI, 0, 800)
		o.tiklar.append([b, "dil_%s" % kodlar[i]])
	o._dugme(Rect2(r.position.x + 44, y + 632, 258, 60), "Rekoru sıfırla", Color("b8505a"), "sor_rekor", Ayar.rekor > 0, 23)
	o._dugme(Rect2(r.position.x + 318, y + 632, 258, 60), "Haritayı sıfırla", Color("b8505a"), "sor_ilerleme", Ilerleme.toplam() > 0 and o.asama == o.Asama.MENU, 23)
	o._dugme(Rect2(r.position.x + 44, y + 716, 532, 70), "Tamam", TURUNCU, "geri_don", true, 30)


static func _yardim(o: Control, r: Rect2) -> void:
	var satir: Array = [
		["oda", "Gündüz inşa et", "Kartları binaya sürükle. Yerleşmiş parçaları da taşıyabilir ya da satabilirsin."],
		["kolon", "Sayılara bak", "5/8: parça 5 yük taşıyor, sınırı 8. Kırmızıysa gece yıkılır."],
		["perde", "Afete hazırlan", "Fırtına yandan, deprem alttan, kar tepeden zorlar. Sel alt iki katı zayıflatır. Perde ilk ikisini, çatı karı yarılar."],
		["para", "Taksidi öde", "Her sabah kira gelir, taksit gider. Ödeyemezsen oyun biter."],
		["bahce", "Güçlen", "Her sabah bir güçlendirme seç. Son geceyi atlatınca sıradaki bölüm açılır."],
	]
	var y: float = r.position.y + 112
	for s: Array in satir:
		F.kutu(o, Rect2(r.position.x + 32, y, 84, 84), Color("dfe7fb"), 18)
		if s[0] == "para":
			F.para(o, Vector2(r.position.x + 74, y + 42), 28)
		else:
			Parca.ciz(o, s[0], Rect2(r.position.x + 43, y + 11, 62, 62), 0.0, 0.0, 5)
		F.yaz(o, s[1], Rect2(r.position.x + 134, y - 8, 450, 36), 28, F.KOYU, -1, 800)
		o.draw_multiline_string(F.yazi(600), Vector2(r.position.x + 134, y + 50), Dil.c(s[2]), HORIZONTAL_ALIGNMENT_LEFT, 456, 21, 3, KOYU_YAZI)
		var metin_boyu: float = F.yazi(600).get_multiline_string_size(Dil.c(s[2]), HORIZONTAL_ALIGNMENT_LEFT, 456, 21, 3).y
		y += maxf(134.0, metin_boyu + 54.0)
	o._dugme(Rect2(r.position.x + 44, r.end.y - 100, 532, 70), "Anladım", TURUNCU, "geri_don", true, 30)


static func _hakkinda(o: Control, r: Rect2) -> void:
	var y: float = r.position.y + 112
	for s: Array in [["Stormstack", 46, F.KOYU, 62], ["Simurg Studio", 32, Color("c98a1b"), 76], ["Godot Engine ile yapıldı", 25, KOYU_YAZI, 40], ["godotengine.org/license", 22, KOYU_YAZI, 58],
			["Yazı tipi: Baloo 2, Ek Type", 25, KOYU_YAZI, 40], ["SIL Open Font License 1.1", 22, KOYU_YAZI, 58]]:
		F.yaz(o, s[0], Rect2(r.position.x + 30, y, 560, 50), s[1], s[2], 0, 800 if s[1] > 30 else 600)
		y += s[3]
	o._dugme(Rect2(r.position.x + 44, r.end.y - 100, 532, 70), "Tamam", TURUNCU, "geri_don", true, 30)


static func _onay(o: Control, r: Rect2) -> void:
	F.yaz(o, {"rekor": "Klasik mod rekorun silinecek.", "ilerleme": "Bütün yıldızların ve bölümlerin silinecek.", "bolum": Dil.c("%s bölümündeki yarım oyunun silinecek.") % Bolumler.no(maxi(0, o.kayitli_bolum))}.get(o.onay_isi, "Şu anki oyunun silinecek."), Rect2(r.position.x + 30, r.position.y + 122, 560, 50), 29, KOYU_YAZI)
	o._dugme(Rect2(r.position.x + 50, r.position.y + 204, 520, 76), "Evet, sil" if o.onay_isi in ["rekor", "ilerleme"] else "Evet, baştan başla", Color("d9505a"), "onay_evet", true, 30)
	o._dugme(Rect2(r.position.x + 50, r.position.y + 304, 520, 70), "Vazgeç", GRI, "geri_don", true, 29)
