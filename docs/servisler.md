# Servisleri çalıştırma

Üç servis ayrı terminallerde çalışır. Hepsi DatATLAS klasöründen başlatılır.

## Bir kerelik kurulum

```bash
bash db/kur.sh 06 07
pip3 install -r services/grpc-tahmin/requirements.txt
cd services && npm install && cd ..
python3 services/grpc-tahmin/egit.py
```

`egit.py` modeli `services/grpc-tahmin/model/` altına kaydeder (1–2 dk).

## Çalıştırma

| Terminal | Komut | Adres |
|---|---|---|
| 1 | `python3 services/grpc-tahmin/sunucu.py` | localhost:50051 |
| 2 | `cd services && npm run soap` | http://localhost:8001/rapor?wsdl |
| 3 | `cd services && npm run gateway` | http://localhost:3000/api |

Kontrol: `curl localhost:3000/api/saglik`

## REST uç noktaları

| Yöntem | Yol | Rol | Açıklama |
|---|---|---|---|
| GET | /api/saglik | herkes | veritabanı, gRPC, SOAP durumu |
| POST | /api/giris | herkes | `{eposta, sifre}` → JWT |
| GET | /api/ben | giriş | token içeriği |
| GET | /api/sehirler | giriş | görebildiğin şehirler |
| GET | /api/sehirler/:kod/saatlik-profil?gun_tipi= | giriş | hafta_ici / hafta_sonu |
| GET | /api/sehirler/:kod/haftalik-ritim | giriş | |
| GET | /api/sehirler/:kod/istasyonlar | giriş | |
| GET | /api/sehirler/:kod/hava | giriş | Open-Meteo, güncel + 48 saat |
| GET | /api/istasyonlar/:id | giriş | zirve saatleri + günlük seri |
| GET | /api/anomaliler | giriş | |
| POST | /api/tahmin | giriş | `{istasyon_id, tarih, saat?}` → gRPC |
| GET | /api/model | giriş | gRPC ModelBilgisi |
| GET | /api/rapor/ozet/:kod | giriş | SOAP SehirOzeti |
| GET | /api/rapor/karsilastir?sehir1&sehir2&metrik | admin, analist | SOAP SehirKarsilastir |
| GET | /api/kullanicilar | admin, analist | maskeli kullanıcı listesi |

Metrikler: `gunluk_ortalama`, `gece_endeksi`, `hafta_sonu_orani`, `sabah_zirve_saati`, `aksam_zirve_saati`, `yagmur_etkisi`

## Demo kullanıcılar

| E-posta | Şifre | Rol |
|---|---|---|
| cagan.simsek@datatlas.dev | demo_admin_123 | admin |
| cinar.mizrak@datatlas.dev | demo_analist_123 | analist |
| harun.aydemir@datatlas.dev | demo_ist_123 | şehir yetkilisi (İstanbul) |
| ibrahim.erarslan@datatlas.dev | demo_nyc_123 | şehir yetkilisi (NYC) |

## Tahmin modeli

- Model: HistGradientBoostingRegressor, hedef "yolcu / tipik yolcu" oranı
- Özellikler: şehir, saat, haftanın günü, hafta sonu, özel gün, sıcaklık, yağış, istasyonun tipik saatlik yolcusu, istasyonun günlük ortalaması
- Eğitim: Ocak–Mayıs 2024, test: Haziran 2024
- Sonuçlar `services/grpc-tahmin/model/model_bilgi.json` dosyasına ve `GET /api/model` cevabına yazılır

## Arayüz (Vue dashboard)

Üç servis (gRPC, SOAP, gateway) çalışırken yeni bir terminalde:

```bash
cd frontend
npm install
npm run dev
```

Harita zemini için CARTO anahtarı (ücretsiz, hesap gerekmiyor: https://carto.com/basemaps/apikey) `frontend/.env` dosyasına yazılır, bu dosya repoya girmez:

```
VITE_CARTO_ANAHTAR=anahtar_buraya
```

Anahtar yoksa harita OpenStreetMap zeminiyle açılır. Anahtarı ekledikten sonra `npm run dev` yeniden başlatılmalı.

Tarayıcıda http://localhost:5173 açılır. `/api` istekleri Vite üzerinden gateway'e (3000) yönlenir.

| Sekme | Kaynak | Görünür rol |
|---|---|---|
| Genel bakış | /sehirler, /saatlik-profil, /haftalik-ritim, /hava (Open-Meteo), /anomaliler | hepsi |
| Şehir detayı | /istasyonlar, /istasyonlar/:id (fn_zirve_saati, mv_istasyon_gunluk), Leaflet harita | hepsi |
| Tahmin | POST /tahmin → gRPC TahminServisi, /model | hepsi |
| Karşılaştır | /rapor/karsilastir, /rapor/ozet → SOAP RaporServisi | admin, analist |

Şehir yetkilisi ile girişte sadece kendi şehri görünür (RLS). İstanbul istasyonlarının koordinatı olmadığı için haritada nokta çıkmaz, liste kullanılır.
