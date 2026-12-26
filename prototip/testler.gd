extends SceneTree
## Çalıştırma: godot --headless --path . -s res://prototip/testler.gd

const Yuk = preload("res://prototip/yuk_hesabi.gd")
const Durum = preload("res://prototip/oyun_durumu.gd")
var hata: int = 0


func _init() -> void:
	var k: Resource = Durum.PARCALAR[0]
	var o: Resource = Durum.PARCALAR[1]
	var p: Resource = Durum.PARCALAR[2]

	# Rehberdeki örnek
	var b: Array = [[k, o, o], [], [], [], [], []]
	esit(Yuk.yuk(b, 0, 1, 1, 2), 7, "perdesiz oda yükü 7")
	esit(Yuk.siradaki_kirik(b, 1, 2), Vector2i(0, 1), "perdesiz oda kırılır")
	esit(Yuk.kir(b, Vector2i(0, 1)).size(), 2, "üstündeki de düşer")
	esit(b[0].size(), 1, "kolon kalır")
	b = [[k, o, o], [k, p], [], [], [], []]
	esit(Yuk.yuk(b, 0, 1, 1, 2), 6, "perdeli oda yükü 6")
	esit(Yuk.siradaki_kirik(b, 1, 2), Vector2i(-1, -1), "perdeli bina ayakta")

	# Rüzgâr yönü ve siper
	b = [[k], [], [o], [], [], []]
	esit(Yuk.yuk(b, 2, 0, 1, 5), 2, "arkadaki oda siperde")
	esit(Yuk.yuk(b, 2, 0, -1, 5), 7, "sağdan rüzgâr odaya çarpar")
	esit(Yuk.carpilan_sutun(b, 1, 1), -1, "boş katta çarpma yok")

	# Yerleştirme ve para
	var d := Durum.new()
	d.basla()
	d.teklif = [k, o, p]
	esit(d.yerlestir(0, 0), true, "yerleşir")
	esit(d.para, 90, "para düşer")
	esit(d.yerlestir(0, 0), false, "aynı teklif iki kez kullanılamaz")
	esit(d.yerlestir(1, 6), false, "ızgara dışı olmaz")
	d.para = 5
	esit(d.yerlestir(1, 0), false, "para yetmezse olmaz")
	d.para = 100
	for i in 9:
		d.sutunlar[0].append(k)
	esit(d.konabilir(1, 0), false, "dolu sütuna konmaz")

	# Sabah
	d = Durum.new()
	d.basla()
	esit(d.sabah(), "odasiz", "odasız kaybeder")
	d = Durum.new()
	d.basla()
	d.sutunlar[0].append(o)
	d.taksitler = [20]
	d.para = 0
	esit(d.sabah(), "borc", "taksit ödenmezse kaybeder")
	d = Durum.new()
	d.basla()
	d.sutunlar[0].append(o)
	d.gun = d.gece_sayisi
	d.para = 500
	esit(d.sabah(), "kazandin", "son gece kazanır")

	print("SONUÇ: ", "TÜM TESTLER GEÇTİ" if hata == 0 else "%d HATA" % hata)
	quit(hata)


func esit(gelen: Variant, beklenen: Variant, ad: String) -> void:
	var tamam: bool = gelen == beklenen
	if not tamam:
		hata += 1
	print("  [%s] %s%s" % ["ok" if tamam else "HATA", ad, "" if tamam else "  beklenen %s, gelen %s" % [beklenen, gelen]])
