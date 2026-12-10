CREATE OR REPLACE FUNCTION atlas.fn_gece_endeksi(
    p_sehir_kod  VARCHAR,
    p_baslangic  DATE DEFAULT DATE '2024-01-01',
    p_bitis      DATE DEFAULT DATE '2024-06-30'
)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_sehir_id  SMALLINT;
    v_endeks    NUMERIC;
BEGIN
    SELECT sehir_id INTO v_sehir_id FROM atlas.sehir WHERE kod = UPPER(p_sehir_kod);
    IF v_sehir_id IS NULL THEN
        RAISE EXCEPTION 'Tanımsız şehir kodu: %', p_sehir_kod;
    END IF;
    IF p_bitis < p_baslangic THEN
        RAISE EXCEPTION 'Bitiş tarihi (%) başlangıçtan (%) önce olamaz', p_bitis, p_baslangic;
    END IF;

    SELECT ROUND(100.0 * SUM(y.yolcu) FILTER (WHERE y.saat BETWEEN 0 AND 4) / NULLIF(SUM(y.yolcu), 0), 3)
    INTO v_endeks
    FROM atlas.saatlik_yolculuk y
    JOIN atlas.istasyon i USING (istasyon_id)
    WHERE i.sehir_id = v_sehir_id
      AND y.tarih BETWEEN p_baslangic AND p_bitis;

    RETURN v_endeks;
END;
$$;

CREATE OR REPLACE FUNCTION atlas.fn_zirve_saati(
    p_istasyon_id  INTEGER,
    p_gun_tipi     VARCHAR DEFAULT 'hafta_ici'
)
RETURNS TABLE (saat SMALLINT, ortalama_yolcu NUMERIC, gunun_payi_yuzde NUMERIC)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF p_gun_tipi NOT IN ('hafta_ici', 'hafta_sonu') THEN
        RAISE EXCEPTION 'gun_tipi ''hafta_ici'' ya da ''hafta_sonu'' olmalı, verilen: %', p_gun_tipi;
    END IF;

    RETURN QUERY
    WITH saatlik AS (
        SELECT y.saat, SUM(y.yolcu)::NUMERIC / COUNT(DISTINCT y.tarih) AS ort
        FROM atlas.saatlik_yolculuk y
        WHERE y.istasyon_id = p_istasyon_id
          AND (CASE WHEN EXTRACT(ISODOW FROM y.tarih) IN (6, 7) THEN 'hafta_sonu' ELSE 'hafta_ici' END) = p_gun_tipi
        GROUP BY y.saat
    )
    SELECT s.saat, ROUND(s.ort), ROUND(100 * s.ort / SUM(s.ort) OVER (), 2)
    FROM saatlik s
    ORDER BY s.ort DESC
    LIMIT 3;
END;
$$;

CREATE OR REPLACE FUNCTION atlas.fn_maskele_eposta(p_eposta VARCHAR)
RETURNS VARCHAR
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE
        WHEN p_eposta IS NULL OR POSITION('@' IN p_eposta) = 0 THEN p_eposta
        ELSE LEFT(p_eposta, 1) || '***@***.' || SPLIT_PART(p_eposta, '.', -1)
    END;
$$;

CREATE OR REPLACE FUNCTION atlas.fn_maskele_telefon(p_telefon VARCHAR)
RETURNS VARCHAR
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE
        WHEN p_telefon IS NULL OR LENGTH(p_telefon) < 4 THEN p_telefon
        ELSE REPEAT('*', LENGTH(p_telefon) - 2) || RIGHT(p_telefon, 2)
    END;
$$;
