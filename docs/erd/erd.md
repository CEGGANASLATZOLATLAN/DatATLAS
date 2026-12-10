# DatATLAS ERD

```mermaid
erDiagram
    SEHIR ||--o{ BOLGE : "içerir"
    SEHIR ||--o{ HAT : "işletir"
    SEHIR ||--o{ ISTASYON : "barındırır"
    SEHIR ||--o{ KART_TIPI : "tanımlar"
    SEHIR ||--o{ HAVA_DURUMU : "ölçülür"
    SEHIR ||--o{ OZEL_GUN : "yaşar"
    SEHIR |o--o{ KULLANICI : "yetkilendirir"
    BOLGE ||--o{ ISTASYON : "konumlanır"
    ULASIM_TURU ||--o{ ISTASYON : "sınıflar"
    ISTASYON ||--o{ ISTASYON_HAT : ""
    HAT ||--o{ ISTASYON_HAT : ""
    ISTASYON ||--o{ SAATLIK_YOLCULUK : "kaydeder"
    KART_TIPI ||--o{ SAATLIK_YOLCULUK : "ayrıştırır"
    ISTASYON ||--o{ OD_AKIS : "çıkış"
    ISTASYON ||--o{ OD_AKIS : "varış"

    SEHIR {
        smallint sehir_id PK
        varchar kod UK
        varchar ad
        varchar ulke
        varchar saat_dilimi
        numeric lat
        numeric lon
    }
    BOLGE {
        int bolge_id PK
        smallint sehir_id FK
        varchar ad
    }
    ULASIM_TURU {
        smallint ulasim_turu_id PK
        varchar kod UK
        varchar ad
    }
    HAT {
        int hat_id PK
        smallint sehir_id FK
        varchar kod
    }
    ISTASYON {
        int istasyon_id PK
        smallint sehir_id FK
        int bolge_id FK
        smallint ulasim_turu_id FK
        varchar kaynak_kod
        varchar ad
        numeric lat
        numeric lon
    }
    ISTASYON_HAT {
        int istasyon_id PK,FK
        int hat_id PK,FK
    }
    KART_TIPI {
        smallint kart_tipi_id PK
        smallint sehir_id FK
        varchar kod
    }
    SAATLIK_YOLCULUK {
        date tarih PK
        smallint saat PK
        int istasyon_id PK,FK
        smallint kart_tipi_id PK,FK
        int yolcu
    }
    OD_AKIS {
        date tarih PK
        smallint saat PK
        int cikis_istasyon_id PK,FK
        int varis_istasyon_id PK,FK
        int yolcu
    }
    HAVA_DURUMU {
        smallint sehir_id PK,FK
        date tarih PK
        smallint saat PK
        numeric sicaklik_c
        numeric yagis_mm
        numeric yagmur_mm
        numeric kar_cm
        numeric ruzgar_kmh
        smallint hava_kodu
    }
    OZEL_GUN {
        int ozel_gun_id PK
        smallint sehir_id FK
        date tarih
        varchar ad
        varchar tur
    }
    KULLANICI {
        int kullanici_id PK
        varchar ad_soyad
        varchar eposta UK
        varchar telefon
        varchar sifre_hash
        varchar rol
        smallint sehir_id FK
        boolean aktif
        timestamptz olusturma_zamani
    }
    YUKLEME_LOG {
        int log_id PK
        timestamptz zaman
        varchar tablo
        bigint satir
        int sure_ms
    }
```

## Tablolar

| Tablo | Tür | Satır (Oca–Haz 2024) |
|---|---|---|
| sehir | referans | 3 |
| bolge | referans | 46 |
| ulasim_turu | referans | 6 |
| hat | referans | 95 |
| istasyon | referans | 967 |
| istasyon_hat | köprü (N:M) | 1.241 |
| kart_tipi | referans | 21 |
| saatlik_yolculuk | olgu, aylık bölümlü | 19.617.114 |
| od_akis | olgu | 4.389.730 |
| hava_durumu | olgu | 13.104 |
| ozel_gun | referans | 23 |
| kullanici | uygulama | — |
| yukleme_log | denetim | — |

## Kısıtlar

| Tür | Adet |
|---|---|
| PRIMARY KEY | 14 |
| FOREIGN KEY | 16 |
| UNIQUE | 9 |
| CHECK | 19 |
| NOT NULL | 59 |
| DEFAULT | 4 |

Sayılar `pg_constraint` kataloğundan, `atlas` şeması için, partition alt tabloları hariç sayıldı. 13 tablonun kısıtları `db/02_kisitlar` içinde; buna güvenlik katmanındaki `yetki_sehir` tablosunun 1 PK, 1 FK ve 2 NOT NULL kısıtı ekleniyor. DEFAULT değerler katalogda kısıt olarak tutulmadığı için ayrıca sayıldı.
