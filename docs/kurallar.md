# Stormstack: kurallar

- Izgara 6 sütun x 10 kat. Harita: 5 bölge, 30 bölüm, her biri 3-7 gece. Klasik mod: 10 gece, başlangıç parası 100.
- Her gün 3 parça gelir. Yenileme 5 paradır, aynı gün her seferinde 5 artar.
- Binadaki parça sürüklenerek taşınır ya da satılır. Aldığın gün taşıma bedava, satış tam fiyat. Sonraki günlerde taşıma 5 para, satış liste fiyatının yarısı. Alınan parçanın üstündekiler bir kat iner.
- Yük = kendi ağırlığı + üstündekiler + afet yükü. Kapasitesini aşan parça üstündekilerle yıkılır, sonra yük yeniden hesaplanır.
- Sabah kiralar gelir, taksit ödenir, 3 güçlendirmeden biri seçilir.
- Taksit ödenemezse ya da kira getiren yer kalmazsa oyun biter.

## Afetler

| Afet | Etkisi | Gücü |
| --- | --- | --- |
| Fırtına | Her katta ilk çarptığı parçaya güç + kat - 1. Katta perde varsa yarısı | 3 + gün x 0,4 |
| Deprem | Her sütunun zemin katına güç + sütundaki kat sayısı - 1. Sütunda perde varsa yarısı | 1 + gün / 2 |
| Kar | Sütunun bütün katlarına güç kadar yük. Tepede çatı varsa yarısı | bölüme göre |
| Sel | Alt iki katın kapasitesi güç kadar düşer | 2 + gün / 3 |

1, 2, 5 ve 10. geceler fırtına (5 ve 10 büyük: +2), 3 sel, 4 deprem, kalanlar rastgele.

## Parçalar

| Parça | Fiyat | Ağırlık | Kapasite | Kira | İlk gün |
| --- | --- | --- | --- | --- | --- |
| Kolon | 10 | 1 | 8 | - | 1 |
| Daire | 20 | 2 | 6 | 8 | 1 |
| Perde | 25 | 2 | 12 | - | 1 |
| Dükkân | 30 | 3 | 9 | zeminde 14, üstte 5 | 3 |
| Bahçe | 15 | 1 | 5 | kira getiren komşu başına 4 | 3 |
| Çelik | 22 | 1 | 15 | - | 4 |
| Teras Kat | 28 | 2 | 5 | 4, üstüne çıkılan her kat için +3 | 4 |

Parça değerleri `oyun/parcalar/*.tres`, taksitler ve olaylar `oyun/durum.gd`, yük kuralları `oyun/hesap.gd` içindedir.

Görsel efektler `oyun/sahne.gd` ve `oyun/golge/`, akış ve süreler `oyun/oyun.gd` (`_geceyi_oyna`) içindedir.

## Dosyalar

- `oyun/oyun.tscn`: oyunun tamamı (stüdyo açılışı, ana menü, oyun). `oyun/pencereler.gd`: ayarlar, duraklatma, yardım.
- `oyun/ayar.gd`: kalıcı ayarlar. Ses kanalları `Music` ve `SFX`, Maaack şablonuyla aynı.
- Kayıt: `user://stormstack_oyun.cfg`, her gündüz değişikliğinde yazılır, oyun bitince silinir.
- `oyun/studyo_acilis.gd`: Tilechemy'deki Simurg Studio açılışının dikey uyarlaması.
- `oyun/simge/`: `simge_512` proje simgesi, `simge_192` Android ana simge, `on_432` ve `arka_432` Android uyarlanır simge.
- `oyun/kurulum.gd`: proje ayarlarını bir kez düzenler (ad, simge, dikey ekran, ana sahne).

## Diller

- Oyun Türkçe ve İngilizce. İlk açılışta cihazın dili seçilir, Ayarlar'dan değişir, `user://stormstack_ayar.cfg` içinde saklanır.
- Kodda yazılar Türkçe durur, karşılıkları `oyun/dil/en.gd` içindedir. Yeni bir yazı ekleyince oraya da ekle.
- İçinde sayı ya da ad olan yazılar `Dil.c("Gece %d/%d") % [...]` biçiminde yazılır. Düz yazıları `F.yaz` kendisi çevirir.
- Yeni dil: `en.gd` dosyasını kopyala, çevir, `oyun/dil.gd` içindeki `DILLER` listesine bir satır ekle. Ayarlardaki düğme kendiliğinden gelir. Baloo 2 yazı tipi Latin alfabesini destekler, Rusça gibi diller için yeni yazı tipi gerekir.
- `testler.gd` eksik çeviriyi ve bozuk `%d` işaretini yakalar.

## Harita

- Bölümler `oyun/bolumler.gd` içinde: afetler, parçalar, arsa şekli, kat sınırı, hazır bina, taksitler ve yıldız hedefleri.
- Yeni bölüm eklemek için `BOLUMLER` ve `DENGE` listelerine birer satır ekle, sonra `testler.gd` ve `bolum_botu.gd` çalıştır.
- Yıldızlar: bölümü bitir, yeterli kiralık yer bırak, az parça kaybet. İlerleme `user://stormstack_ilerleme.cfg`.
- Harita çizimi `oyun/harita.gd`, bölge manzaraları `oyun/arka_plan.gd`.
- Yeni parçalar: Çatı (12 para, kapasite 4, karı yarılar, altındaki yer kiralıksa +3), Kaya (taşınmaz, yıkılmaz).
