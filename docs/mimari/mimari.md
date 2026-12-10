# DatATLAS 6 katmanlı SOA mimarisi

Katman adları standart SOA referans modelinden alındı; derste işlenen tanımla karşılaştırıp gerekirse adları uyarla.

```mermaid
flowchart TB
    subgraph K1["1 · Sunum katmanı"]
        VUE["Vue dashboard<br/>frontend/"]
        PM["Postman koleksiyonu<br/>docs/postman/"]
    end

    subgraph K2["2 · İş süreci (orkestrasyon) katmanı"]
        TS["tahminSureci<br/>istasyon + hava + tatil → gRPC"]
        RS["raporSureci<br/>yetki kontrolü → SOAP"]
    end

    subgraph K3["3 · Servis katmanı"]
        REST["REST API · Node/Express<br/>:3000/api · JWT"]
        SOAP["SOAP RaporServisi<br/>:8001/rapor?wsdl"]
        GRPC["gRPC TahminServisi<br/>:50051 · proto/tahmin.proto"]
    end

    subgraph K4["4 · Servis bileşenleri katmanı"]
        BIL["gateway/src/bilesenler<br/>şehir, istasyon sorguları"]
        MET["soap-rapor/metrikler.js<br/>karşılaştırma metrikleri"]
        ML["grpc-tahmin/sunucu.py<br/>HistGradientBoosting modeli"]
    end

    subgraph K5["5 · Entegrasyon katmanı"]
        DBA["ortak/db.js<br/>RLS bağlamı: app.rol, app.sehir_id"]
        SC["soapIstemci.js"]
        GC["grpcIstemci.js"]
        OM["openMeteo.js<br/>10 dk önbellek"]
    end

    subgraph K6["6 · Operasyonel sistemler / veri katmanı"]
        PG[("PostgreSQL 18<br/>atlas şeması · RLS · MV")]
        OMAPI(["Open-Meteo API"])
        MODEL[["model/tahmin_modeli.joblib"]]
    end

    VUE --> REST
    PM --> REST
    PM --> SOAP
    REST --> TS
    REST --> RS
    REST --> BIL
    TS --> BIL
    TS --> GC
    TS --> OM
    RS --> SC
    SC --> SOAP
    GC --> GRPC
    SOAP --> MET
    GRPC --> ML
    BIL --> DBA
    MET --> DBA
    DBA --> PG
    OM --> OMAPI
    ML --> MODEL
```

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
