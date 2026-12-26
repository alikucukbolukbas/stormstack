extends SceneTree
## Dengeyi ölçer. Çalıştırma: godot --headless --path . -s res://prototip/denge_botu.gd
## Rastgele bot: parçaları gelişigüzel koyar. Tedbirli bot: tek katlı, zeminde kalır.
## Planlı bot: o gecenin bütün hamlelerini dener.

const Yuk = preload("res://prototip/yuk_hesabi.gd")
const Durum = preload("res://prototip/oyun_durumu.gd")
const AYARLAR: Array = [[3, 2, [5, 15, 25]]]


func _init() -> void:
	for a: Array in AYARLAR:
		var satir: String = "ruzgar %d+%d taksit %s |" % [a[0], a[1], a[2]]
		for bot: Array in [["rastgele", 2000], ["tedbirli", 2000], ["planli", 60]]:
			var son: Dictionary = {}
			for t in bot[1]:
				var d := Durum.new()
				d.rng.seed = t
				d.ilk_ruzgar = a[0]
				d.ruzgar_artisi = a[1]
				d.taksitler.assign(a[2])
				var r: String = _oyna(d, bot[0])
				son[r] = son.get(r, 0) + 1
			satir += "  %s kazanma %%%d (kayıplar: odasız %%%d, borç %%%d)" % [bot[0],
				100 * son.get("kazandin", 0) / bot[1], 100 * son.get("odasiz", 0) / bot[1], 100 * son.get("borc", 0) / bot[1]]
		print(satir)
	quit()


func _oyna(d: Durum, bot: String) -> String:
	d.basla()
	while true:
		match bot:
			"rastgele":
				for i in 3:
					d.yerlestir(i, d.rng.randi() % 6)
			"tedbirli":
				for i in 3:
					for s in 6:
						if d.sutunlar[s].is_empty() and d.yerlestir(i, s):
							break
			"planli":
				_planla(d)
		_gece(d.sutunlar, d.ruzgar_yonu, d.ruzgar_gucu)
		var r: String = d.sabah()
		if r != "devam":
			return r
	return ""


func _gece(b: Array, yon: int, guc: int) -> void:
	while true:
		var y: Vector2i = Yuk.siradaki_kirik(b, yon, guc)
		if y.x < 0:
			return
		Yuk.kir(b, y)


func _planla(d: Durum) -> void:
	var en_iyi: float = -INF
	var plan: Array = []
	for sira: Array in [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]:
		for kod in 343:
			var hamle: Array = [kod % 7, (kod / 7) % 7, kod / 49]
			var b: Array = d.sutunlar.duplicate(true)
			var para: int = d.para
			var olur: bool = true
			for j in 3:
				if hamle[j] == 6:
					continue
				var p: Resource = d.teklif[sira[j]]
				para -= p.fiyat
				if para < 0:
					olur = false
					break
				b[hamle[j]].append(p)
			if not olur:
				continue
			_gece(b, d.ruzgar_yonu, d.ruzgar_gucu)
			var kira: int = 0
			var deger: float = 0.0
			for s: Array in b:
				for p: Resource in s:
					kira += p.kira
					deger += p.fiyat * 1.2 + p.kira
			if para + kira < d.taksit():
				deger -= 1000
			deger += para + kira
			# Ters yönden esecek yarının rüzgârına da bak.
			_gece(b, -d.ruzgar_yonu, d.ruzgar_gucu + d.ruzgar_artisi)
			for s: Array in b:
				for p: Resource in s:
					deger += p.kira * 2
			if deger > en_iyi:
				en_iyi = deger
				plan = []
				for j in 3:
					plan.append([sira[j], hamle[j]])
	for h: Array in plan:
		if h[1] < 6:
			d.yerlestir(h[0], h[1])
