DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'datatlas_api') THEN
        CREATE ROLE datatlas_api LOGIN PASSWORD 'api_demo_123';
    END IF;
END;
$$;

CREATE OR REPLACE FUNCTION atlas.fn_yetkili_sehirler()
RETURNS SETOF SMALLINT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = atlas, pg_temp
AS $$
    SELECT sehir_id FROM atlas.sehir
    WHERE pg_has_role(session_user, 'datatlas_admin', 'MEMBER')
       OR pg_has_role(session_user, 'datatlas_analist', 'MEMBER')
    UNION
    SELECT sehir_id FROM atlas.yetki_sehir WHERE db_rol = session_user
    UNION
    SELECT sehir_id FROM atlas.sehir
    WHERE session_user = 'datatlas_api'
      AND (
          current_setting('app.rol', true) IN ('admin', 'analist')
          OR (current_setting('app.rol', true) = 'sehir_yetkilisi'
              AND sehir_id = NULLIF(current_setting('app.sehir_id', true), '')::SMALLINT)
      );
$$;

GRANT USAGE ON SCHEMA atlas TO datatlas_api;

GRANT SELECT ON
    atlas.sehir, atlas.bolge, atlas.ulasim_turu, atlas.hat, atlas.istasyon, atlas.istasyon_hat,
    atlas.kart_tipi, atlas.saatlik_yolculuk, atlas.od_akis, atlas.hava_durumu, atlas.ozel_gun,
    atlas.v_saatlik_profil, atlas.v_gece_endeksi, atlas.v_zirve_saatleri,
    atlas.v_hava_etkisi, atlas.v_haftalik_ritim, atlas.v_kullanici_maskeli
TO datatlas_api;

GRANT SELECT (kullanici_id, ad_soyad, eposta, sifre_hash, rol, sehir_id, aktif) ON atlas.kullanici TO datatlas_api;

GRANT EXECUTE ON FUNCTION
    atlas.fn_gece_endeksi(VARCHAR, DATE, DATE),
    atlas.fn_zirve_saati(INTEGER, VARCHAR),
    atlas.fn_yetkili_sehirler()
TO datatlas_api;
