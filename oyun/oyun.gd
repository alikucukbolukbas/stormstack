extends Control
## Ana ekran: girdi, animasyon ve çizim. Kurallar durum.gd ve hesap.gd içindedir.

const F = preload("res://oyun/firca.gd")
const Hesap = preload("res://oyun/hesap.gd")
const Durum = preload("res://oyun/durum.gd")
const Ses = preload("res://oyun/ses.gd")
const Parca = preload("res://oyun/parca_cizim.gd")
const Ayar = preload("res://oyun/ayar.gd")
const Pencere = preload("res://oyun/pencereler.gd")
const Acilis = preload("res://oyun/studyo_acilis.gd")
const Sahne = preload("res://oyun/sahne.gd")

const H: float = 74.0
const KAYIT: String = "user://stormstack_oyun.cfg"
const OLAY_AD: Dictionary = {"firtina": "Fırtına", "deprem": "Deprem", "sel": "Sel"}
const GUC_SIMGE: Dictionary = {
	"beton": "kolon", "duvar": "oda", "alasim": "celik", "luks": "oda", "carsi": "dukkan", "yesil": "bahce",
	"kalkan": "firtina", "temel": "deprem", "toptan": "para", "sigorta": "para", "hibe": "para",
}

enum Asama { MENU, GUNDUZ, GECE, SABAH, SECIM, BITTI }

var durum := Durum.new()
var ses: Ses
var sahne: Sahne
var asama: Asama = Asama.MENU
var asama_t: float = 0.0
var zaman: float = 0.0
var yeni_rekor: bool = false

var fare := Vector2.ZERO
var suruk: int = -1
var suruk_yer := Vector2.ZERO
var son_sutun: int = -1
var bilgi := Vector2i(-1, -1)
var aday := Vector2i(-1, -1)  # basılan ama henüz sürüklenmeyen bina parçası
var aday_bas := Vector2.ZERO
var uyari: Vector2i = Vector2i(-1, -1)
var hizli: bool = false
var pencereler: Array[String] = []  # en üstteki sonuncu
var pencere_t: float = 0.0
var surgular: Array = []
var tutulan_surgu: String = ""
var onay_isi: String = ""
var kosu: int = 0                   # değişince süren gece akışı durur
var kayitli_surum: int = -1
var _son_us: int = 0
static var acilis_gosterildi: bool = false
var basili: String = ""
var tiklar: Array = []

var hedef_para: float = 0.0
var goster_para: float = 0.0
var para_ziplama: float = 0.0
var konfeti: Array[Dictionary] = []
var ucanlar: Array[Dictionary] = []
var mesaj: String = ""
var mesaj_t: float = 0.0
var afis: String = ""
var afis_alt: String = ""
var afis_t: float = 99.0
var secenekler: Array = []
var son_kazandi: bool = false
var son_metin: String = ""
var _tahmin: int = 0
var _tahmin_anahtari: Array = []


func _ready() -> void:
	# Proje ayarına dokunmadan dikey ekran kullan. Uzun telefonlarda yukarı doğru genişler.
	var w: Window = get_window()
	w.content_scale_size = Vector2i(720, 1280)
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if OS.has_feature("pc") and not w.is_embedded() and not Engine.is_embedded_in_editor():
		w.size = Vector2i(495, 880)
		w.move_to_center()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().quit_on_go_back = false
	Ayar.yukle()
	ses = Ses.new()
	add_child(ses)
	sahne = Sahne.new()
	add_child(sahne)
	sahne.kur(self)
	_menuye_don()
	if not acilis_gosterildi:
		acilis_gosterildi = true
		var a := Acilis.new()
		add_child(a)
		ses.bekle = true
		a.bitti.connect(func() -> void: ses.bekle = false)


func _notification(n: int) -> void:
	if not is_node_ready():
		return
	match n:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_geri_tusu()
		NOTIFICATION_APPLICATION_PAUSED:
			# Arama gelince ya da uygulama arkaya geçince oyun beklesin.
			_kaydet_oyunu()
			_duraklat()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and e.keycode == KEY_ESCAPE:
		_geri_tusu()


func _geri_tusu() -> void:
	if not pencereler.is_empty():
		_pencere_kapat()
	elif asama == Asama.MENU:
		get_tree().quit()
	elif asama == Asama.BITTI:
		_menuye_don()
	else:
		_duraklat()


# --- Pencereler ---

func _pencere_ac(ad: String) -> void:
	if durum.elde != null:
		durum.vazgec()
	suruk = -1
	aday = Vector2i(-1, -1)
	hizli = false
	basili = ""
	pencereler.append(ad)
	pencere_t = 0.0


func _pencere_kapat() -> void:
	pencereler.pop_back()
	pencere_t = 1.0
	Ayar.kaydet()


func _duraklat() -> void:
	if asama not in [Asama.MENU, Asama.BITTI] and pencereler.is_empty():
		_pencere_ac("duraklat")


func gece_mi() -> bool:
	return asama in [Asama.GECE, Asama.SABAH]


# --- Oyun kaydı ---

func kayit_var() -> bool:
	return FileAccess.file_exists(KAYIT)


## Gündüz her değişiklikte yazılır. Gece kapanırsa o günün son hali kalır.
func _kaydet_oyunu() -> void:
	if asama not in [Asama.GUNDUZ, Asama.SECIM] or durum.elde != null:
		return
	var k := ConfigFile.new()
	k.set_value("oyun", "durum", durum.kayda_cevir())
	k.set_value("oyun", "secenekler", secenekler if asama == Asama.SECIM else [])
	k.save(KAYIT)
	kayitli_surum = durum.surum


func _kaydi_sil() -> void:
	if kayit_var():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(KAYIT))


func _devam_et() -> void:
	var k := ConfigFile.new()
	var yeni := Durum.new()
	if k.load(KAYIT) != OK or not yeni.kayittan_yukle(k.get_value("oyun", "durum", {})):
		_kaydi_sil()
		_yeni_oyun()
		return
	kosu += 1
	durum = yeni
	_tahmin_anahtari = []
	sahne.temizle()
	hedef_para = durum.para
	goster_para = durum.para
	secenekler = k.get_value("oyun", "secenekler", [])
	if secenekler.is_empty():
		_gun_baslat()
	else:
		_gec(Asama.SECIM)


# --- Akış ---

func _gec(a: Asama) -> void:
	asama = a
	asama_t = 0.0
	suruk = -1
	bilgi = Vector2i(-1, -1)


func _menuye_don() -> void:
	kosu += 1
	pencereler.clear()
	ucanlar.clear()
	konfeti.clear()
	uyari = Vector2i(-1, -1)
	afis_t = 99.0
	mesaj_t = 0.0
	durum = Durum.new()
	durum.basla()
	var P: Dictionary = Durum.PARCALAR
	var b: Array = [[], [P.dukkan, P.kolon, P.oda], [P.perde, P.oda, P.oda, P.bahce], [P.dukkan, P.celik, P.oda, P.oda, P.teras], [P.kolon, P.oda, P.bahce], []]
	durum.bina = b.map(func(s: Array) -> Array: return s.map(func(p: Resource) -> Resource: return durum.kopya(p)))
	sahne.temizle()
	ses.gece("")
	_gec(Asama.MENU)


func _yeni_oyun() -> void:
	kosu += 1
	pencereler.clear()
	ucanlar.clear()
	konfeti.clear()
	uyari = Vector2i(-1, -1)
	mesaj_t = 0.0
	secenekler = []
	ses.gece("")
	_tahmin_anahtari = []
	durum = Durum.new()
	durum.rng.randomize()
	durum.basla()
	sahne.temizle()
	hedef_para = durum.para
	goster_para = durum.para
	_gun_baslat()


func _gun_baslat() -> void:
	_gec(Asama.GUNDUZ)
	ses.cal("sabah", 1.0, -4.0)
	var o: Dictionary = durum.olay()
	var alt: String = ""
	match durum.gun:
		1: alt = "Parçaları binaya sürükle, bu geceye hazırlan"
		2: alt = "Binadaki parçaları da taşıyabilir ya da satabilirsin"
		3: alt = "Sel, alt iki katın gücünü düşürür"
		4: alt = "Deprem, her sütunun zemin katını zorlar"
	if alt == "":
		alt = "Büyük fırtına geliyor!" if o.buyuk else "Bu gece: %s" % OLAY_AD[o.tur]
	_afis("%d. Gün" % durum.gun if durum.gun < durum.gece_sayisi else "Son Gün", alt)


func _afis(a: String, alt: String) -> void:
	afis = a
	afis_alt = alt
	afis_t = 0.0


func _soyle(m: String) -> void:
	mesaj = m
	mesaj_t = 2.2


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn).timeout


func _geceyi_oyna() -> void:
	var bu: int = kosu
	durum.gece_baslar()
	_gec(Asama.GECE)
	var o: Dictionary = durum.olay()
	ses.gece(o.tur)
	_afis(("Büyük " if o.buyuk else "") + OLAY_AD[o.tur], "Dayan!")
	# Afet yavaş yavaş güçlenir
	await _bekle(3.0)
	if kosu != bu:
		return
	if o.tur == "firtina":
		sahne.yildirim()
	await _bekle(1.8)
	if kosu != bu:
		return
	var kayip: int = 0
	while true:
		var y: Vector2i = Hesap.siradaki_kirik(durum.bina, o, durum.guc_l)
		if y.x < 0:
			break
		# Önce gıcırdar ve titrer, sonra çöker
		var p: Resource = durum.bina[y.x][y.y]
		uyari = y
		sahne.sallan[p] = 0.0
		ses.cal("gicirti", randf_range(0.85, 1.1))
		await _bekle(0.75)
		if kosu != bu:
			return
		ses.cal("catla", randf_range(0.85, 1.1))
		sahne.toz(sahne.hucre(y.x, y.y).get_center(), 4, 50, 40)
		await _bekle(0.55)
		if kosu != bu:
			return
		uyari = Vector2i(-1, -1)
		var dusen: Array = Hesap.kir(durum.bina, y)
		durum.surum += 1
		kayip += dusen.size()
		sahne.yik(y.x, y.y, dusen, float(o.yon) if o.tur == "firtina" else [-1.0, 1.0].pick_random())
		sahne.sarsinti = 10.0
		ses.cal("yikil", randf_range(0.9, 1.05))
		if Ayar.titresim:
			Input.vibrate_handheld(120)
		await _bekle(1.7)
		if kosu != bu:
			return
	await _bekle(1.6)
	if kosu != bu:
		return
	ses.gece("")
	_soyle("Bina dayandı!" if kayip == 0 else "%d parça yıkıldı" % kayip)
	_gec(Asama.SABAH)
	await _bekle(2.2)
	if kosu != bu:
		return
	await _kiralari_topla(kayip)
	if kosu != bu:
		return
	var taksit: int = durum.taksit()
	var sonuc: String = durum.sabah(kayip)
	hedef_para = durum.para
	if sonuc in ["devam", "kazandin"]:
		_ucan("Taksit −%d" % taksit, Vector2(size.x * 0.5, 230 + _ust()), F.KIRMIZI)
	await _bekle(1.7)
	if kosu != bu:
		return
	match sonuc:
		"devam":
			secenekler = durum.guclendirme_sec()
			ses.cal("sec", 0.8)
			_gec(Asama.SECIM)
		"kazandin": _bitir(true, "Binan 10 gece ayakta kaldı")
		"odasiz": _bitir(false, "Ayakta kiralık yer kalmadı")
		"borc": _bitir(false, "Taksit %d, paran %d" % [taksit, durum.para])


func _kiralari_topla(kayip: int) -> void:
	var bu: int = kosu
	var n: int = 0
	for kat in Durum.KAT:
		for s in Durum.SUTUN:
			if kat >= durum.bina[s].size():
				continue
			var k: int = Hesap.kira(durum.bina, s, kat, durum.guc_l)
			if k <= 0:
				continue
			var m: Vector2 = sahne.hucre(s, kat).get_center()
			ucanlar.append({"tur": "para", "yer": m, "bas": m, "t": 0.0, "deger": k})
			_ucan("+%d" % k, m, F.SARI)
			ses.cal("para", minf(1.0 + n * 0.05, 2.0), -5.0)
			n += 1
			await _bekle(0.2)
			if kosu != bu:
				return
	var sg: int = durum.sigorta(kayip)
	if sg > 0:
		hedef_para += sg
		_ucan("Sigorta +%d" % sg, Vector2(size.x * 0.5, 230), F.YESIL)
	await _bekle(1.4)
	if kosu != bu:
		return


func _bitir(kazandi: bool, metin: String) -> void:
	_kaydi_sil()
	son_kazandi = kazandi
	son_metin = metin
	yeni_rekor = durum.puan > Ayar.rekor
	if yeni_rekor:
		Ayar.rekor = durum.puan
		Ayar.kaydet()
	ses.cal("kazan" if kazandi else "kaybet")
	if kazandi:
		for i in 90:
			konfeti.append({"yer": Vector2(randf() * size.x, randf_range(-500, -10)), "hiz": Vector2(randf_range(-40, 40), randf_range(130, 260)),
				"omur": 6.0, "renk": [F.SARI, F.KIRMIZI, F.YESIL, F.MAVI].pick_random(), "boy": randf_range(6, 11), "cek": 20.0})
	_gec(Asama.BITTI)


func _tikla(k: String) -> void:
	ses.cal("tik")
	match k:
		"oyna": _yeni_oyun()
		"devam": _devam_et()
		"menu": _menuye_don()
		"ana_menu":
			_pencere_kapat()
			_kaydet_oyunu()
			_menuye_don()
		"disli": _duraklat()
		"cik": get_tree().quit()
		"geri_don": _pencere_kapat()
		"sor_yeni", "sor_rekor":
			onay_isi = k.trim_prefix("sor_")
			_pencere_ac("onay")
		"onay_evet":
			if onay_isi == "rekor":
				Ayar.rekor = 0
				_pencere_kapat()
			else:
				_kaydi_sil()
				_yeni_oyun()
		"a_titresim":
			Ayar.titresim = not Ayar.titresim
			if Ayar.titresim:
				Input.vibrate_handheld(60)
		"a_sarsinti": Ayar.sarsinti = not Ayar.sarsinti
		"gece": _geceyi_oyna()
		"geri":
			durum.geri_al()
			hedef_para = durum.para
		"yenile":
			durum.yenile()
			hedef_para = durum.para
			ses.cal("sec", 1.2, -6.0)
	if k.begins_with("p_"):
		_pencere_ac(k.trim_prefix("p_"))
	if k.begins_with("a_hiz"):
		Ayar.hiz = int(k.right(1))
	if k == "sat" and bilgi.x >= 0:
		durum.eline_al(bilgi.x, bilgi.y)
		_kaydir(bilgi.x, bilgi.y)
		_sat()
		bilgi = Vector2i(-1, -1)
	if k.begins_with("sec") and asama == Asama.SECIM:
		durum.guclendir(secenekler[int(k.right(1))])
		hedef_para = durum.para
		ses.cal("sec")
		_gun_baslat()


# --- Girdi (dokunma, Godot tarafından fareye çevrilir) ---

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		fare = e.position
		_surgu_ayarla()
		_aday_surukle()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		fare = e.position
		if e.pressed:
			_bas()
		else:
			_birak()


func _surgu_ayarla() -> void:
	if tutulan_surgu == "":
		return
	for a: Array in surgular:
		if a[1] == tutulan_surgu:
			var v: float = snappedf(clampf((fare.x - a[0].position.x) / a[0].size.x, 0.0, 1.0), 0.01)
			if a[1] == "muzik":
				Ayar.muzik = v
			else:
				Ayar.efekt = v
			Ayar.uygula()


func _bas() -> void:
	basili = ""
	for a: Array in surgular:
		if a[0].grow_individual(24, 24, 24, 24).has_point(fare):
			tutulan_surgu = a[1]
			_surgu_ayarla()
			return
	for i in range(tiklar.size() - 1, -1, -1):
		if tiklar[i][0].has_point(fare):
			basili = tiklar[i][1]
			return
	if not pencereler.is_empty():
		return
	bilgi = Vector2i(-1, -1)
	if asama in [Asama.GECE, Asama.SABAH]:
		hizli = true
		return
	if asama != Asama.GUNDUZ:
		return
	for i in 3:
		if _kart(i).has_point(fare) and durum.teklif[i] != null:
			if durum.para >= durum.fiyat(durum.teklif[i]):
				suruk = i
				son_sutun = -1
				suruk_yer = _kart(i).position + Vector2(54, 60)
				ses.cal("al")
			else:
				ses.cal("hata")
				_soyle("Paran yetmiyor")
			return
	for s in Durum.SUTUN:
		for kat in durum.bina[s].size():
			if sahne.hucre(s, kat).has_point(fare):
				aday = Vector2i(s, kat)
				aday_bas = fare


## Basılan bina parçası biraz çekilince ele gelir.
func _aday_surukle() -> void:
	if aday.x < 0 or fare.distance_to(aday_bas) < 14.0:
		return
	suruk_yer = sahne.hucre(aday.x, aday.y).get_center()
	son_sutun = -1
	durum.eline_al(aday.x, aday.y)
	_kaydir(aday.x, aday.y)
	aday = Vector2i(-1, -1)
	ses.cal("al")


## Altı boşalan parçalar bir kat aşağı süzülür.
func _kaydir(s: int, kat: int) -> void:
	for k in range(kat, durum.bina[s].size()):
		durum.bina[s][k].yukarida += H
		durum.bina[s][k].dusme_hizi = 0.0


func _sat() -> void:
	var f: int = durum.elden_sat()
	hedef_para = durum.para
	ses.cal("sat")
	_ucan("+%d" % f, Vector2(size.x * 0.5, sahne.zemin() + 60), F.SARI)


func _birak() -> void:
	hizli = false
	if tutulan_surgu != "":
		if tutulan_surgu == "efekt":
			ses.cal("koy")
		tutulan_surgu = ""
		return
	if basili != "":
		var k: String = basili
		basili = ""
		for t: Array in tiklar:
			if t[1] == k and t[0].grow(12).has_point(fare):
				_tikla(k)
				return
		return
	if aday.x >= 0:
		bilgi = aday
		aday = Vector2i(-1, -1)
		ses.cal("tik")
		return
	var s: int = _hedef_sutun()
	if durum.elde != null:
		if _satis_alani().has_point(fare):
			_sat()
		elif durum.elden_konabilir(s):
			var bedel: int = durum.elden_ucret(s)
			durum.elden_koy(s)
			_dusur(s)
			hedef_para = durum.para
			if bedel > 0:
				_ucan("−%d" % bedel, sahne.hucre(s, durum.bina[s].size()).get_center(), F.KIRMIZI)
		else:
			if s >= 0:
				ses.cal("hata")
				_soyle("Bu sütun dolu" if durum.bina[s].size() >= Durum.KAT else "Taşımaya paran yetmiyor")
			durum.vazgec()
		return
	if suruk < 0:
		return
	if durum.yerlestir(suruk, s):
		_dusur(s)
		hedef_para = durum.para
	elif s >= 0:
		ses.cal("hata")
		_soyle("Bu sütun dolu")
	suruk = -1


func _dusur(s: int) -> void:
	var p: Resource = durum.bina[s].back()
	p.yukarida = 95.0
	p.dusme_hizi = 40.0


func _tutulan() -> Vector2:
	# Telefonda parça parmağın altında kalmasın.
	return fare + (Vector2(0, -95) if DisplayServer.is_touchscreen_available() else Vector2.ZERO)


func _hedef_sutun() -> int:
	var y: Vector2 = _tutulan()
	if y.y > sahne.zemin() + 15:
		return -1
	var s: int = floori((y.x - sahne.hucre(0, 0).position.x) / H)
	return s if s >= 0 and s < Durum.SUTUN else -1


# --- Yerleşim ---

func _kart(i: int) -> Rect2:
	return Rect2(size.x * 0.5 - 342 + i * 232, sahne.zemin() + 26, 220, 176)


func _satis_alani() -> Rect2:
	return Rect2(size.x * 0.5 - 342, sahne.zemin() + 26, 684, 264)


# --- Kare güncelleme ---

func _process(d: float) -> void:
	# Gece ve sabah parmak basılıyken hızlanır.
	# Pencere açıkken oyun durur, pencerenin kendisi gerçek zamanla canlanır.
	var durdu: bool = not pencereler.is_empty() and asama != Asama.MENU
	Engine.time_scale = 0.0 if durdu else Ayar.HIZLAR[Ayar.hiz] * (2.8 if hizli and gece_mi() else 1.0)
	var simdi: int = Time.get_ticks_usec()
	pencere_t += clampf((simdi - _son_us) / 1000000.0, 0.0, 0.1)
	_son_us = simdi
	ses.duraklat(durdu)
	if durum.surum != kayitli_surum and asama in [Asama.GUNDUZ, Asama.SECIM]:
		_kaydet_oyunu()
	zaman += d
	asama_t += d
	afis_t += d
	mesaj_t -= d
	sahne.guncelle(d, asama == Asama.GECE, asama_t)
	if absf(goster_para - hedef_para) > 0.5:
		goster_para = lerpf(goster_para, hedef_para, 1.0 - exp(-d * 6.0))
	else:
		goster_para = hedef_para
	para_ziplama = move_toward(para_ziplama, 0.0, d * 4.0)
	_parcalari_dusur(d)
	if suruk >= 0 or durum.elde != null:
		suruk_yer = suruk_yer.lerp(_tutulan(), 1.0 - exp(-d * 20.0))
		var s: int = _hedef_sutun()
		if s != son_sutun:
			son_sutun = s
			if s >= 0:
				ses.cal("tik", 1.3, -10.0)
	for p in konfeti:
		p.omur -= d
		p.hiz.y += p.cek * d
		p.yer += p.hiz * d
	konfeti = konfeti.filter(func(p: Dictionary) -> bool: return p.omur > 0.0)
	for u in ucanlar:
		u.t += d
		if u.tur == "para" and u.t >= 1.0:
			hedef_para += u.deger
			para_ziplama = 1.0
	ucanlar = ucanlar.filter(func(u: Dictionary) -> bool: return u.t < (1.0 if u.tur == "para" else 1.8))
	queue_redraw()


func _parcalari_dusur(d: float) -> void:
	for s in Durum.SUTUN:
		for kat in durum.bina[s].size():
			var p: Resource = durum.bina[s][kat]
			p.ezilme = lerpf(p.ezilme, 0.0, 1.0 - exp(-d * 9.0))
			if p.yukarida <= 0.0:
				continue
			p.dusme_hizi += 1150.0 * d
			p.yukarida -= p.dusme_hizi * d
			if p.yukarida <= 0.0:
				p.yukarida = 0.0
				p.ezilme = clampf(p.dusme_hizi / 6500.0, 0.0, 0.08)
				ses.cal("koy", randf_range(0.85, 1.0))
				sahne.sarsinti = maxf(sahne.sarsinti, 2.5)
				var r: Rect2 = sahne.hucre(s, kat)
				for x: float in [r.position.x + 6, r.end.x - 6]:
					sahne.toz(Vector2(x, r.end.y), 3, 42, 55, Color("d6cdbd"), 0.45)


func _ucan(m: String, yer: Vector2, renk: Color) -> void:
	ucanlar.append({"tur": "yazi", "metin": m, "yer": yer, "renk": renk, "t": 0.0})


# --- Çizim ---

func _draw() -> void:
	tiklar.clear()
	surgular.clear()
	if asama == Asama.MENU:
		_menuyu_ciz()
	else:
		_oyunu_ciz()
	if not pencereler.is_empty():
		# Alttaki düğmeler basılmasın.
		tiklar.clear()
		Pencere.ciz(self, pencereler.back(), pencere_t)


func _oyunu_ciz() -> void:
	var o: Dictionary = durum.olay()
	if asama == Asama.GUNDUZ:
		_onizleme(o)
	if asama in [Asama.GUNDUZ, Asama.GECE]:
		_yukleri_ciz(o)
	_ust_panel(o)
	_alt_panel()
	if asama == Asama.GUNDUZ:
		_bilgiyi_ciz(o)
		_suruklemeyi_ciz()
	_ucanlari_ciz()
	_afisi_ciz()
	if asama == Asama.SECIM:
		_secimi_ciz()
	elif asama == Asama.BITTI:
		_sonu_ciz()
	for p in konfeti:
		draw_set_transform(p.yer, zaman * 3.0 + p.boy, Vector2(1.0, absf(sin(zaman * 4.0 + p.boy * 9.0))))
		draw_rect(Rect2(-p.boy, -p.boy * 0.6, p.boy * 2, p.boy * 1.2), Color(p.renk, minf(1.0, p.omur)))
	draw_set_transform(Vector2.ZERO)


## Gündüz: afetin nereye vuracağını gösterir.
func _onizleme(o: Dictionary) -> void:
	var sol: float = sahne.hucre(0, 0).position.x
	if suruk >= 0 or durum.elde != null:
		for s in Durum.SUTUN:
			F.kutu(self, Rect2(sol + s * H + 3, sahne.zemin() - 10 * H, H - 6, 10 * H), Color(1, 1, 1, 0.20 if s == son_sutun else 0.08), 14)
	var en: int = 0
	for s: Array in durum.bina:
		en = maxi(en, s.size())
	if o.tur == "firtina":
		for kat in mini(10, en + 1):
			var y: float = sahne.hucre(0, kat).get_center().y
			var dolu: bool = kat < en
			var a: float = 1.0 if dolu else 0.4
			var x: float = sol - 50 if o.yon > 0 else sol + 6 * H + 50
			var oy: float = sin(zaman * 4.0 + kat * 0.8) * 4.0 * o.yon
			F.kutu(self, Rect2(x - 34, y - 17, 68, 34), Color(0.11, 0.14, 0.24, 0.72 * a), 17)
			F.yaz(self, "+%d" % Hesap.ruzgar_yuku(durum.bina, kat, o, durum.guc_l), Rect2(x - 34 if o.yon > 0 else x - 4, y - 17, 38, 34), 22, Color(1, 1, 1, a))
			var u := Vector2(x + o.yon * 22 + oy, y)
			draw_colored_polygon(PackedVector2Array([u, u + Vector2(-o.yon * 13, -9), u + Vector2(-o.yon * 13, 9)]), Color(F.SARI, a))
	elif o.tur == "deprem":
		for s in Durum.SUTUN:
			if durum.bina[s].is_empty():
				continue
			var r := Rect2(sol + s * H + 14, sahne.zemin() + 1 + sin(zaman * 9.0 + s) * 1.5, H - 28, 24)
			F.kutu(self, r, Color("b3413f"), 12)
			F.yaz(self, "+%d" % Hesap.deprem_yuku(durum.bina, s, o, durum.guc_l), r, 19)
	else:
		var y: float = sahne.zemin() - 2 * H
		for i in 23:
			draw_rect(Rect2(sol - 16 + i * 21, y - 1.5, 12, 3), Color("1f6fa8"))
		F.kutu(self, Rect2(sol + 6 * H + 14, y - 16, 104, 32), Color("1f6fa8"), 16)
		F.yaz(self, "gücü −%d" % Hesap.sel_kaybi(o, durum.guc_l), Rect2(sol + 6 * H + 14, y - 16, 104, 32), 20)


## Kutuların yük etiketleri, çatlaklar ve bırakılacak yerin önizlemesi.
func _yukleri_ciz(o: Dictionary) -> void:
	var yeni: Resource = null
	var gecerli: bool = false
	if suruk >= 0 and son_sutun >= 0:
		yeni = durum.teklif[suruk]
		gecerli = durum.konabilir(suruk, son_sutun)
	elif durum.elde != null and son_sutun >= 0:
		yeni = durum.elde
		gecerli = durum.elden_konabilir(son_sutun)
	if gecerli:
		# Bırakılırsa oluşacak yükleri göster.
		durum.bina[son_sutun].append(yeni)
	for s in Durum.SUTUN:
		for kat in durum.bina[s].size():
			var p: Resource = durum.bina[s][kat]
			var hayal: bool = gecerli and s == son_sutun and kat == durum.bina[s].size() - 1
			var r: Rect2 = sahne.hucre(s, kat) if hayal else sahne.kare(s, kat, p)
			var y: int = Hesap.yuk(durum.bina, s, kat, o, durum.guc_l)
			var kap: int = Hesap.kapasite(p, kat, o, durum.guc_l)
			if hayal:
				Parca.ciz(self, p.id, r, 0.0, zaman, p.tohum)
				draw_rect(r, Color(1, 1, 1, 0.28 + sin(zaman * 4.0) * 0.1))
				draw_rect(r.grow(-2), F.YESIL if y <= kap else F.KIRMIZI, false, 4.0)
			if y > kap:
				_catlak(r, p.tohum + kat, uyari == Vector2i(s, kat))
			var et := Rect2(r.position + Vector2(12, 49), Vector2(50, 22))
			var renk: Color = F.SARI if y * 4 >= kap * 3 else F.YESIL
			F.kutu(self, et, Color(0.10, 0.13, 0.22, 0.88) if y <= kap else F.KIRMIZI, 11)
			F.yaz(self, "%d/%d" % [y, kap], et, 18, renk if y <= kap else F.BEYAZ)
	if gecerli:
		durum.bina[son_sutun].pop_back()


func _catlak(r: Rect2, tohum: int, kiriliyor: bool) -> void:
	draw_rect(r, Color(1, 0.12, 0.10, 0.16 + 0.10 * sin(zaman * 4.0)))
	for i in 5 if kiriliyor else 3:
		var n := PackedVector2Array()
		var q: Vector2 = r.position + Vector2(8 + i * (14 if kiriliyor else 24), 6 + (tohum * (i + 3)) % 14)
		for j in 6:
			n.append(q)
			q += Vector2(((tohum * 5 + i * 11 + j * 7) % 19) - 9, 7 + (tohum + j) % 5)
		draw_polyline(n, Color(1, 1, 1, 0.25), 4.0, true)
		draw_polyline(n, Color(0.07, 0.05, 0.08, 0.92), 2.4 if kiriliyor else 1.8, true)


func _dugme(r: Rect2, metin: String, renk: Color, kimlik: String, acik: bool = true, boy: int = 28) -> void:
	if acik:
		tiklar.append([r, kimlik])
	var bas: bool = basili == kimlik and acik
	var k: Color = renk if acik else Color("4a5472")
	F.kutu(self, Rect2(r.position + Vector2(0, 6), r.size), k.darkened(0.35), 20)
	var g := Rect2(r.position + Vector2(0, 5 if bas else 0), r.size)
	F.kutu(self, g, k, 20)
	F.yaz(self, metin, g.grow_individual(-10, 0, -10, 0), boy, F.BEYAZ if acik else F.SOLUK, 0, 800)


func _disli_dugmesi() -> void:
	var r := Rect2(size.x * 0.5 + 282, 24 + _ust(), 60, 60)
	tiklar.append([r.grow(6), "disli"])
	F.kutu(self, r, Color(0.11, 0.14, 0.24, 0.82), 20)
	disli(self, r.get_center(), 17.0, F.BEYAZ, Color(0.11, 0.14, 0.24))


static func disli(c: CanvasItem, m: Vector2, r: float, renk: Color, ic: Color) -> void:
	for i in 8:
		var y := Vector2.from_angle(i * TAU / 8.0)
		c.draw_line(m + y * r * 0.5, m + y * r * 1.12, renk, r * 0.42, true)
	c.draw_circle(m, r * 0.80, renk, true, -1.0, true)
	c.draw_circle(m, r * 0.36, ic, true, -1.0, true)


## Uzun telefonlarda kamera çentiğine yer bırakır.
func _ust() -> float:
	return clampf((size.y - 1280.0) * 0.3, 0.0, 60.0)


func _ust_panel(o: Dictionary) -> void:
	var x: float = size.x * 0.5 - 342
	var y: float = 24 + _ust()
	var koyu := Color(0.11, 0.14, 0.24, 0.82)
	F.kutu(self, Rect2(x, y, 170, 60), koyu, 20)
	F.yaz(self, "Gece %d/%d" % [durum.gun, durum.gece_sayisi], Rect2(x, y - 6, 170, 60), 27)
	for i in durum.gece_sayisi:
		draw_rect(Rect2(x + 21 + i * 13, y + 46, 10, 4), F.YESIL if i < durum.gun - 1 else (F.SARI if i == durum.gun - 1 else Color(1, 1, 1, 0.2)))
	var pr := Rect2(x + 182, y, 172, 60)
	F.kutu(self, pr.grow(para_ziplama * 4.0), koyu, 20)
	F.para(self, pr.position + Vector2(34, 30), 19 + para_ziplama * 3.0)
	F.yaz(self, str(roundi(goster_para)), Rect2(pr.position + Vector2(58, 0), Vector2(104, 60)), 36, F.SARI, 0, 800)
	var kira: int = _beklenen_kira()
	var yeter: bool = durum.para + kira >= durum.taksit() or asama != Asama.GUNDUZ
	var sr := Rect2(x + 366, y, 246, 60)
	F.kutu(self, sr, koyu if yeter else Color("8f2f3f"), 20)
	F.yaz(self, "Kira +%d" % kira, Rect2(sr.position + Vector2(14, 2), Vector2(218, 28)), 22, F.YESIL, -1)
	F.yaz(self, "Taksit −%d" % durum.taksit(), Rect2(sr.position + Vector2(14, 29), Vector2(218, 28)), 22, Color("ff9ea1") if yeter else F.BEYAZ, -1)
	_disli_dugmesi()
	# Afet tahmini
	var er := Rect2(x, y + 70, 460, 48)
	F.kutu(self, er, Color("c2404a") if o.buyuk else Color("33406b"), 18)
	F.olay_simgesi(self, o.tur, o.yon, er.position + Vector2(32, 25), 15, F.SARI)
	var metin: String = "Bu gece: %s%s, gücü %d" % ["Büyük " if o.buyuk else "", OLAY_AD[o.tur], o.guc]
	F.yaz(self, metin, Rect2(er.position + Vector2(60, 0), Vector2(390, 48)), 24, F.BEYAZ, -1)
	if durum.gun < durum.gece_sayisi:
		var yr := Rect2(x + 470, y + 70, 214, 48)
		var yo: Dictionary = durum.olaylar[durum.gun]
		F.kutu(self, yr, koyu, 18)
		F.olay_simgesi(self, yo.tur, yo.yon, yr.position + Vector2(28, 25), 12, F.SOLUK)
		F.yaz(self, "Yarın: %s" % OLAY_AD[yo.tur], Rect2(yr.position + Vector2(50, 0), Vector2(156, 48)), 20, F.SOLUK, -1)
	if mesaj_t > 0.0:
		var a: float = minf(1.0, mesaj_t * 3.0)
		var mr := Rect2(size.x * 0.5 - 170, y + 130, 340, 46)
		F.kutu(self, mr, Color(0.11, 0.14, 0.24, snappedf(0.9 * a, 0.1)), 20)
		F.yaz(self, mesaj, mr, 24, Color(1, 1, 1, a))


## Bu gece yıkılacaklar düşüldükten sonra sabah gelecek kira.
func _beklenen_kira() -> int:
	if asama != Asama.GUNDUZ:
		return Hesap.toplam_kira(durum.bina, durum.guc_l)
	var anahtar: Array = [durum.gun, durum.surum, durum.guc_l.hash()]
	if anahtar != _tahmin_anahtari:
		_tahmin_anahtari = anahtar
		_tahmin = durum.beklenen_kira()
	return _tahmin


func _alt_panel() -> void:
	if asama in [Asama.GECE, Asama.SABAH]:
		var g: Rect2 = _satis_alani()
		F.yaz(self, "Fırtına sürüyor|Deprem sürüyor|Sular yükseliyor".split("|")[["firtina", "deprem", "sel"].find(durum.olay().tur)] if asama == Asama.GECE else "Kiralar toplanıyor",
			Rect2(g.position + Vector2(0, 70), Vector2(684, 56)), 40, F.BEYAZ, 0, 800)
		F.yaz(self, "Hızlandırmak için ekrana basılı tut", Rect2(g.position + Vector2(0, 130), Vector2(684, 40)), 25, F.SARI if hizli else F.SOLUK)
		return
	if durum.elde != null:
		var g: Rect2 = _satis_alani()
		var ustunde: bool = g.has_point(fare)
		F.kutu(self, g, Color("c23b46") if ustunde else Color("54303f"), 26, 0, 3, Color("ff8a8f"))
		F.para(self, g.position + Vector2(342, 74), 34 + (4 if ustunde else 0))
		F.yaz(self, "Sat: +%d" % durum.satis_fiyati(durum.elde), Rect2(g.position + Vector2(0, 118), Vector2(684, 62)), 48, F.BEYAZ, 0, 800)
		F.yaz(self, "Bugün aldığın parça: tam fiyat, taşıması bedava" if durum.elde.yeni else "Eski parça: yarı fiyat, taşıması %d para" % durum.tasima_fiyati, Rect2(g.position + Vector2(0, 184), Vector2(684, 40)), 24, Color("ffd5d7"))
		return
	for i in 3:
		var r: Rect2 = _kart(i)
		var p: Resource = durum.teklif[i]
		if p == null or i == suruk or asama != Asama.GUNDUZ:
			F.kutu(self, r, Color(1, 1, 1, 0.06), 22, 0, 2, Color(1, 1, 1, 0.12))
			if p == null or i == suruk:
				continue
		var g: float = clampf(asama_t * 1.9 - i * 0.3, 0.0, 1.0) if asama == Asama.GUNDUZ else 0.0
		if g <= 0.0:
			continue
		r.position.y += pow(1.0 - g, 3.0) * 260.0
		var yeter: bool = durum.para >= durum.fiyat(p)
		F.kutu(self, r, F.BEYAZ if yeter else Color("aab2c6"), 22, 8)
		F.kutu(self, Rect2(r.position + Vector2(10, 10), Vector2(94, 94)), p.renk.lerp(Color.WHITE, 0.55), 16)
		Parca.ciz(self, p.id, Rect2(r.position + Vector2(20, 20), Vector2(74, 74)), 0.0, zaman, i * 5 + durum.gun)
		F.yaz(self, p.ad, Rect2(r.position + Vector2(108, 14), Vector2(106, 34)), 25, F.KOYU, 0, 800)
		F.para(self, r.position + Vector2(134, 76), 16)
		F.yaz(self, str(durum.fiyat(p)), Rect2(r.position + Vector2(152, 56), Vector2(50, 40)), 31, F.KOYU if yeter else F.KIRMIZI, -1, 800)
		F.yaz(self, p.aciklama, Rect2(r.position + Vector2(8, 106), Vector2(204, 32)), 22, p.renk.darkened(0.45), 0, 800)
		F.yaz(self, "Taşır %d   Ağırlık %d" % [Hesap.kapasite(p, 9, durum.olay(), durum.guc_l), p.agirlik], Rect2(r.position + Vector2(8, 137), Vector2(204, 28)), 19, Color("5b6682"))
	var x: float = size.x * 0.5 - 342
	var y: float = sahne.zemin() + 218
	var gun: bool = asama == Asama.GUNDUZ
	_dugme(Rect2(x, y, 132, 72), "Geri al", Color("6474a8"), "geri", gun and durum.geri_alinabilir(), 24)
	_dugme(Rect2(x + 144, y, 176, 72), "Yenile −%d" % durum.yenileme_ucreti(), Color("4a7be8"), "yenile", gun and durum.para >= durum.yenileme_ucreti(), 24)
	_dugme(Rect2(x + 332, y, 352, 72), "Geceyi başlat" if gun else "...", Color("ef6a3a"), "gece", gun, 32)


func _suruklemeyi_ciz() -> void:
	if suruk < 0 and durum.elde == null:
		return
	var p: Resource = durum.elde if durum.elde != null else durum.teklif[suruk]
	var egim: float = clampf((_tutulan().x - suruk_yer.x) * 0.012, -0.35, 0.35)
	draw_set_transform(suruk_yer, egim, Vector2.ONE * 1.08)
	F.kutu(self, Rect2(-H / 2, -H / 2, H, H), Color(0, 0, 0, 0.01), 4, 14)
	Parca.ciz(self, p.id, Rect2(-H / 2, -H / 2, H, H), 0.0, zaman, p.tohum)
	draw_set_transform(Vector2.ZERO)


## Dokunulan parçanın yük dökümü.
func _bilgiyi_ciz(o: Dictionary) -> void:
	if bilgi.x < 0 or bilgi.y >= durum.bina[bilgi.x].size():
		return
	var p: Resource = durum.bina[bilgi.x][bilgi.y]
	var satir: Array = [["Kendi ağırlığı", p.agirlik], ["Üstündekiler", Hesap.ust_yuk(durum.bina, bilgi.x, bilgi.y)]]
	var ek: int = Hesap.olay_yuku(durum.bina, bilgi.x, bilgi.y, o, durum.guc_l)
	if ek > 0:
		satir.append([OLAY_AD[o.tur], ek])
	satir.append(["Toplam yük", Hesap.yuk(durum.bina, bilgi.x, bilgi.y, o, durum.guc_l)])
	satir.append(["Taşıyabildiği", Hesap.kapasite(p, bilgi.y, o, durum.guc_l)])
	var kira: int = Hesap.kira(durum.bina, bilgi.x, bilgi.y, durum.guc_l)
	if kira > 0:
		satir.append(["Sabah kirası", kira])
	var h: Rect2 = sahne.hucre(bilgi.x, bilgi.y)
	draw_rect(h, F.SARI, false, 4.0)
	var r := Rect2(0, 0, 250, 146 + satir.size() * 30)
	r.position = Vector2(h.end.x + 10 if bilgi.x < 3 else h.position.x - 260, clampf(h.position.y - 40, 170, sahne.zemin() - r.size.y - 8))
	F.kutu(self, r, F.BEYAZ, 18, 10)
	F.yaz(self, p.ad, Rect2(r.position + Vector2(16, 8), Vector2(218, 34)), 26, p.renk.darkened(0.35), -1, 800)
	for i in satir.size():
		var s := Rect2(r.position + Vector2(16, 43 + i * 30), Vector2(218, 30))
		F.yaz(self, satir[i][0], s, 21, Color("5b6682"), -1)
		F.yaz(self, str(satir[i][1]), s, 23, F.KOYU, 1, 800)
	var y2: float = r.end.y - 96
	_dugme(Rect2(r.position.x + 14, y2, 222, 48), "Sat +%d" % durum.satis_fiyati(p), Color("d9505a"), "sat", true, 24)
	F.yaz(self, "Taşımak için sürükle", Rect2(r.position.x + 14, y2 + 58, 222, 30), 19, Color("5b6682"))


func _ucanlari_ciz() -> void:
	var hedef := Vector2(size.x * 0.5 - 342 + 216, 54 + _ust())
	for u in ucanlar:
		if u.tur == "para":
			var t: float = smoothstep(0.0, 1.0, u.t)
			var orta: Vector2 = u.bas.lerp(hedef, 0.4) + Vector2(110, -40)
			F.para(self, u.bas.lerp(orta, t).lerp(orta.lerp(hedef, t), t * t), 15)
		else:
			var a: float = clampf((1.8 - u.t) * 2.0, 0.0, 1.0)
			var r := Rect2(u.yer + Vector2(-150, -30 - 50.0 * sqrt(u.t)), Vector2(300, 40))
			F.yaz(self, u.metin, Rect2(r.position + Vector2(2, 3), r.size), 32, Color(0.1, 0.13, 0.22, a * 0.7), 0, 800)
			F.yaz(self, u.metin, r, 32, Color(u.renk, a), 0, 800)


func _afisi_ciz() -> void:
	if afis_t > 3.0:
		return
	var a: float = clampf(afis_t * 3.5, 0.0, 1.0) * clampf((3.0 - afis_t) * 2.5, 0.0, 1.0)
	var y: float = size.y * 0.34
	draw_rect(Rect2(0, y, size.x, 150 * a), Color(0.10, 0.13, 0.22, 0.86 * a))
	var kay: float = pow(1.0 - clampf(afis_t * 2.2, 0.0, 1.0), 3.0) * -160.0
	F.yaz(self, afis, Rect2(kay + size.x * 0.5 - 340, y + 14, 680, 74), 66, Color(1, 1, 1, a), 0, 800)
	F.yaz(self, afis_alt, Rect2(-kay + size.x * 0.5 - 330, y + 92, 660, 40), 27, Color(F.SARI, a))


func _karart(a: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.08, 0.16, a * clampf(asama_t * 4.0, 0.0, 1.0)))


func _simge(ad: String, m: Vector2) -> void:
	if ad == "para":
		F.para(self, m, 32)
	elif OLAY_AD.has(ad):
		F.olay_simgesi(self, ad, 1, m, 28, F.MAVI)
	else:
		Parca.ciz(self, ad, Rect2(m - Vector2(37, 37), Vector2(74, 74)), 0.0, zaman, 5)


func _secimi_ciz() -> void:
	_karart(0.72)
	var y: float = size.y * 0.5 - 330
	F.yaz(self, "Geceyi atlattın!", Rect2(size.x * 0.5 - 330, y, 660, 70), 56, F.BEYAZ, 0, 800)
	F.yaz(self, "Bir güçlendirme seç", Rect2(size.x * 0.5 - 330, y + 70, 660, 44), 29, F.SARI)
	for i in 3:
		var g: float = clampf(asama_t * 1.9 - i * 0.3, 0.0, 1.0)
		var r := Rect2(size.x * 0.5 - 300 + pow(1.0 - g, 3.0) * 500.0, y + 145 + i * 158, 600, 138)
		var k: String = "sec%d" % i
		if asama_t > 0.9:
			tiklar.append([r, k])
		if basili == k:
			r = r.grow(-6)
		var u: String = secenekler[i]
		F.kutu(self, r, F.BEYAZ, 26, 10)
		F.kutu(self, Rect2(r.position + Vector2(16, 16), Vector2(106, 106)), Color("dfe7fb"), 20)
		_simge(GUC_SIMGE[u], r.position + Vector2(69, 69))
		F.yaz(self, Durum.GUCLENDIRMELER[u][0], Rect2(r.position + Vector2(142, 22), Vector2(440, 46)), 34, F.KOYU, -1, 800)
		F.yaz(self, Durum.GUCLENDIRMELER[u][1], Rect2(r.position + Vector2(142, 70), Vector2(440, 40)), 24, Color("5b6682"), -1)


func _sonu_ciz() -> void:
	_karart(0.66)
	var g: float = clampf(asama_t * 2.5, 0.0, 1.0)
	var r := Rect2(size.x * 0.5 - 290, size.y * 0.5 - 300 + pow(1.0 - g, 3.0) * -700.0, 580, 540)
	F.kutu(self, r, F.BEYAZ, 34, 14)
	F.yaz(self, "Kazandın!" if son_kazandi else "Oyun bitti", Rect2(r.position + Vector2(20, 28), Vector2(540, 80)), 68, Color("2fae6d") if son_kazandi else Color("e0454d"), 0, 800)
	F.yaz(self, son_metin, Rect2(r.position + Vector2(20, 108), Vector2(540, 40)), 26, Color("5b6682"))
	F.yaz(self, "Puan", Rect2(r.position + Vector2(20, 168), Vector2(540, 32)), 24, Color("5b6682"))
	F.yaz(self, str(int(durum.puan * clampf(asama_t - 0.4, 0.0, 1.0))), Rect2(r.position + Vector2(20, 194), Vector2(540, 90)), 78, F.KOYU, 0, 800)
	F.yaz(self, "Yeni rekor!" if yeni_rekor else "Rekor %d" % Ayar.rekor, Rect2(r.position + Vector2(20, 284), Vector2(540, 38)), 28, Color("d98a10"))
	_dugme(Rect2(r.position + Vector2(40, 346), Vector2(500, 78)), "Tekrar oyna", Color("ef6a3a"), "oyna", asama_t > 0.6, 34)
	_dugme(Rect2(r.position + Vector2(40, 442), Vector2(500, 64)), "Ana menü", Color("6474a8"), "menu", asama_t > 0.6, 27)


func _menuyu_ciz() -> void:
	var y: float = 150 + _ust()
	for satir in 2:
		var m: String = ["STORM", "STACK"][satir]
		var boy: int = 128
		var en: float = F.yazi(800).get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
		var x: float = size.x * 0.5 - en * 0.5
		for i in m.length():
			var hw: float = F.yazi(800).get_string_size(m[i], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
			var hr := Rect2(x, y + satir * 112 + sin(zaman * 2.2 + i * 0.6 + satir) * 6.0, hw, 130)
			F.yaz(self, m[i], Rect2(hr.position + Vector2(0, 8), Vector2(0, 130)), boy, Color("23305c"), -1, 800)
			F.yaz(self, m[i], Rect2(hr.position, Vector2(0, 130)), boy, F.BEYAZ if satir == 0 else F.SARI, -1, 800)
			x += hw
	var z: float = sahne.zemin()
	var o: float = size.x * 0.5
	if Ayar.rekor > 0:
		var rr := Rect2(o - 120, y + 262, 240, 46)
		F.kutu(self, rr, Color(0.11, 0.14, 0.24, 0.6), 23)
		F.yaz(self, "Rekor %d" % Ayar.rekor, rr, 26, F.SARI)
	if kayit_var():
		_dugme(Rect2(o - 300, z + 44, 600, 92), "Devam et", Color("ef6a3a"), "devam", true, 42)
		_dugme(Rect2(o - 300, z + 154, 292, 74), "Yeni oyun", Color("4a7be8"), "sor_yeni", true, 28)
		_dugme(Rect2(o + 8, z + 154, 292, 74), "Ayarlar", Color("6474a8"), "p_ayarlar", true, 28)
	else:
		_dugme(Rect2(o - 300, z + 44, 600, 92), "Oyna", Color("ef6a3a"), "oyna", true, 46)
		_dugme(Rect2(o - 300, z + 154, 600, 74), "Ayarlar", Color("6474a8"), "p_ayarlar", true, 28)
	var pc: bool = OS.has_feature("pc")
	var w: float = 600.0 if not pc else 442.0
	_dugme(Rect2(o - 300, z + 246, w * 0.5 - 8, 62), "Nasıl oynanır", Color("46527c"), "p_yardim", true, 24)
	_dugme(Rect2(o - 300 + w * 0.5 + 8, z + 246, w * 0.5 - 8, 62), "Hakkında", Color("46527c"), "p_hakkinda", true, 24)
	if pc:
		_dugme(Rect2(o + 158, z + 246, 142, 62), "Çıkış", Color("46527c"), "cik", true, 24)
