extends SceneTree
## Harita bölümlerinin zorluğunu ölçer. Çalıştırma: godot --headless --path . -s res://oyun/bolum_botu.gd
## Planlı bot her bölümü oynar, kazanma oranını ve tipik sonucu yazar.

const Hesap = preload("res://oyun/hesap.gd")
const Durum = preload("res://oyun/durum.gd")
const Bolumler = preload("res://oyun/bolumler.gd")
const TUR: int = 60


func _init() -> void:
	for i in Bolumler.sayi():
		var r: Array = olc(i, [], TUR)
		print("%s %-16s kazanma %%%d  daire %s  kayıp %s" % [Bolumler.no(i), Bolumler.BOLUMLER[i].ad, r[0], r[1], r[2]])
	quit()


## [kazanma yüzdesi, kazananların daire sayıları, kazananların kayıpları]
func olc(i: int, taksitler: Array, n: int) -> Array:
	var kaz: int = 0
	var daire: Array = []
	var kayip: Array = []
	for t in n:
		var d := Durum.new()
		d.rng.seed = t * 7 + 1
		d.bolum_basla(i)
		if not taksitler.is_empty():
			d.taksitler.assign(taksitler)
		if _oyna(d, "planli") == "kazandin":
			kaz += 1
			daire.append(Hesap.daire_sayisi(d.bina))
			kayip.append(d.toplam_kayip)
	daire.sort()
	kayip.sort()
	var ceyrek := func(a: Array) -> Array: return [a[a.size() / 4], a[a.size() / 2], a[a.size() * 3 / 4]] if not a.is_empty() else []
	return [100 * kaz / n, ceyrek.call(daire), ceyrek.call(kayip)]


func _oyna(d: Durum, bot: String) -> String:
	while true:
		if bot == "rastgele":
			for i in 3:
				d.yerlestir(i, d.rng.randi() % 6)
		else:
			_planla(d)
			if bot == "tasiyan":
				_tasi(d)
				_planla(d)
			while d.para > d.yenileme_ucreti() + 60 and d.gunluk_yenileme < 5:
				d.yenile()
				_planla(d)
		var kayip: int = _gece(d.bina, d.olay(), d.guc_l)
		var r: String = d.sabah(kayip)
		if r != "devam":
			return r
		var sec: Array = d.guclendirme_sec()
		var en: String = sec[0]
		if bot != "rastgele":
			for x: String in ["luks", "kalkan", "isitma", "duvar", "temel"]:
				if x in sec:
					en = x
					break
		d.guclendir(en)
	return ""


func _gece(b: Array, olay: Dictionary, g: Dictionary) -> int:
	var kayip: int = 0
	while true:
		var y: Vector2i = Hesap.siradaki_kirik(b, olay, g)
		if y.x < 0:
			return kayip
		kayip += Hesap.kir(b, y).size()
	return kayip


func _deger(d: Durum, bina: Array, para: int) -> float:
	var b: Array = bina.duplicate(true)
	_gece(b, d.olay(), d.guc_l)
	var kira: int = Hesap.toplam_kira(b, d.guc_l)
	var kalan: int = d.gece_sayisi - d.gun
	var v: float = para + kira
	if para + kira < d.taksit():
		v -= 500
	if kalan > 0:
		_gece(b, d.olaylar[d.gun], d.guc_l)
		v += Hesap.toplam_kira(b, d.guc_l) * mini(kalan, 4)
		for s: Array in b:
			for p: Resource in s:
				v += p.fiyat * 0.5
	return v


## En çok kazandıran taşımaları, kalmayana kadar yapar.
func _tasi(d: Durum) -> void:
	for tur in 8:
		var en_iyi: float = _deger(d, d.bina, d.para) + 1.0
		var hamle: Array = []
		for s in 6:
			for kat in d.bina[s].size():
				for h in 6:
					d.eline_al(s, kat)
					if d.elden_konabilir(h):
						var ucret: int = d.elden_ucret(h)
						d.bina[h].append(d.elde)
						var v: float = _deger(d, d.bina, d.para - ucret)
						if v > en_iyi:
							en_iyi = v
							hamle = [s, kat, h]
					d.vazgec()
		if hamle.is_empty():
			return
		d.eline_al(hamle[0], hamle[1])
		d.elden_koy(hamle[2])


func _planla(d: Durum) -> void:
	while true:
		var en_iyi: float = _deger(d, d.bina, d.para)
		var hamle := Vector2i(-1, -1)
		for i in 3:
			for s in 6:
				if not d.konabilir(i, s):
					continue
				d.bina[s].append(d.teklif[i])
				var v: float = _deger(d, d.bina, d.para - d.fiyat(d.teklif[i]))
				d.bina[s].pop_back()
				if v > en_iyi:
					en_iyi = v
					hamle = Vector2i(i, s)
		if hamle.x < 0:
			return
		d.yerlestir(hamle.x, hamle.y)
