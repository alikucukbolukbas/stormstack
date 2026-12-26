extends Resource
## Bir yapı parçasının değerleri. Dengeyi parcalar/ klasöründeki .tres dosyalarından ayarla.

@export var ad: String = ""
@export var fiyat: int = 10
@export var agirlik: int = 1
@export var kapasite: int = 8
@export var kira: int = 0
## Doğruysa bulunduğu kattaki rüzgâr yükünü yarıya indirir.
@export var ruzgar_keser: bool = false
@export var renk: Color = Color.WHITE
## Dükkânda çıkma ağırlığı. Büyüdükçe daha sık gelir.
@export var sans: float = 1.0
