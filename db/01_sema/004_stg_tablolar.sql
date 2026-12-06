CREATE TABLE stg.istasyon (
    sehir_kod     VARCHAR(3),
    istasyon_kod  VARCHAR(120),
    istasyon_ad   VARCHAR(150),
    bolge         VARCHAR(80),
    ulasim_turu   VARCHAR(40),
    lat           DOUBLE PRECISION,
    lon           DOUBLE PRECISION
);

CREATE TABLE stg.istasyon_hat (
    sehir_kod     VARCHAR(3),
    istasyon_kod  VARCHAR(120),
    hat_kod       VARCHAR(40)
);

CREATE UNLOGGED TABLE stg.yolculuk (
    sehir_kod     VARCHAR(3),
    tarih         DATE,
    saat          INTEGER,
    istasyon_kod  VARCHAR(120),
    kart_tipi     VARCHAR(60),
    yolcu         BIGINT
);

CREATE UNLOGGED TABLE stg.od_akis (
    tarih      DATE,
    saat       INTEGER,
    cikis_kod  VARCHAR(10),
    varis_kod  VARCHAR(10),
    yolcu      INTEGER
);

CREATE TABLE stg.hava (
    sehir_kod   VARCHAR(3),
    tarih       DATE,
    saat        INTEGER,
    sicaklik_c  DOUBLE PRECISION,
    yagis_mm    DOUBLE PRECISION,
    yagmur_mm   DOUBLE PRECISION,
    kar_cm      DOUBLE PRECISION,
    ruzgar_kmh  DOUBLE PRECISION,
    hava_kodu   INTEGER
);
