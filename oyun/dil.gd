extends RefCounted
## Dil desteği. Oyundaki her yazı Dil.c() üzerinden geçer.
## Yeni dil eklemek için dil/en.gd dosyasını kopyala, çevir ve DILLER listesine ekle.

const DILLER: Dictionary = {
	"tr": ["Türkçe", {}],
	"en": ["English", preload("res://oyun/dil/en.gd").YAZILAR],
}

static var secili: String = "tr"


## Kayıtlı dil yoksa cihazın dili Türkçe ise Türkçe, değilse İngilizce.
static func ayarla(kod: String) -> void:
	if not DILLER.has(kod):
		kod = OS.get_locale_language()
		if not DILLER.has(kod):
			kod = "en"
	secili = kod


## Türkçe yazının seçili dildeki karşılığı. Çeviri yoksa yazının kendisi.
static func c(yazi: String) -> String:
	return DILLER[secili][1].get(yazi, yazi)
