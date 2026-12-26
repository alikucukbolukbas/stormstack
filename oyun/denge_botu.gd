extends SceneTree
## Dengeyi ölçer. Çalıştırma: godot --headless --path . -s res://oyun/denge_botu.gd
## Rastgele bot gelişigüzel oynar. Planlı bot her parça için en iyi sütunu arar.
## Taşıyan bot ayrıca eski parçaların yerini değiştirir.

const Hesap = preload("res://oyun/hesap.gd")
const Durum = preload("res://oyun/durum.gd")
const DENEMELER: Array = [[]]


func _init() -> void:
	for taksitler: Array in DENEMELER:
		print("taksitler: ", taksitler if taksitler else "varsayılan")
		for bot: Array in [["rastgele", 500], ["planli", 150], ["tasiyan", 40]]:
			var son: Dictionary = {}
			var gunler: Dictionary = {}
			var artan: int = 0
			for t in bot[1]:
				var d := Durum.new()
				d.rng.seed = t
				if taksitler:
					d.taksitler.assign(taksitler)
				var r: String = _oyna(d, bot[0])
				son[r] = son.get(r, 0) + 1
				if r != "kazandin":
					gunler[d.gun] = gunler.get(d.gun, 0) + 1
				else:
					artan += d.para
			gunler.sort()
			print("  %s: %%%d kazandı, sonuçlar %s, kaybettiği günler %s, kazananın parası %d" % [bot[0],
				100 * son.get("kazandin", 0) / bot[1], son, gunler, artan / maxi(1, son.get("kazandin", 0))])
	quit()


func _oyna(d: Durum, bot: String) -> String:
	d.basla()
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
			for x: String in ["luks", "kalkan", "duvar", "temel"]:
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
