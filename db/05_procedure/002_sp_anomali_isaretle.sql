CREATE OR REPLACE PROCEDURE atlas.sp_anomali_isaretle(
    p_alt_esik  NUMERIC DEFAULT 0.60,
    p_ust_esik  NUMERIC DEFAULT 1.40,
    INOUT p_eklenen INTEGER DEFAULT 0
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_alt_esik <= 0 OR p_alt_esik >= 1 OR p_ust_esik <= 1 THEN
        RAISE EXCEPTION 'Eşikler hatalı: alt (0,1) aralığında, üst 1''den büyük olmalı';
    END IF;

    DELETE FROM atlas.ozel_gun WHERE tur = 'anomali';

    WITH gunluk AS (
        SELECT i.sehir_id, y.tarih, SUM(y.yolcu) AS yolcu
        FROM atlas.saatlik_yolculuk y
        JOIN atlas.istasyon i USING (istasyon_id)
        GROUP BY i.sehir_id, y.tarih
    ),
    oranli AS (
        SELECT
            g.*,
            g.yolcu / PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY g2.yolcu) AS oran
        FROM gunluk g
        JOIN gunluk g2
          ON g2.sehir_id = g.sehir_id
         AND EXTRACT(ISODOW FROM g2.tarih) = EXTRACT(ISODOW FROM g.tarih)
        GROUP BY g.sehir_id, g.tarih, g.yolcu
    )
    INSERT INTO atlas.ozel_gun (sehir_id, tarih, ad, tur)
    SELECT
        o.sehir_id,
        o.tarih,
        FORMAT('Anormal gün: haftanın aynı gününün medyanına oranı %%%s', ROUND(100 * o.oran)),
        'anomali'
    FROM oranli o
    WHERE (o.oran < p_alt_esik OR o.oran > p_ust_esik)
      AND NOT EXISTS (
          SELECT 1 FROM atlas.ozel_gun k
          WHERE k.sehir_id = o.sehir_id AND k.tarih = o.tarih
      );

    GET DIAGNOSTICS p_eklenen = ROW_COUNT;
    RAISE NOTICE '% anormal gün işaretlendi', p_eklenen;
END;
$$;
