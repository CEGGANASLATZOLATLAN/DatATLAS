# Normalizasyon notları

Sunumda ve raporda anlatırken kullanılacak maddeler. Metni sen yaz.

## Başlangıç noktası (normalize edilmemiş)

- Kaynak veriler tek düz tablo: İBB CSV'sinde her satırda tarih, saat, hat adı, istasyon adı, ilçe, kart tipi, yolcu
- Sorunlar:
  - İlçe ve hat bilgisi milyonlarca satırda tekrar ediyor
  - Aynı istasyon adı farklı hatlarda farklı yerleri gösterebiliyor (YENIMAHALLE: Marmaray, M7, T4)
  - NYC'de bir satırdaki istasyon adı birden fazla hat içeriyor: "Times Sq-42 St (N,Q,R,W,S,1,2,3,7)" → atomik değil

## 1NF

- NYC istasyon adındaki hat listesi parçalandı → `istasyon_hat` köprü tablosu
- Her hücre tek değer, her tablonun birincil anahtarı var

## 2NF

- `saatlik_yolculuk` anahtarı: (tarih, saat, istasyon_id, kart_tipi_id)
- İstasyon adı, ilçe, koordinat sadece `istasyon_id`'ye bağlı → kısmi bağımlılık → `istasyon` tablosuna taşındı
- Hava durumu sadece (şehir, tarih, saat)'e bağlı, istasyona değil → ayrı `hava_durumu` tablosu

## 3NF

- İlçe adı → şehir bağımlılığı → `bolge` tablosu
- Ulaşım türü adı → `ulasim_turu` tablosu
- Kart tipi şehre özgü (İBB: TAM/INDIRIMLI, NYC: fare class) → `kart_tipi (sehir_id, kod)`

## Bilinçli tasarım kararları (soru gelirse)

- `istasyon.sehir_id` aslında `bolge` üzerinden türetilebilir
  - Neden tutuldu: şehir bazlı yetkilendirme (RLS) ve `UNIQUE(sehir_id, kaynak_kod)`
  - Tutarlılık nasıl korunuyor: bileşik yabancı anahtar `(bolge_id, sehir_id) → bolge(bolge_id, sehir_id)` → istasyon başka şehrin ilçesine bağlanamaz
- `saatlik_yolculuk` aylık bölümlü (partition) → birincil anahtar bölümleme kolonunu (tarih) içermek zorunda
- `od_akis` sadece SF'de var (BART biniş–iniş verisi); diğer şehirlerde kaynak veri yok
- İstanbul otobüs verisi alınmadı: istasyon değil hat bazında, modele uymuyor

## Veri bütünlüğü stratejisi

- Vekil anahtarlar (IDENTITY) + doğal anahtarlarda UNIQUE (`sehir.kod`, `istasyon(sehir_id, kaynak_kod)`)
- Tüm ilişkiler isimli FOREIGN KEY ile (`fk_...`)
- Alan doğrulama CHECK ile (`ck_...`): saat 0–23, yolcu ≥ 0, koordinat aralıkları, e-posta formatı, rol listesi
- Koşullu kural: `sehir_yetkilisi` rolündeki kullanıcının şehri boş olamaz
- ETL iki aşamalı: `stg` şeması (ham) → `atlas.sp_veri_yukle()` (doğrulama + dönüşüm) → `atlas`
- `ON CONFLICT` ile tekrar çalıştırılabilir yükleme (idempotent), `yukleme_log` ile denetim izi
