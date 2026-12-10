CREATE OR REPLACE PROCEDURE atlas.sp_veri_yukle(p_yolculuklari_sifirla BOOLEAN DEFAULT false)
LANGUAGE plpgsql
AS $$
DECLARE
    v_satir      BIGINT;
    v_baslangic  TIMESTAMPTZ;
    v_eksik      BIGINT;
BEGIN
    SELECT COUNT(*) INTO v_eksik
    FROM (SELECT DISTINCT sehir_kod FROM stg.istasyon) s
    LEFT JOIN atlas.sehir ON atlas.sehir.kod = s.sehir_kod
    WHERE atlas.sehir.sehir_id IS NULL;
    IF v_eksik > 0 THEN
        RAISE EXCEPTION 'stg.istasyon içinde atlas.sehir tablosunda olmayan % şehir kodu var', v_eksik;
    END IF;

    IF p_yolculuklari_sifirla THEN
        TRUNCATE atlas.saatlik_yolculuk, atlas.od_akis, atlas.hava_durumu;
    END IF;

    v_baslangic := clock_timestamp();
    INSERT INTO atlas.ulasim_turu (kod, ad)
    SELECT DISTINCT ulasim_turu, ulasim_turu
    FROM stg.istasyon
    WHERE ulasim_turu IS NOT NULL
    ON CONFLICT (kod) DO NOTHING;

    INSERT INTO atlas.bolge (sehir_id, ad)
    SELECT DISTINCT s.sehir_id, COALESCE(i.bolge, 'BILINMIYOR')
    FROM stg.istasyon i
    JOIN atlas.sehir s ON s.kod = i.sehir_kod
    ON CONFLICT (sehir_id, ad) DO NOTHING;
    GET DIAGNOSTICS v_satir = ROW_COUNT;
    INSERT INTO atlas.yukleme_log (tablo, satir, sure_ms)
    VALUES ('bolge', v_satir, EXTRACT(MILLISECONDS FROM clock_timestamp() - v_baslangic));

    v_baslangic := clock_timestamp();
    INSERT INTO atlas.istasyon (sehir_id, bolge_id, ulasim_turu_id, kaynak_kod, ad, lat, lon)
    SELECT s.sehir_id, b.bolge_id, u.ulasim_turu_id, i.istasyon_kod, i.istasyon_ad, i.lat, i.lon
    FROM stg.istasyon i
    JOIN atlas.sehir s       ON s.kod = i.sehir_kod
    JOIN atlas.bolge b       ON b.sehir_id = s.sehir_id AND b.ad = COALESCE(i.bolge, 'BILINMIYOR')
    JOIN atlas.ulasim_turu u ON u.kod = i.ulasim_turu
    ON CONFLICT (sehir_id, kaynak_kod) DO UPDATE
        SET ad = EXCLUDED.ad, bolge_id = EXCLUDED.bolge_id, ulasim_turu_id = EXCLUDED.ulasim_turu_id,
            lat = COALESCE(EXCLUDED.lat, atlas.istasyon.lat), lon = COALESCE(EXCLUDED.lon, atlas.istasyon.lon);
    GET DIAGNOSTICS v_satir = ROW_COUNT;
    INSERT INTO atlas.yukleme_log (tablo, satir, sure_ms)
    VALUES ('istasyon', v_satir, EXTRACT(MILLISECONDS FROM clock_timestamp() - v_baslangic));

    v_baslangic := clock_timestamp();
    INSERT INTO atlas.hat (sehir_id, kod)
    SELECT DISTINCT s.sehir_id, h.hat_kod
    FROM stg.istasyon_hat h
    JOIN atlas.sehir s ON s.kod = h.sehir_kod
    ON CONFLICT (sehir_id, kod) DO NOTHING;

    INSERT INTO atlas.istasyon_hat (istasyon_id, hat_id)
    SELECT DISTINCT i.istasyon_id, ht.hat_id
    FROM stg.istasyon_hat h
    JOIN atlas.sehir s    ON s.kod = h.sehir_kod
    JOIN atlas.istasyon i ON i.sehir_id = s.sehir_id AND i.kaynak_kod = h.istasyon_kod
    JOIN atlas.hat ht     ON ht.sehir_id = s.sehir_id AND ht.kod = h.hat_kod
    ON CONFLICT DO NOTHING;
    GET DIAGNOSTICS v_satir = ROW_COUNT;
    INSERT INTO atlas.yukleme_log (tablo, satir, sure_ms)
    VALUES ('istasyon_hat', v_satir, EXTRACT(MILLISECONDS FROM clock_timestamp() - v_baslangic));

    INSERT INTO atlas.kart_tipi (sehir_id, kod)
    SELECT DISTINCT s.sehir_id, y.kart_tipi
    FROM (SELECT DISTINCT sehir_kod, kart_tipi FROM stg.yolculuk) y
    JOIN atlas.sehir s ON s.kod = y.sehir_kod
    ON CONFLICT (sehir_id, kod) DO NOTHING;

    v_baslangic := clock_timestamp();
    INSERT INTO atlas.saatlik_yolculuk (tarih, saat, istasyon_id, kart_tipi_id, yolcu)
    SELECT y.tarih, y.saat, i.istasyon_id, k.kart_tipi_id, y.yolcu
    FROM stg.yolculuk y
    JOIN atlas.sehir s     ON s.kod = y.sehir_kod
    JOIN atlas.istasyon i  ON i.sehir_id = s.sehir_id AND i.kaynak_kod = y.istasyon_kod
    JOIN atlas.kart_tipi k ON k.sehir_id = s.sehir_id AND k.kod = y.kart_tipi
    ON CONFLICT (tarih, saat, istasyon_id, kart_tipi_id) DO UPDATE SET yolcu = EXCLUDED.yolcu;
    GET DIAGNOSTICS v_satir = ROW_COUNT;
    INSERT INTO atlas.yukleme_log (tablo, satir, sure_ms)
    VALUES ('saatlik_yolculuk', v_satir, EXTRACT(MILLISECONDS FROM clock_timestamp() - v_baslangic));

    v_baslangic := clock_timestamp();
    INSERT INTO atlas.od_akis (tarih, saat, cikis_istasyon_id, varis_istasyon_id, yolcu)
    SELECT o.tarih, o.saat, c.istasyon_id, v.istasyon_id, o.yolcu
    FROM stg.od_akis o
    JOIN atlas.sehir s    ON s.kod = 'SF'
    JOIN atlas.istasyon c ON c.sehir_id = s.sehir_id AND c.kaynak_kod = o.cikis_kod
    JOIN atlas.istasyon v ON v.sehir_id = s.sehir_id AND v.kaynak_kod = o.varis_kod
    ON CONFLICT (tarih, saat, cikis_istasyon_id, varis_istasyon_id) DO UPDATE SET yolcu = EXCLUDED.yolcu;
    GET DIAGNOSTICS v_satir = ROW_COUNT;
    INSERT INTO atlas.yukleme_log (tablo, satir, sure_ms)
    VALUES ('od_akis', v_satir, EXTRACT(MILLISECONDS FROM clock_timestamp() - v_baslangic));

    v_baslangic := clock_timestamp();
    INSERT INTO atlas.hava_durumu (sehir_id, tarih, saat, sicaklik_c, yagis_mm, yagmur_mm, kar_cm, ruzgar_kmh, hava_kodu)
    SELECT s.sehir_id, h.tarih, h.saat, h.sicaklik_c, h.yagis_mm, h.yagmur_mm, h.kar_cm, h.ruzgar_kmh, h.hava_kodu
    FROM stg.hava h
    JOIN atlas.sehir s ON s.kod = h.sehir_kod
    ON CONFLICT (sehir_id, tarih, saat) DO UPDATE
        SET sicaklik_c = EXCLUDED.sicaklik_c, yagis_mm = EXCLUDED.yagis_mm, yagmur_mm = EXCLUDED.yagmur_mm,
            kar_cm = EXCLUDED.kar_cm, ruzgar_kmh = EXCLUDED.ruzgar_kmh, hava_kodu = EXCLUDED.hava_kodu;
    GET DIAGNOSTICS v_satir = ROW_COUNT;
    INSERT INTO atlas.yukleme_log (tablo, satir, sure_ms)
    VALUES ('hava_durumu', v_satir, EXTRACT(MILLISECONDS FROM clock_timestamp() - v_baslangic));

    TRUNCATE stg.istasyon, stg.istasyon_hat, stg.yolculuk, stg.od_akis, stg.hava;
END;
$$;
