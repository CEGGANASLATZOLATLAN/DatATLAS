DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'datatlas_admin') THEN
        CREATE ROLE datatlas_admin NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'datatlas_analist') THEN
        CREATE ROLE datatlas_analist NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'datatlas_sehir_yetkilisi') THEN
        CREATE ROLE datatlas_sehir_yetkilisi NOLOGIN;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'demo_admin') THEN
        CREATE ROLE demo_admin LOGIN PASSWORD 'demo_admin_123' IN ROLE datatlas_admin;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'demo_analist') THEN
        CREATE ROLE demo_analist LOGIN PASSWORD 'demo_analist_123' IN ROLE datatlas_analist;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'demo_ist_yetkili') THEN
        CREATE ROLE demo_ist_yetkili LOGIN PASSWORD 'demo_ist_123' IN ROLE datatlas_sehir_yetkilisi;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'demo_nyc_yetkili') THEN
        CREATE ROLE demo_nyc_yetkili LOGIN PASSWORD 'demo_nyc_123' IN ROLE datatlas_sehir_yetkilisi;
    END IF;
END;
$$;

CREATE TABLE IF NOT EXISTS atlas.yetki_sehir (
    db_rol    NAME     PRIMARY KEY,
    sehir_id  SMALLINT NOT NULL,
    CONSTRAINT fk_yetki_sehir_sehir FOREIGN KEY (sehir_id) REFERENCES atlas.sehir (sehir_id)
);

INSERT INTO atlas.yetki_sehir (db_rol, sehir_id)
SELECT v.db_rol, s.sehir_id
FROM (VALUES ('demo_ist_yetkili', 'IST'), ('demo_nyc_yetkili', 'NYC')) AS v(db_rol, sehir_kod)
JOIN atlas.sehir s ON s.kod = v.sehir_kod
ON CONFLICT (db_rol) DO UPDATE SET sehir_id = EXCLUDED.sehir_id;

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
    SELECT sehir_id FROM atlas.yetki_sehir WHERE db_rol = session_user;
$$;

REVOKE ALL ON FUNCTION atlas.fn_yetkili_sehirler() FROM PUBLIC;

GRANT USAGE ON SCHEMA atlas TO datatlas_admin, datatlas_analist, datatlas_sehir_yetkilisi;

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA atlas TO datatlas_admin;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA atlas TO datatlas_admin;
GRANT EXECUTE ON ALL PROCEDURES IN SCHEMA atlas TO datatlas_admin;

GRANT SELECT ON
    atlas.sehir, atlas.bolge, atlas.ulasim_turu, atlas.hat, atlas.istasyon, atlas.istasyon_hat,
    atlas.kart_tipi, atlas.saatlik_yolculuk, atlas.od_akis, atlas.hava_durumu, atlas.ozel_gun
TO datatlas_analist, datatlas_sehir_yetkilisi;

GRANT SELECT ON
    atlas.v_saatlik_profil, atlas.v_gece_endeksi, atlas.v_zirve_saatleri,
    atlas.v_hava_etkisi, atlas.v_haftalik_ritim
TO datatlas_analist, datatlas_sehir_yetkilisi;

GRANT EXECUTE ON FUNCTION
    atlas.fn_gece_endeksi(VARCHAR, DATE, DATE),
    atlas.fn_zirve_saati(INTEGER, VARCHAR),
    atlas.fn_yetkili_sehirler()
TO datatlas_analist, datatlas_sehir_yetkilisi;
