extends RefCounted
## Yük kuralları. Ekrandan bağımsızdır, sadece hesap yapar.
## Bina, 6 sütunluk bir dizidir. Her sütun alttan üste parça listesi tutar.
## yon: 1 = rüzgâr soldan eser, -1 = sağdan eser.

const Parca = preload("res://prototip/parca_verisi.gd")


## Rüzgârın bu katta ilk çarptığı sütun. Katta parça yoksa -1.
static func carpilan_sutun(sutunlar: Array, kat: int, yon: int) -> int:
	var n: int = sutunlar.size()
	for i in n:
		var s: int = i if yon > 0 else n - 1 - i
		if sutunlar[s].size() > kat:
			return s
	return -1


## Bu katta rüzgârın bindirdiği ek yük. Katta perde varsa yarıya iner (yukarı yuvarlanır).
static func ruzgar_yuku(sutunlar: Array, kat: int, guc: int) -> int:
	var ek: int = guc + kat
	for sutun: Array in sutunlar:
		if sutun.size() > kat and sutun[kat].ruzgar_keser:
			return (ek + 1) >> 1
	return ek


## Parçanın kendi ağırlığı + üstündekiler + (rüzgâr çarpıyorsa) rüzgâr yükü.
static func yuk(sutunlar: Array, s: int, kat: int, yon: int, guc: int) -> int:
	var toplam: int = 0
	for k in range(kat, sutunlar[s].size()):
		toplam += sutunlar[s][k].agirlik
	if carpilan_sutun(sutunlar, kat, yon) == s:
		toplam += ruzgar_yuku(sutunlar, kat, guc)
	return toplam


## Sıradaki kırılacak parça: kapasitesini en çok aşan, eşitlikte en alttaki.
## Kırılacak parça yoksa Vector2i(-1, -1). x = sütun, y = kat.
static func siradaki_kirik(sutunlar: Array, yon: int, guc: int) -> Vector2i:
	var sonuc := Vector2i(-1, -1)
	var en_cok: int = 0
	for s in sutunlar.size():
		for kat in sutunlar[s].size():
			var fazla: int = yuk(sutunlar, s, kat, yon, guc) - sutunlar[s][kat].kapasite
			if fazla > en_cok or (fazla == en_cok and fazla > 0 and kat < sonuc.y):
				en_cok = fazla
				sonuc = Vector2i(s, kat)
	return sonuc


## Parçayı ve üstündekileri binadan çıkarır, çıkanları döndürür.
static func kir(sutunlar: Array, yer: Vector2i) -> Array:
	var dusen: Array = sutunlar[yer.x].slice(yer.y)
	sutunlar[yer.x].resize(yer.y)
	return dusen
