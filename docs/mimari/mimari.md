# DatATLAS 6 katmanlı SOA mimarisi

Katman adları standart SOA referans modelinden alındı; derste işlenen tanımla karşılaştırıp gerekirse adları uyarla.

![DatATLAS 6 katmanlı SOA mimarisi](mimari.png)

Vektörel hâli: [mimari.svg](mimari.svg)

## Katmanlar

| Katman | Görevi | Projede |
|---|---|---|
| 1 · Sunum | kullanıcıyla etkileşim | Vue dashboard, Postman |
| 2 · İş süreci | birden fazla servisi sırayla çağırıp tek sonuç üretmek | `gateway/src/surecler` |
| 3 · Servis | dışarıya açılan sözleşmeler | REST (JSON), SOAP (WSDL), gRPC (proto) |
| 4 · Servis bileşenleri | iş mantığı | `gateway/src/bilesenler`, `soap-rapor/metrikler.js`, `grpc-tahmin/sunucu.py` |
| 5 · Entegrasyon | dış sistemlere bağlanma, protokol çevirisi | `gateway/src/entegrasyon`, `ortak/db.js` |
| 6 · Operasyonel sistemler | veri ve dış kaynaklar | PostgreSQL, Open-Meteo, model dosyası |

Katmanları kesen konular:
- Güvenlik: JWT (gateway) + Row-Level Security (veritabanı). Gateway tek DB kullanıcısıyla (`datatlas_api`) bağlanır, her istekte kullanıcının rolünü ve şehrini `app.rol` / `app.sehir_id` olarak verir; hangi satırın görüneceğine veritabanı karar verir.
- İzleme: `GET /api/saglik` üç servisin durumunu döner; gateway her isteği süresiyle loglar.

## Tahmin akışı (orkestrasyon örneği)

```mermaid
sequenceDiagram
    participant U as Kullanıcı
    participant G as Gateway (REST)
    participant D as PostgreSQL
    participant O as Open-Meteo
    participant T as Tahmin (gRPC)

    U->>G: POST /api/tahmin {istasyon_id, tarih}
    G->>G: JWT doğrula
    G->>D: istasyon + şehir (RLS ile)
    alt tarih veritabanında var
        G->>D: hava_durumu
    else önümüzdeki 15 gün
        G->>O: saatlik hava tahmini
    end
    G->>D: özel gün mü?
    G->>T: GunlukProfil(istasyon, tarih, hava, ozel_gun)
    T-->>G: 24 saatlik tahmin
    G-->>U: JSON
```

## Protokol seçimi

| Protokol | Nerede | Neden |
|---|---|---|
| REST/JSON | gateway ↔ ön yüz | tarayıcı dostu, basit |
| SOAP/WSDL | rapor servisi | resmi sözleşme (WSDL), tip kontrolü, kurumsal raporlama senaryosu |
| gRPC/protobuf | tahmin servisi | Node ↔ Python arası hızlı, tipli ikili iletişim |
