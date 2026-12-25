# DatATLAS

İstanbul, New York ve San Francisco'nun raylı sistem yolculuk verisini tek veritabanında topladık, üstüne servis ve arayüz yazdık.

YZM 3101 Veritabanı Yönetim Sistemleri ve YZM 3219 Servis Odaklı Mimari derslerinin ortak projesi. Manisa Celal Bayar Üniversitesi, Hasan Ferdi Turgutlu Teknoloji Fakültesi, 2026.

## Proje hakkında

Ocak–Haziran 2024, saatlik veri.

| Şehir | İstasyon | Günlük ortalama yolculuk |
|---|---|---|
| İstanbul | 489 | 3.157.474 |
| New York | 428 | 3.253.769 |
| San Francisco | 50 | 138.988 |

Üç şehrin verisi farklı formatlardaydı, hepsini istasyon × gün × saat × kart tipi → yolcu formatına çevirdik. Yaklaşık 19,6 milyon yolculuk satırı var, SF için ayrıca 4,4 milyon biniş–iniş satırı. Hava verisi Open-Meteo'dan.

## Mimari

![DatATLAS mimarisi](docs/mimari/mimari.png)

Katmanlar: sunum, iş süreci, servis, servis bileşenleri, entegrasyon, operasyonel sistemler. Arayüz sadece gateway'e istek atıyor, SOAP, gRPC ve Open-Meteo'ya gateway gidiyor. Ayrıntı: [docs/mimari/mimari.md](docs/mimari/mimari.md)

## Klasör yapısı

```
DatATLAS/
├── veri/          ham ve işlenmiş veri (repoya girmiyor)
├── etl/           veriyi ortak formata çevirip yükleyen scriptler
├── db/            şema, kısıtlar, view, fonksiyon, procedure, güvenlik, performans
├── docs/          ERD, mimari, Postman koleksiyonu, ekran görüntüleri
├── proto/         gRPC sözleşmesi (tahmin.proto)
├── services/      gateway (REST), soap-rapor (SOAP), grpc-tahmin (gRPC)
├── frontend/      Vue arayüzü
├── sunum/         ders sunumları
├── baslat.sh      her şeyi tek komutla açar
└── durdur.sh      her şeyi kapatır
```

## Veritabanı

### ERD

14 tablo. `sehir` → `bolge` → `istasyon`, merkezde aylara bölünmüş `saatlik_yolculuk`. Diyagram: [docs/erd/erd.md](docs/erd/erd.md), normalizasyon: [docs/erd/normalizasyon_notlari.md](docs/erd/normalizasyon_notlari.md)

Kısıtların hepsi isimli:

| PK | FK | UNIQUE | CHECK | NOT NULL | DEFAULT |
|---|---|---|---|---|---|
| 14 | 16 | 9 | 19 | 59 | 4 |

### Nesneler

| Tür | İsim | Açıklama |
|---|---|---|
| View | `v_saatlik_profil` | şehrin gün içindeki yolculuk dağılımı |
| View | `v_haftalik_ritim` | haftanın günlerine göre yolculuk |
| View | `v_zirve_saatleri` | sabah ve akşam zirve saatleri |
| View | `v_gece_endeksi` | gece yolculuğunun payı |
| View | `v_hava_etkisi` | yağmurlu ve kuru günlerin farkı |
| View | `v_kullanici_maskeli` | e-posta ve telefonu maskeli kullanıcı listesi |
| Materialized view | `mv_istasyon_gunluk` | istasyon başına günlük toplam |
| Materialized view | `mv_sehir_saatlik` | şehir başına saatlik toplam |
| Fonksiyon | `fn_gece_endeksi` | bir şehrin gece endeksi |
| Fonksiyon | `fn_zirve_saati` | bir istasyonun zirve saati |
| Fonksiyon | `fn_yetkili_sehirler` | kullanıcının görebildiği şehirler |
| Fonksiyon | `fn_maskele_eposta` | e-postayı maskeler |
| Fonksiyon | `fn_maskele_telefon` | telefonu maskeler |
| Procedure | `sp_veri_yukle` | stg şemasından atlas'a doğrulayarak aktarır |
| Procedure | `sp_anomali_isaretle` | haftanın aynı gününden çok sapan günleri işaretler |
| Procedure | `sp_mv_yenile` | materialized view'ları yeniler |

Özet: [docs/db_nesneleri.md](docs/db_nesneleri.md)

### Yetkilendirme ve maskeleme

| Rol | Ne görüyor |
|---|---|
| Admin | her şeyi açık görüyor |
| Analist | üç şehri görüyor, kullanıcıların e-posta ve telefonunu maskeli görüyor |
| Şehir sorumlusu | Row-Level Security sayesinde sadece kendi şehrini görüyor |

Gateway veritabanına tek kullanıcıyla bağlanıp her istekte kullanıcının rolünü ve şehrini oturuma yazıyor, satırları RLS süzüyor.

### Performans

`EXPLAIN ANALYZE` ile ölçüldü:

| Yöntem | Önce | Sonra | Kazanç |
|---|---|---|---|
| Partition pruning | 310 ms | 95 ms | 3,3 kat |
| Index | 736 ms | 54 ms | 13,6 kat |
| Materialized view | 1919 ms | 2,8 ms | yaklaşık 685 kat |

Sorgular: [db/demo/performans_explain.sql](db/demo/performans_explain.sql)

## Servisler

| Servis | Protokol | Port | Ne yapıyor |
|---|---|---|---|
| Gateway | REST, JWT | 3000 | 16 uç nokta |
| Rapor | SOAP, WSDL | 8001 | iki şehri seçilen metrikte karşılaştırıyor |
| Tahmin | gRPC | 50051 | istasyon ve saat için yolcu tahmini |
| Hava | Open-Meteo | dış API | güncel hava ve 48 saatlik tahmin |

Tahmin modeli HistGradientBoosting, Haziran 2024 testinde R² 0,932, MAE 61,5.

Uç noktalar: [docs/servisler.md](docs/servisler.md), Postman koleksiyonu: [docs/postman](docs/postman)

## Veri kaynakları

- [İBB Açık Veri Portalı, Saatlik Toplu Ulaşım Veri Seti](https://data.ibb.gov.tr/dataset/hourly-public-transport-data-set)
- [MTA Subway Hourly Ridership](https://data.ny.gov/d/wujg-7c2s)
- [BART Ridership Reports](https://www.bart.gov/about/reports/ridership)
- [Open-Meteo](https://open-meteo.com)
- İstanbul istasyonlarının koordinatları OpenStreetMap'ten (`etl/ist_koordinat.py`)

## Kurulum

Docker, Node.js ve Python 3 lazım.

1. `.env` dosyasını oluşturup içini doldur:

    ```bash
    cp .env.example .env
    ```

2. Veritabanı ve şema:

    ```bash
    docker compose up -d
    bash db/kur.sh
    ```

3. Veri yükleme (işlenmiş veri `istanbul`, `nycanaliz`, `sfanaliz` klasörlerinden okunuyor):

    ```bash
    pip3 install -r etl/requirements.txt
    python3 etl/ortak_format.py
    python3 etl/hava_cek.py
    python3 etl/pg_yukle.py
    python3 etl/ist_koordinat.py --csvden
    ```

4. Servisler (`egit.py` modeli eğitiyor, 1–2 dk sürüyor):

    ```bash
    pip3 install -r services/grpc-tahmin/requirements.txt
    cd services && npm install && cd ..
    python3 services/grpc-tahmin/egit.py
    ```

5. Arayüz:

    ```bash
    cd frontend && npm install && cd ..
    ```

    Harita için [CARTO anahtarı](https://carto.com/basemaps/apikey) `frontend/.env` dosyasına yazılıyor, yoksa OpenStreetMap açılıyor.

    ```
    VITE_CARTO_ANAHTAR=anahtar_buraya
    ```

## Çalıştırma

```bash
./baslat.sh
./durdur.sh
```

`baslat.sh` veritabanını, servisleri ve siteyi sırayla açıp http://localhost:5173 adresini açıyor. Elle çalıştırma: [CALISTIRMA.txt](CALISTIRMA.txt)

## Demo kullanıcılar

Yerel deneme hesapları:

| E-posta | Şifre | Rol |
|---|---|---|
| cagan.simsek@datatlas.dev | demo_admin_123 | admin |
| cinar.mizrak@datatlas.dev | demo_analist_123 | analist |
| harun.aydemir@datatlas.dev | demo_ist_123 | İstanbul sorumlusu |
| john.cagan@datatlas.dev | demo_nyc_123 | New York sorumlusu |

## Ekip

- Çağan Enes Şimşek
- Çınar Can Mızrak       242804013
- Harun Aydemir          242804002
- İbrahim Ethem Erarslan 

## Bağlantılar

- Trello: https://trello.com/b/hIS0mBiG/datatlas
- Sunumlar: [SOA](sunum/sunum1SoA.key), [Veritabanı](sunum/sunum2VTYS.key)
