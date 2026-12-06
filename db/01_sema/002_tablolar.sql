CREATE TABLE atlas.sehir (
    sehir_id     SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kod          VARCHAR(3)   NOT NULL,
    ad           VARCHAR(50)  NOT NULL,
    ulke         VARCHAR(50)  NOT NULL,
    saat_dilimi  VARCHAR(40)  NOT NULL,
    lat          NUMERIC(8,5) NOT NULL,
    lon          NUMERIC(8,5) NOT NULL
);

CREATE TABLE atlas.bolge (
    bolge_id  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sehir_id  SMALLINT    NOT NULL,
    ad        VARCHAR(80) NOT NULL
);

CREATE TABLE atlas.ulasim_turu (
    ulasim_turu_id  SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kod             VARCHAR(40) NOT NULL,
    ad              VARCHAR(60) NOT NULL
);

CREATE TABLE atlas.hat (
    hat_id    INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sehir_id  SMALLINT    NOT NULL,
    kod       VARCHAR(40) NOT NULL
);

CREATE TABLE atlas.istasyon (
    istasyon_id     INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sehir_id        SMALLINT     NOT NULL,
    bolge_id        INTEGER      NOT NULL,
    ulasim_turu_id  SMALLINT     NOT NULL,
    kaynak_kod      VARCHAR(120) NOT NULL,
    ad              VARCHAR(150) NOT NULL,
    lat             NUMERIC(8,5),
    lon             NUMERIC(8,5)
);

CREATE TABLE atlas.istasyon_hat (
    istasyon_id  INTEGER NOT NULL,
    hat_id       INTEGER NOT NULL,
    PRIMARY KEY (istasyon_id, hat_id)
);

CREATE TABLE atlas.kart_tipi (
    kart_tipi_id  SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sehir_id      SMALLINT    NOT NULL,
    kod           VARCHAR(60) NOT NULL
);

CREATE TABLE atlas.saatlik_yolculuk (
    tarih         DATE     NOT NULL,
    saat          SMALLINT NOT NULL,
    istasyon_id   INTEGER  NOT NULL,
    kart_tipi_id  SMALLINT NOT NULL,
    yolcu         INTEGER  NOT NULL,
    PRIMARY KEY (tarih, saat, istasyon_id, kart_tipi_id)
) PARTITION BY RANGE (tarih);

CREATE TABLE atlas.od_akis (
    tarih              DATE     NOT NULL,
    saat               SMALLINT NOT NULL,
    cikis_istasyon_id  INTEGER  NOT NULL,
    varis_istasyon_id  INTEGER  NOT NULL,
    yolcu              INTEGER  NOT NULL,
    PRIMARY KEY (tarih, saat, cikis_istasyon_id, varis_istasyon_id)
);

CREATE TABLE atlas.hava_durumu (
    sehir_id    SMALLINT NOT NULL,
    tarih       DATE     NOT NULL,
    saat        SMALLINT NOT NULL,
    sicaklik_c  NUMERIC(4,1),
    yagis_mm    NUMERIC(5,1),
    yagmur_mm   NUMERIC(5,1),
    kar_cm      NUMERIC(5,1),
    ruzgar_kmh  NUMERIC(5,1),
    hava_kodu   SMALLINT,
    PRIMARY KEY (sehir_id, tarih, saat)
);

CREATE TABLE atlas.ozel_gun (
    ozel_gun_id  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sehir_id     SMALLINT     NOT NULL,
    tarih        DATE         NOT NULL,
    ad           VARCHAR(120) NOT NULL,
    tur          VARCHAR(20)  NOT NULL
);

CREATE TABLE atlas.kullanici (
    kullanici_id      INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ad_soyad          VARCHAR(100) NOT NULL,
    eposta            VARCHAR(150) NOT NULL,
    telefon           VARCHAR(20),
    sifre_hash        VARCHAR(200) NOT NULL,
    rol               VARCHAR(20)  NOT NULL DEFAULT 'analist',
    sehir_id          SMALLINT,
    aktif             BOOLEAN      NOT NULL DEFAULT true,
    olusturma_zamani  TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE atlas.yukleme_log (
    log_id   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    zaman    TIMESTAMPTZ NOT NULL DEFAULT now(),
    tablo    VARCHAR(60) NOT NULL,
    satir    BIGINT      NOT NULL,
    sure_ms  INTEGER     NOT NULL
);
