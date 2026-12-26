extends Resource
## Bir yapı parçasının değerleri. Dengeyi parcalar/ klasöründeki .tres dosyalarından ayarla.

@export var id: String = ""
@export var ad: String = ""
@export var fiyat: int = 10
@export var agirlik: int = 1
@export var kapasite: int = 8
@export var kira: int = 0
@export var aciklama: String = ""
@export var renk: Color = Color.WHITE
## Dükkânda çıkma ağırlığı.
@export var sans: float = 1.0
## Bu günden itibaren dükkânda çıkar.
@export var ilk_gun: int = 1

# --- Binaya konan kopyaya ait bilgiler (dosyada saklanmaz) ---
## Bugün konduysa taşımak bedava, satış tam fiyattır.
var yeni: bool = false
var odenen: int = 0
## Renk ve pencere çeşitliliği. Parça taşınınca da aynı kalır.
var tohum: int = 0
## Animasyon: olması gereken yerin kaç piksel üstünde ve düşüş hızı.
var yukarida: float = 0.0
var dusme_hizi: float = 0.0
var ezilme: float = 0.0
