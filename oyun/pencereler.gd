extends RefCounted
## Duraklatma, ayarlar, nasıl oynanır, hakkında ve onay pencereleri.
## Çizer ve dokunulacak yerleri oyun.tiklar ile oyun.surgular listelerine yazar.

const F = preload("res://oyun/firca.gd")
const Ayar = preload("res://oyun/ayar.gd")
const Parca = preload("res://oyun/parca_cizim.gd")

const TURUNCU := Color("ef6a3a")
const GRI := Color("6474a8")
const KOYU_YAZI := Color("5b6682")


static func ciz(o: Control, ad: String, t: float) -> void:
	o.draw_rect(Rect2(Vector2.ZERO, o.size), Color(0.05, 0.07, 0.14, 0.74 * clampf(t * 5.0, 0.0, 1.0)))
	var boy: float = {"duraklat": 640.0, "ayarlar": 820.0, "yardim": 900.0, "hakkinda": 640.0, "onay": 420.0}[ad]
	var r := Rect2(o.size.x * 0.5 - 310, o.size.y * 0.5 - boy * 0.5 + pow(1.0 - clampf(t * 4.0, 0.0, 1.0), 3.0) * 70.0, 620, boy)
	F.kutu(o, r, F.BEYAZ, 34, 14)
	var baslik: String = {"duraklat": "Duraklatıldı", "ayarlar": "Ayarlar", "yardim": "Nasıl oynanır", "hakkinda": "Hakkında", "onay": "Emin misin?"}[ad]
	F.yaz(o, baslik, Rect2(r.position + Vector2(90, 22), Vector2(440, 70)), 50, F.KOYU, 0, 800)
	if ad != "onay":
		_kapat(o, Rect2(r.end.x - 82, r.position.y + 26, 58, 58))
	match ad:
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
	for a: Array in [["Devam et", TURUNCU, "geri_don"], ["Ayarlar", GRI, "p_ayarlar"], ["Nasıl oynanır", GRI, "p_yardim"], ["Baştan başla", GRI, "sor_yeni"], ["Ana menü", Color("4a7be8"), "ana_menu"]]:
		o._dugme(Rect2(r.position.x + 50, y, 520, 72), a[0], a[1], a[2], true, 30)
		y += 88
	F.yaz(o, "Gece çıkarsan aynı günün sabahından devam edersin" if o.gece_mi() else "Oyunun kayıtlı, kaldığın yerden devam edersin", Rect2(r.position.x + 40, y + 8, 540, 36), 22, KOYU_YAZI)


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
	o._dugme(Rect2(r.position.x + 44, y + 512, 532, 60), "Rekoru sıfırla (%d)" % Ayar.rekor, Color("b8505a"), "sor_rekor", Ayar.rekor > 0, 25)
	o._dugme(Rect2(r.position.x + 44, y + 596, 532, 70), "Tamam", TURUNCU, "geri_don", true, 30)


static func _yardim(o: Control, r: Rect2) -> void:
	var satir: Array = [
		["oda", "Gündüz inşa et", "Kartları binaya sürükle. Yerleşmiş parçaları da taşıyabilir ya da satabilirsin."],
		["kolon", "Sayılara bak", "5/8: parça 5 yük taşıyor, sınırı 8. Kırmızıysa gece yıkılır."],
		["perde", "Afete hazırlan", "Fırtına yandan, deprem alttan zorlar. Sel alt iki katı zayıflatır. Perde ilk ikisini yarılar."],
		["para", "Taksidi öde", "Her sabah kira gelir, taksit gider. Ödeyemezsen oyun biter."],
		["bahce", "Güçlen", "Her sabah bir güçlendirme seç ve 10 gece dayan."],
	]
	var y: float = r.position.y + 112
	for s: Array in satir:
		F.kutu(o, Rect2(r.position.x + 32, y, 84, 84), Color("dfe7fb"), 18)
		if s[0] == "para":
			F.para(o, Vector2(r.position.x + 74, y + 42), 28)
		else:
			Parca.ciz(o, s[0], Rect2(r.position.x + 43, y + 11, 62, 62), 0.0, 0.0, 5)
		F.yaz(o, s[1], Rect2(r.position.x + 134, y - 8, 450, 36), 28, F.KOYU, -1, 800)
		o.draw_multiline_string(F.yazi(600), Vector2(r.position.x + 134, y + 50), s[2], HORIZONTAL_ALIGNMENT_LEFT, 456, 21, 3, KOYU_YAZI)
		y += 134
	o._dugme(Rect2(r.position.x + 44, r.end.y - 100, 532, 70), "Anladım", TURUNCU, "geri_don", true, 30)


static func _hakkinda(o: Control, r: Rect2) -> void:
	var y: float = r.position.y + 112
	for s: Array in [["Stormstack", 46, F.KOYU, 62], ["Simurg Studio", 32, Color("c98a1b"), 76], ["Godot Engine ile yapıldı", 25, KOYU_YAZI, 40], ["godotengine.org/license", 22, KOYU_YAZI, 58],
			["Yazı tipi: Baloo 2, Ek Type", 25, KOYU_YAZI, 40], ["SIL Open Font License 1.1", 22, KOYU_YAZI, 58]]:
		F.yaz(o, s[0], Rect2(r.position.x + 30, y, 560, 50), s[1], s[2], 0, 800 if s[1] > 30 else 600)
		y += s[3]
	o._dugme(Rect2(r.position.x + 44, r.end.y - 100, 532, 70), "Tamam", TURUNCU, "geri_don", true, 30)


static func _onay(o: Control, r: Rect2) -> void:
	F.yaz(o, "Rekorun silinecek." if o.onay_isi == "rekor" else "Şu anki oyunun silinecek.", Rect2(r.position.x + 30, r.position.y + 122, 560, 50), 29, KOYU_YAZI)
	o._dugme(Rect2(r.position.x + 50, r.position.y + 204, 520, 76), "Evet, sil" if o.onay_isi == "rekor" else "Evet, baştan başla", Color("d9505a"), "onay_evet", true, 30)
	o._dugme(Rect2(r.position.x + 50, r.position.y + 304, 520, 70), "Vazgeç", GRI, "geri_don", true, 29)
