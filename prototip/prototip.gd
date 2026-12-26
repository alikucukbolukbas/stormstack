extends Control
## Prototip ekranı. Her şey renkli kutularla çizilir, kurallar oyun_durumu.gd içindedir.

const Yuk = preload("res://prototip/yuk_hesabi.gd")
const Durum = preload("res://prototip/oyun_durumu.gd")

const EKRAN := Vector2(720, 1280)
const HUCRE: float = 82.0
const IZGARA := Rect2(114, 190, HUCRE * 6, HUCRE * 10)
const ZEMIN: float = 190 + HUCRE * 10
const KART := Vector2(216, 150)
const KART_Y: float = 1030.0
const YESIL := Color(0.36, 0.78, 0.46)
const SARI := Color(0.96, 0.80, 0.30)
const KIRMIZI := Color(0.92, 0.32, 0.30)
const YAZI := Color(0.95, 0.96, 0.98)
const SOLUK := Color(0.66, 0.71, 0.79)

enum Asama { GUNDUZ, GECE, BITTI }

var durum: Durum
var asama: Asama = Asama.GUNDUZ
var suruklenen: int = -1
var fare := Vector2.ZERO
var dusenler: Array[Dictionary] = []
var sarsinti: float = 0.0
var gece_orani: float = 0.0
var zaman: float = 0.0
var mesaj: String = ""
var sonuc_baslik: String = ""
var sonuc_metin: String = ""

@onready var yazi_tipi: Font = ThemeDB.fallback_font
@onready var dugme: Button = Button.new()


func _ready() -> void:
	# Proje ayarına dokunmadan dikey ekran kullan.
	var w: Window = get_window()
	w.content_scale_size = Vector2i(EKRAN)
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	if OS.has_feature("pc") and not w.is_embedded() and not Engine.is_embedded_in_editor():
		w.size = Vector2i(495, 880)
		w.move_to_center()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	dugme.position = Vector2(24, 1196)
	dugme.size = Vector2(672, 68)
	dugme.add_theme_font_size_override("font_size", 28)
	dugme.pressed.connect(_dugmeye_basildi)
	add_child(dugme)
	yeni_oyun()


func yeni_oyun() -> void:
	durum = Durum.new()
	durum.rng.randomize()
	durum.basla()
	dusenler.clear()
	_gunduze_gec("Parçaları binaya sürükle.")


func _gunduze_gec(yazi: String) -> void:
	asama = Asama.GUNDUZ
	mesaj = yazi
	dugme.text = "Geceyi başlat"
	dugme.disabled = false


func _dugmeye_basildi() -> void:
	match asama:
		Asama.GUNDUZ:
			_geceyi_oyna()
		Asama.BITTI:
			yeni_oyun()


func _geceyi_oyna() -> void:
	asama = Asama.GECE
	suruklenen = -1
	dugme.disabled = true
	dugme.text = "Fırtına..."
	mesaj = "Rüzgâr esiyor!"
	await get_tree().create_timer(1.2).timeout
	var kayip: int = 0
	while true:
		var yer: Vector2i = Yuk.siradaki_kirik(durum.sutunlar, durum.ruzgar_yonu, durum.ruzgar_gucu)
		if yer.x < 0:
			break
		var dusen: Array = Yuk.kir(durum.sutunlar, yer)
		kayip += dusen.size()
		for i in dusen.size():
			dusenler.append({
				"parca": dusen[i], "yer": _hucre(yer.x, yer.y + i).position, "aci": 0.0,
				"hiz": Vector2(durum.ruzgar_yonu * randf_range(120, 260), randf_range(-260, -80)),
				"donme": durum.ruzgar_yonu * randf_range(2.0, 6.0),
			})
		sarsinti = 14.0
		mesaj = "%s kırıldı!" % dusen[0].ad
		await get_tree().create_timer(0.5).timeout
	if kayip == 0:
		mesaj = "Bina dayandı!"
	await get_tree().create_timer(0.9).timeout
	_sabah(kayip)


func _sabah(kayip: int) -> void:
	var kira: int = durum.kira_geliri()
	var borc: int = durum.taksit()
	match durum.sabah():
		"devam":
			_gunduze_gec("Kira +%d, taksit -%d, kayıp %d parça." % [kira, borc, kayip])
		"kazandin":
			_bitir("Kazandın!", "%d oda ayakta, %d paran kaldı." % [durum.oda_sayisi(), durum.para])
		"odasiz":
			_bitir("Yıkıldı", "Ayakta oda kalmadı.")
		"borc":
			_bitir("Battın", "Taksit %d, paran %d." % [borc, durum.para])


func _bitir(baslik: String, metin: String) -> void:
	asama = Asama.BITTI
	sonuc_baslik = baslik
	sonuc_metin = metin
	mesaj = ""
	dugme.text = "Tekrar oyna"
	dugme.disabled = false


# --- Girdi (dokunma, Godot tarafından fareye çevrilir) ---

func _gui_input(olay: InputEvent) -> void:
	if asama != Asama.GUNDUZ:
		return
	if olay is InputEventMouseMotion:
		fare = olay.position
	elif olay is InputEventMouseButton and olay.button_index == MOUSE_BUTTON_LEFT:
		fare = olay.position
		if olay.pressed:
			for i in 3:
				if _kart(i).has_point(fare) and durum.teklif[i] != null:
					if durum.para >= durum.teklif[i].fiyat:
						suruklenen = i
					else:
						mesaj = "Paran yetmiyor."
		elif suruklenen >= 0:
			var s: int = _hedef_sutun()
			if durum.yerlestir(suruklenen, s):
				mesaj = "Gece yükünü kutuların üstünde görüyorsun."
			elif s >= 0:
				mesaj = "Bu sütun dolu."
			suruklenen = -1


func _tutulan_yer() -> Vector2:
	# Telefonda parça parmağın altında kalmasın.
	return fare + (Vector2(0, -90) if DisplayServer.is_touchscreen_available() else Vector2.ZERO)


func _hedef_sutun() -> int:
	var y: Vector2 = _tutulan_yer()
	if y.y < IZGARA.position.y - 40 or y.y > KART_Y - 5:
		return -1
	var s: int = floori((y.x - IZGARA.position.x) / HUCRE)
	return s if s >= 0 and s < 6 else -1


# --- Çizim ---

func _process(delta: float) -> void:
	zaman += delta
	sarsinti = move_toward(sarsinti, 0.0, delta * 30.0)
	gece_orani = move_toward(gece_orani, 1.0 if asama == Asama.GECE else 0.0, delta * 2.0)
	for d in dusenler:
		d.hiz.y += 1500.0 * delta
		d.yer += d.hiz * delta
		d.aci += d.donme * delta
	dusenler = dusenler.filter(func(d: Dictionary) -> bool: return d.yer.y < 1400.0)
	queue_redraw()


func _hucre(s: int, kat: int) -> Rect2:
	return Rect2(IZGARA.position.x + s * HUCRE, ZEMIN - (kat + 1) * HUCRE, HUCRE, HUCRE)


func _kart(i: int) -> Rect2:
	return Rect2(Vector2(24 + i * 228, KART_Y), KART)


func _draw() -> void:
	var gok: Color = Color(0.20, 0.27, 0.38).lerp(Color(0.06, 0.08, 0.15), gece_orani)
	draw_rect(Rect2(Vector2.ZERO, EKRAN), gok)
	_ust_bilgi()
	draw_set_transform(Vector2(randf_range(-1, 1), randf_range(-1, 1)) * sarsinti)
	_izgarayi_ciz()
	_ruzgari_ciz()
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0, ZEMIN, 720, 1280 - ZEMIN), Color(0.13, 0.15, 0.19))
	draw_rect(Rect2(0, ZEMIN, 720, 6), Color(0.45, 0.36, 0.28))
	for d in dusenler:
		var m: Vector2 = d.yer + Vector2.ONE * HUCRE / 2
		draw_set_transform(m, d.aci)
		draw_rect(Rect2(-HUCRE / 2 + 3, -HUCRE / 2 + 3, HUCRE - 6, HUCRE - 6), d.parca.renk.darkened(0.25))
	draw_set_transform(Vector2.ZERO)
	if asama == Asama.BITTI:
		_sonucu_ciz()
	else:
		_kartlari_ciz()
		_suruklemeyi_ciz()


func _yaz(metin: String, yer: Vector2, genislik: float, boy: int, renk: Color = YAZI, hiza := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	draw_string(yazi_tipi, yer, metin, hiza, genislik, boy, renk)


func _ust_bilgi() -> void:
	_yaz("Gün %d/%d" % [durum.gun, durum.gece_sayisi], Vector2(24, 48), 200, 32, YAZI, HORIZONTAL_ALIGNMENT_LEFT)
	_yaz("Para %d" % durum.para, Vector2(260, 48), 200, 32, SARI)
	var yeter: bool = durum.para + durum.kira_geliri() >= durum.taksit()
	_yaz("Taksit %d" % durum.taksit(), Vector2(476, 48), 220, 32, YAZI if yeter else KIRMIZI, HORIZONTAL_ALIGNMENT_RIGHT)
	_yaz("Bu gece rüzgâr %s, gücü %d" % ["soldan" if durum.ruzgar_yonu > 0 else "sağdan", durum.ruzgar_gucu], Vector2(24, 96), 672, 26)
	_yaz(mesaj, Vector2(24, 138), 672, 24, SOLUK)


func _izgarayi_ciz() -> void:
	for s in 6:
		for kat in 10:
			draw_rect(_hucre(s, kat).grow(-2), Color(1, 1, 1, 0.05))
	for s in 6:
		for kat in durum.sutunlar[s].size():
			var p: Resource = durum.sutunlar[s][kat]
			_kutu_ciz(_hucre(s, kat), p, Yuk.yuk(durum.sutunlar, s, kat, durum.ruzgar_yonu, durum.ruzgar_gucu))


func _kutu_ciz(r: Rect2, p: Resource, yuk: int) -> void:
	draw_rect(r.grow(-3), p.renk)
	_yaz(p.ad, r.position + Vector2(0, 28), HUCRE, 19, Color(0.1, 0.12, 0.16))
	var oran: float = float(yuk) / p.kapasite
	var renk: Color = KIRMIZI if oran > 1.0 else YESIL.lerp(SARI, clampf(oran * 2.0 - 1.0, 0.0, 1.0))
	var etiket := Rect2(r.position + Vector2(9, 40), Vector2(HUCRE - 18, 32))
	draw_rect(etiket, Color(0.1, 0.12, 0.16))
	_yaz("%d/%d" % [yuk, p.kapasite], etiket.position + Vector2(0, 24), etiket.size.x, 22, renk)


## Kenardaki oklar: her katta rüzgârın bindireceği ek yük.
func _ruzgari_ciz() -> void:
	var sol: bool = durum.ruzgar_yonu > 0
	for kat in 10:
		var y: float = _hucre(0, kat).get_center().y
		var dolu: bool = Yuk.carpilan_sutun(durum.sutunlar, kat, durum.ruzgar_yonu) >= 0
		var renk := Color(0.65, 0.85, 1.0, 0.95 if dolu else 0.3)
		var bas: float = 18.0 if sol else 702.0
		var uc: float = bas + durum.ruzgar_yonu * 34.0
		draw_line(Vector2(bas, y), Vector2(uc, y), renk, 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(uc, y - 8), Vector2(uc + durum.ruzgar_yonu * 12.0, y), Vector2(uc, y + 8)]), renk)
		_yaz("+%d" % Yuk.ruzgar_yuku(durum.sutunlar, kat, durum.ruzgar_gucu), Vector2(66 if sol else 610, y + 8), 44, 21, renk)
	if gece_orani > 0.0:
		for i in 26:
			var hiz: float = 700.0 + (i * 37) % 300
			var x: float = fposmod(i * 131.0 + zaman * hiz, 900.0) - 100.0
			if not sol:
				x = 720.0 - x
			var y2: float = 180.0 + (i * 97) % 800
			draw_line(Vector2(x, y2), Vector2(x - durum.ruzgar_yonu * 70.0, y2), Color(0.8, 0.9, 1, 0.35 * gece_orani), 2.0)


func _kartlari_ciz() -> void:
	for i in 3:
		var r: Rect2 = _kart(i)
		var p: Resource = durum.teklif[i]
		if p == null or i == suruklenen:
			draw_rect(r, Color(1, 1, 1, 0.12), false, 2.0)
			continue
		var acik: bool = asama == Asama.GUNDUZ and durum.para >= p.fiyat
		draw_rect(r, p.renk if acik else p.renk.darkened(0.55))
		var koyu := Color(0.1, 0.12, 0.16)
		_yaz(p.ad, r.position + Vector2(0, 38), KART.x, 29, koyu)
		_yaz("Fiyat %d" % p.fiyat, r.position + Vector2(0, 70), KART.x, 23, koyu)
		_yaz("Ağırlık %d, taşır %d" % [p.agirlik, p.kapasite], r.position + Vector2(0, 101), KART.x, 20, koyu)
		var ozellik: String = "Kira +%d" % p.kira if p.kira > 0 else ("Rüzgârı yarılar" if p.ruzgar_keser else "")
		_yaz(ozellik, r.position + Vector2(0, 131), KART.x, 20, koyu)


func _suruklemeyi_ciz() -> void:
	if suruklenen < 0:
		return
	var p: Resource = durum.teklif[suruklenen]
	var s: int = _hedef_sutun()
	if s >= 0:
		var olur: bool = durum.konabilir(suruklenen, s)
		var kat: int = mini(durum.sutunlar[s].size(), 9)
		if olur:
			# Bırakırsan oluşacak yükleri göster.
			durum.sutunlar[s].append(p)
			for k in kat + 1:
				_kutu_ciz(_hucre(s, k), durum.sutunlar[s][k], Yuk.yuk(durum.sutunlar, s, k, durum.ruzgar_yonu, durum.ruzgar_gucu))
			durum.sutunlar[s].pop_back()
		draw_rect(_hucre(s, kat).grow(-1), YESIL if olur else KIRMIZI, false, 5.0)
	var r := Rect2(_tutulan_yer() - Vector2.ONE * 36, Vector2.ONE * 72)
	draw_rect(r, Color(p.renk, 0.75))
	_yaz(p.ad, r.position + Vector2(0, 43), 72, 18, Color(0.1, 0.12, 0.16))


func _sonucu_ciz() -> void:
	draw_rect(Rect2(60, 420, 600, 230), Color(0.08, 0.10, 0.15, 0.95))
	_yaz(sonuc_baslik, Vector2(60, 520), 600, 60, YESIL if sonuc_baslik == "Kazandın!" else KIRMIZI)
	_yaz(sonuc_metin, Vector2(60, 590), 600, 28)
