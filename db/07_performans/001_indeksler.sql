CREATE INDEX IF NOT EXISTS ix_yolculuk_istasyon_tarih ON atlas.saatlik_yolculuk (istasyon_id, tarih);
CREATE INDEX IF NOT EXISTS ix_istasyon_sehir         ON atlas.istasyon (sehir_id);
CREATE INDEX IF NOT EXISTS ix_istasyon_bolge         ON atlas.istasyon (bolge_id);
CREATE INDEX IF NOT EXISTS ix_od_cikis_tarih         ON atlas.od_akis (cikis_istasyon_id, tarih);
CREATE INDEX IF NOT EXISTS ix_od_varis_tarih         ON atlas.od_akis (varis_istasyon_id, tarih);
CREATE INDEX IF NOT EXISTS ix_ozel_gun_sehir_tarih   ON atlas.ozel_gun (sehir_id, tarih);

ANALYZE atlas.saatlik_yolculuk;
ANALYZE atlas.od_akis;
ANALYZE atlas.istasyon;
