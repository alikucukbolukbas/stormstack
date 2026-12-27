extends RefCounted
## Haritadaki bölgeler ve bölümler.
## olay yazımı: f fırtına, s sel, d deprem, k kar + güç. Büyük harf büyük afettir (F9).
## arsa: 6 sütun. "1" boş, "0" kapalı, "k" kayalı. kat: izin verilen en çok kat.
## taksit ve hedef sayıları denge botuyla (bolum_botu.gd) ayarlandı.

const Dil = preload("res://oyun/dil.gd")
const BOLGELER: Array = [
	{"ad": "Sahil Kasabası", "afet": "firtina", "renk": Color("2f8fd0"), "yeni": "Fırtına her katta ilk çarptığı parçayı zorlar. Zayıf parçaları arkaya sakla."},
	{"ad": "Nehir Vadisi", "afet": "sel", "renk": Color("3f9e5c"), "yeni": "Sel, alt iki katın gücünü düşürür. Alta sağlam parça koy."},
	{"ad": "Fay Hattı", "afet": "deprem", "renk": Color("c0673a"), "yeni": "Deprem, her sütunun zemin katını zorlar. Yüksek sütun daha çok sallanır."},
	{"ad": "Karlı Doruk", "afet": "kar", "renk": Color("5f86b8"), "yeni": "Kar, sütunun tepesine yığılır ve bütün katlara yük bindirir. Çatı bu yükü yarılar."},
	{"ad": "Metropol", "afet": "firtina", "renk": Color("6a55b0"), "yeni": "Bütün afetler, dar arsalar ve yüksek taksitler. Son sınav!"},
]

const BOLUMLER: Array = [
	# Sahil Kasabası
	{"ad": "İlk Tuğla", "olay": "f2 f2 f3", "parca": "kolon oda", "not": "Bina üç gece dayansın yeter"},
	{"ad": "Rüzgâr Gülü", "olay": "f3 f3 f4 f4", "parca": "kolon oda perde", "not": "Yeni parça: Perde, katındaki rüzgârı yarılar"},
	{"ad": "Dar Sokak", "olay": "f3 f4 f4 f5", "parca": "kolon oda perde", "arsa": "011110", "not": "Yalnızca 4 sütun var"},
	{"ad": "Çarşı Günü", "olay": "f3 f4 f5 f5", "parca": "kolon oda perde dukkan", "not": "Yeni parça: Dükkân, zeminde çok kazandırır"},
	{"ad": "Kayalık", "olay": "f4 f4 f5 f5 f6", "parca": "kolon oda perde dukkan", "arsa": "1k11k1", "not": "Kayalar yıkılmaz, üstüne inşa edebilirsin"},
	{"ad": "Kara Fırtına", "olay": "f3 f4 f5 f5 F7", "parca": "kolon oda perde dukkan", "not": "Son gece büyük fırtına"},
	# Nehir Vadisi
	{"ad": "İlk Taşkın", "olay": "s2 f4 s3 s3", "parca": "kolon oda perde dukkan", "not": "Yeni afet: Sel"},
	{"ad": "Bahçeli Evler", "olay": "f4 s3 s3 f5 s4", "parca": "kolon oda perde dukkan bahce", "not": "Yeni parça: Bahçe, komşu daire başına kazandırır"},
	{"ad": "Köprü Altı", "olay": "s3 f4 s3 f5 s4", "parca": "kolon oda perde dukkan bahce", "kat": 4, "not": "En çok 4 kat çıkabilirsin"},
	{"ad": "Adacıklar", "olay": "s3 s3 f5 s4 f6", "parca": "kolon oda perde dukkan bahce", "arsa": "110011", "not": "Ortadan nehir geçiyor"},
	{"ad": "Eski Değirmen", "olay": "f5 s4 s4 f6 s5", "parca": "kolon oda perde dukkan bahce", "bina": ["", "kolon oda", "perde oda", "", "", ""], "not": "Hazır bir binayı devralıyorsun"},
	{"ad": "Büyük Taşkın", "olay": "s3 f5 s3 f5 s4 S6", "parca": "kolon oda perde dukkan bahce", "not": "Son gece büyük sel"},
	# Fay Hattı
	{"ad": "İlk Sarsıntı", "olay": "d2 f4 d3 d3", "parca": "kolon oda perde dukkan bahce celik", "not": "Yeni afet: Deprem. Yeni parça: Çelik"},
	{"ad": "Manzaralı Kat", "olay": "f4 d3 d3 f5 d4", "parca": "kolon oda perde dukkan bahce celik teras", "not": "Yeni parça: Teras Kat, yükseldikçe kazandırır"},
	{"ad": "Kırık Zemin", "olay": "d3 d3 f6 d4 d4", "parca": "kolon oda perde dukkan bahce celik teras", "arsa": "101101", "not": "İki sütun çatlak, kullanılamaz"},
	{"ad": "Taş Ocağı", "olay": "d3 f6 d4 s4 d5", "parca": "kolon oda perde bahce celik teras", "arsa": "k11k1k", "not": "Kaya üstündeki sütun depremi hissetmez"},
	{"ad": "Kanyon", "olay": "f5 d3 f6 d4 d4", "parca": "kolon oda perde dukkan celik teras", "arsa": "001111", "not": "Dar kanyon, sert rüzgâr"},
	{"ad": "Büyük Sarsıntı", "olay": "d3 f5 d3 s3 d4 D6", "parca": "kolon oda perde dukkan bahce celik teras", "not": "Son gece büyük deprem"},
	# Karlı Doruk
	{"ad": "İlk Kar", "olay": "k2 f5 k2 k3", "parca": "kolon oda perde dukkan bahce celik cati", "not": "Yeni afet: Kar. Yeni parça: Çatı"},
	{"ad": "Dağ Evi", "olay": "k2 k3 f6 k3 k3", "parca": "kolon oda perde bahce celik cati", "kat": 5, "not": "En çok 5 kat çıkabilirsin"},
	{"ad": "Buzlu Kaya", "olay": "f6 k3 s4 k3 k4", "parca": "kolon oda perde dukkan bahce celik cati", "arsa": "kk11kk", "not": "Dört kaya, dört sağlam temel"},
	{"ad": "Çığ Yolu", "olay": "k2 d3 k3 f6 k3", "parca": "kolon oda perde dukkan bahce celik teras cati", "arsa": "111001", "not": "Çığ iki sütunu kapattı"},
	{"ad": "Zirve", "olay": "f5 k3 f6 k3 k4", "parca": "kolon oda perde dukkan bahce celik teras cati", "not": "Zirvede rüzgâr da kar da sert"},
	{"ad": "Beyaz Kıyamet", "olay": "k2 f5 k3 d3 k3 K5", "parca": "kolon oda perde dukkan bahce celik teras cati", "not": "Son gece büyük kar"},
	# Metropol
	{"ad": "Şantiye", "olay": "f5 s3 d3 k3 f6", "parca": "kolon oda perde dukkan bahce celik teras cati", "not": "Her gece başka bir afet"},
	{"ad": "Boş Arsa", "olay": "d3 f5 s3 d4 f6", "parca": "kolon oda perde dukkan bahce celik teras cati", "arsa": "011100", "not": "Yalnızca 3 sütun var"},
	{"ad": "Uçuş Hattı", "olay": "f5 k3 d4 s4 f6 d4", "parca": "kolon oda perde dukkan bahce celik cati", "kat": 4, "not": "En çok 4 kat çıkabilirsin"},
	{"ad": "Miras Apartman", "olay": "d4 s4 f6 k3 d5 f7", "parca": "kolon oda perde dukkan bahce celik teras cati", "bina": ["", "kolon oda oda", "kolon oda", "perde oda", "", ""], "not": "Eski apartmanı ayakta tut"},
	{"ad": "Gökdelen", "olay": "f5 d4 k3 f6 s4 d5", "parca": "kolon oda perde celik teras cati", "arsa": "01k110", "not": "Dükkân ve bahçe yok, yükselmen gerek"},
	{"ad": "Son Fırtına", "olay": "f5 s4 d4 k3 f6 d5 F8", "parca": "kolon oda perde dukkan bahce celik teras cati", "not": "Haritanın son gecesi"},
]
## Her bölüm için [ilk taksit, son taksit, daire hedefi, kayıp hedefi]
const DENGE: Array = [
	[5, 25, 4, 0], [5, 37, 5, 0], [4, 28, 5, 0], [5, 35, 5, 0], [4, 39, 4, 0], [4, 38, 5, 0],
	[8, 52, 6, 0], [7, 54, 6, 0], [8, 58, 5, 0], [7, 46, 4, 1], [7, 54, 5, 4], [5, 28, 6, 2],
	[10, 66, 5, 0], [9, 56, 5, 1], [8, 53, 4, 1], [8, 52, 5, 1], [7, 38, 4, 0], [7, 31, 6, 1],
	[10, 45, 5, 0], [10, 55, 5, 1], [9, 51, 5, 0], [10, 61, 4, 1], [10, 53, 5, 0], [10, 61, 6, 0],
	[12, 57, 5, 3], [12, 53, 3, 2], [12, 69, 6, 2], [13, 86, 6, 9], [11, 40, 3, 3], [12, 67, 6, 4],
]
const TURLER: Dictionary = {"f": "firtina", "s": "sel", "d": "deprem", "k": "kar"}
const BOLGE_BOYU: int = 6
## Bölgeye göre başlangıç parası.
const PARA: Array[int] = [100, 110, 125, 140, 160]


static func sayi() -> int:
	return BOLUMLER.size()


static func bolge(i: int) -> int:
	return i / BOLGE_BOYU


## "2-3" gibi görünen bölüm numarası.
static func no(i: int) -> String:
	return "%d-%d" % [i / BOLGE_BOYU + 1, i % BOLGE_BOYU + 1]


static func buyuk_mu(i: int) -> bool:
	return i % BOLGE_BOYU == BOLGE_BOYU - 1


static func olaylar(i: int) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for o: String in BOLUMLER[i].olay.split(" "):
		r.append({"tur": TURLER[o[0].to_lower()], "yon": 1, "guc": int(o.substr(1)), "buyuk": o[0] != o[0].to_lower()})
	return r


static func gece(i: int) -> int:
	return BOLUMLER[i].olay.count(" ") + 1


static func arsa(i: int) -> String:
	return BOLUMLER[i].get("arsa", "111111")


static func taksitler(i: int) -> Array[int]:
	var d: Array = DENGE[i] if i < DENGE.size() else [5, 40, 3, 1]
	var n: int = gece(i)
	var r: Array[int] = []
	for g in n:
		r.append(roundi(lerpf(d[0], d[1], pow(float(g) / maxi(1, n - 1), 1.15))))
	return r


## Yıldız hedefleri: bitir, en az bu kadar kiralık yer, en çok bu kadar kayıp.
static func hedefler(i: int) -> Array[int]:
	var d: Array = DENGE[i] if i < DENGE.size() else [5, 40, 3, 1]
	return [d[2], d[3]]


static func hedef_yazilari(i: int) -> Array[String]:
	var h: Array[int] = hedefler(i)
	return [Dil.c("%d geceyi tamamla") % gece(i), Dil.c("Sonunda en az %d kiralık yer kalsın") % h[0],
		"Hiç parça kaybetme" if h[1] == 0 else Dil.c("En çok %d parça kaybet") % h[1]]
