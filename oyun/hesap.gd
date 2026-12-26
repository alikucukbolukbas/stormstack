extends RefCounted
## Yük ve kira kuralları. Ekrandan bağımsızdır, sadece hesap yapar.
## bina: 6 sütun, her sütun alttan üste parça listesi.
## olay: {tur: "firtina" | "deprem" | "sel" | "kar", yon: 1 soldan / -1 sağdan, guc: int}
## guc_l: alınan güçlendirmeler {id: kaç kez}


static func _var(bina: Array, s: int, kat: int, id: String) -> bool:
	return s >= 0 and s < bina.size() and kat >= 0 and kat < bina[s].size() and bina[s][kat].id == id


static func carpilan_sutun(bina: Array, kat: int, yon: int) -> int:
	var n: int = bina.size()
	for i in n:
		var s: int = i if yon > 0 else n - 1 - i
		if bina[s].size() > kat:
			return s
	return -1


## Rüzgârın o kattaki ek yükü. Katta perde varsa yarısı.
static func ruzgar_yuku(bina: Array, kat: int, olay: Dictionary, guc_l: Dictionary) -> int:
	var ek: int = maxi(0, olay.guc + kat - 2 * guc_l.get("kalkan", 0))
	for s in bina.size():
		if _var(bina, s, kat, "perde"):
			return (ek + 1) >> 1
	return ek


## Depremin sütunun zemin katına ek yükü. Sütunda perde varsa yarısı.
static func deprem_yuku(bina: Array, s: int, olay: Dictionary, guc_l: Dictionary) -> int:
	var ek: int = maxi(0, olay.guc + bina[s].size() - 1 - 2 * guc_l.get("temel", 0))
	for p: Resource in bina[s]:
		if p.id == "perde":
			return (ek + 1) >> 1
	return ek


## Kar, sütunun tepesine yığılır ve bütün katlara biner. Tepede çatı varsa yarısı.
static func kar_yuku(bina: Array, s: int, olay: Dictionary, guc_l: Dictionary) -> int:
	if bina[s].is_empty():
		return 0
	var ek: int = maxi(0, olay.guc - 2 * guc_l.get("isitma", 0))
	return (ek + 1) >> 1 if bina[s].back().id == "cati" else ek


static func olay_yuku(bina: Array, s: int, kat: int, olay: Dictionary, guc_l: Dictionary) -> int:
	if olay.tur == "firtina" and carpilan_sutun(bina, kat, olay.yon) == s:
		return ruzgar_yuku(bina, kat, olay, guc_l)
	if olay.tur == "deprem" and kat == 0:
		return deprem_yuku(bina, s, olay, guc_l)
	if olay.tur == "kar":
		return kar_yuku(bina, s, olay, guc_l)
	return 0


static func ust_yuk(bina: Array, s: int, kat: int) -> int:
	var t: int = 0
	for k in range(kat + 1, bina[s].size()):
		t += bina[s][k].agirlik
	return t


static func yuk(bina: Array, s: int, kat: int, olay: Dictionary, guc_l: Dictionary) -> int:
	return bina[s][kat].agirlik + ust_yuk(bina, s, kat) + olay_yuku(bina, s, kat, olay, guc_l)


## Sel, alt iki katın kapasitesini düşürür.
static func sel_kaybi(olay: Dictionary, guc_l: Dictionary) -> int:
	return maxi(0, olay.guc - 2 * guc_l.get("temel", 0)) if olay.tur == "sel" else 0


static func kapasite(p: Resource, kat: int, olay: Dictionary, guc_l: Dictionary) -> int:
	var k: int = p.kapasite
	match p.id:
		"kolon": k += 3 * guc_l.get("beton", 0)
		"oda", "teras", "dukkan": k += 2 * guc_l.get("duvar", 0)
		"celik", "perde": k += 4 * guc_l.get("alasim", 0)
	if kat < 2 and p.id != "kaya":
		k -= sel_kaybi(olay, guc_l)
	return maxi(1, k)


## Kapasitesini en çok aşan parça, eşitlikte en alttaki. Yoksa (-1, -1).
static func siradaki_kirik(bina: Array, olay: Dictionary, guc_l: Dictionary) -> Vector2i:
	var sonuc := Vector2i(-1, -1)
	var en_cok: int = 0
	for s in bina.size():
		for kat in bina[s].size():
			var fazla: int = yuk(bina, s, kat, olay, guc_l) - kapasite(bina[s][kat], kat, olay, guc_l)
			if fazla > en_cok or (fazla == en_cok and fazla > 0 and kat < sonuc.y):
				en_cok = fazla
				sonuc = Vector2i(s, kat)
	return sonuc


static func kir(bina: Array, yer: Vector2i) -> Array:
	var dusen: Array = bina[yer.x].slice(yer.y)
	bina[yer.x].resize(yer.y)
	return dusen


static func kira(bina: Array, s: int, kat: int, guc_l: Dictionary) -> int:
	var p: Resource = bina[s][kat]
	match p.id:
		"oda":
			return p.kira + 3 * guc_l.get("luks", 0)
		"dukkan":
			return (14 if kat == 0 else p.kira) + 6 * guc_l.get("carsi", 0)
		"teras":
			return p.kira + 3 * kat
		"cati":
			return 3 if kat > 0 and kat == bina[s].size() - 1 and bina[s][kat - 1].kira > 0 else 0
		"bahce":
			var n: int = 0
			for y: Vector2i in [Vector2i(s - 1, kat), Vector2i(s + 1, kat), Vector2i(s, kat - 1), Vector2i(s, kat + 1)]:
				if y.x >= 0 and y.x < bina.size() and y.y >= 0 and y.y < bina[y.x].size() and bina[y.x][y.y].kira > 0:
					n += 1
			return n * (4 + 2 * guc_l.get("yesil", 0))
	return 0


static func toplam_kira(bina: Array, guc_l: Dictionary) -> int:
	var t: int = 0
	for s in bina.size():
		for kat in bina[s].size():
			t += kira(bina, s, kat, guc_l)
	return t


static func daire_sayisi(bina: Array) -> int:
	var n: int = 0
	for sutun: Array in bina:
		for p: Resource in sutun:
			if p.kira > 0:
				n += 1
	return n
