ALTER TABLE atlas.sehir
    ADD CONSTRAINT uq_sehir_kod        UNIQUE (kod),
    ADD CONSTRAINT ck_sehir_kod_format CHECK (kod ~ '^[A-Z]{2,3}$'),
    ADD CONSTRAINT ck_sehir_lat        CHECK (lat BETWEEN -90 AND 90),
    ADD CONSTRAINT ck_sehir_lon        CHECK (lon BETWEEN -180 AND 180);

ALTER TABLE atlas.bolge
    ADD CONSTRAINT fk_bolge_sehir    FOREIGN KEY (sehir_id) REFERENCES atlas.sehir (sehir_id),
    ADD CONSTRAINT uq_bolge_sehir_ad UNIQUE (sehir_id, ad),
    ADD CONSTRAINT uq_bolge_id_sehir UNIQUE (bolge_id, sehir_id);

ALTER TABLE atlas.ulasim_turu
    ADD CONSTRAINT uq_ulasim_turu_kod UNIQUE (kod);

ALTER TABLE atlas.hat
    ADD CONSTRAINT fk_hat_sehir     FOREIGN KEY (sehir_id) REFERENCES atlas.sehir (sehir_id),
    ADD CONSTRAINT uq_hat_sehir_kod UNIQUE (sehir_id, kod);

ALTER TABLE atlas.istasyon
    ADD CONSTRAINT fk_istasyon_sehir       FOREIGN KEY (sehir_id) REFERENCES atlas.sehir (sehir_id),
    ADD CONSTRAINT fk_istasyon_bolge       FOREIGN KEY (bolge_id, sehir_id) REFERENCES atlas.bolge (bolge_id, sehir_id),
    ADD CONSTRAINT fk_istasyon_ulasim_turu FOREIGN KEY (ulasim_turu_id) REFERENCES atlas.ulasim_turu (ulasim_turu_id),
    ADD CONSTRAINT uq_istasyon_sehir_kod   UNIQUE (sehir_id, kaynak_kod),
    ADD CONSTRAINT ck_istasyon_lat         CHECK (lat IS NULL OR lat BETWEEN -90 AND 90),
    ADD CONSTRAINT ck_istasyon_lon         CHECK (lon IS NULL OR lon BETWEEN -180 AND 180),
    ADD CONSTRAINT ck_istasyon_koordinat   CHECK ((lat IS NULL) = (lon IS NULL));

ALTER TABLE atlas.istasyon_hat
    ADD CONSTRAINT fk_istasyon_hat_istasyon FOREIGN KEY (istasyon_id) REFERENCES atlas.istasyon (istasyon_id) ON DELETE CASCADE,
    ADD CONSTRAINT fk_istasyon_hat_hat      FOREIGN KEY (hat_id) REFERENCES atlas.hat (hat_id) ON DELETE CASCADE;

ALTER TABLE atlas.kart_tipi
    ADD CONSTRAINT fk_kart_tipi_sehir     FOREIGN KEY (sehir_id) REFERENCES atlas.sehir (sehir_id),
    ADD CONSTRAINT uq_kart_tipi_sehir_kod UNIQUE (sehir_id, kod);

ALTER TABLE atlas.saatlik_yolculuk
    ADD CONSTRAINT fk_yolculuk_istasyon  FOREIGN KEY (istasyon_id) REFERENCES atlas.istasyon (istasyon_id),
    ADD CONSTRAINT fk_yolculuk_kart_tipi FOREIGN KEY (kart_tipi_id) REFERENCES atlas.kart_tipi (kart_tipi_id),
    ADD CONSTRAINT ck_yolculuk_saat      CHECK (saat BETWEEN 0 AND 23),
    ADD CONSTRAINT ck_yolculuk_yolcu     CHECK (yolcu >= 0);

ALTER TABLE atlas.od_akis
    ADD CONSTRAINT fk_od_cikis  FOREIGN KEY (cikis_istasyon_id) REFERENCES atlas.istasyon (istasyon_id),
    ADD CONSTRAINT fk_od_varis  FOREIGN KEY (varis_istasyon_id) REFERENCES atlas.istasyon (istasyon_id),
    ADD CONSTRAINT ck_od_saat   CHECK (saat BETWEEN 0 AND 23),
    ADD CONSTRAINT ck_od_yolcu  CHECK (yolcu >= 0);

ALTER TABLE atlas.hava_durumu
    ADD CONSTRAINT fk_hava_sehir    FOREIGN KEY (sehir_id) REFERENCES atlas.sehir (sehir_id),
    ADD CONSTRAINT ck_hava_saat     CHECK (saat BETWEEN 0 AND 23),
    ADD CONSTRAINT ck_hava_sicaklik CHECK (sicaklik_c BETWEEN -60 AND 60),
    ADD CONSTRAINT ck_hava_yagis    CHECK (yagis_mm >= 0 AND yagmur_mm >= 0 AND kar_cm >= 0),
    ADD CONSTRAINT ck_hava_ruzgar   CHECK (ruzgar_kmh >= 0);

ALTER TABLE atlas.ozel_gun
    ADD CONSTRAINT fk_ozel_gun_sehir FOREIGN KEY (sehir_id) REFERENCES atlas.sehir (sehir_id),
    ADD CONSTRAINT uq_ozel_gun       UNIQUE (sehir_id, tarih, ad),
    ADD CONSTRAINT ck_ozel_gun_tur   CHECK (tur IN ('resmi_tatil', 'dini_bayram', 'arife', 'etkinlik', 'afet', 'anomali'));

ALTER TABLE atlas.kullanici
    ADD CONSTRAINT fk_kullanici_sehir         FOREIGN KEY (sehir_id) REFERENCES atlas.sehir (sehir_id),
    ADD CONSTRAINT uq_kullanici_eposta        UNIQUE (eposta),
    ADD CONSTRAINT ck_kullanici_eposta        CHECK (eposta ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$'),
    ADD CONSTRAINT ck_kullanici_rol           CHECK (rol IN ('admin', 'analist', 'sehir_yetkilisi')),
    ADD CONSTRAINT ck_kullanici_yetkili_sehir CHECK (rol <> 'sehir_yetkilisi' OR sehir_id IS NOT NULL);

ALTER TABLE atlas.yukleme_log
    ADD CONSTRAINT ck_yukleme_log_satir CHECK (satir >= 0);
