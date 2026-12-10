SET client_min_messages = warning;

ALTER TABLE atlas.istasyon         ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.bolge            ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.saatlik_yolculuk ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.od_akis          ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.hava_durumu      ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.ozel_gun         ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS pl_istasyon_sehir ON atlas.istasyon;
CREATE POLICY pl_istasyon_sehir ON atlas.istasyon
    FOR SELECT
    USING (sehir_id IN (SELECT atlas.fn_yetkili_sehirler()));

DROP POLICY IF EXISTS pl_bolge_sehir ON atlas.bolge;
CREATE POLICY pl_bolge_sehir ON atlas.bolge
    FOR SELECT
    USING (sehir_id IN (SELECT atlas.fn_yetkili_sehirler()));

DROP POLICY IF EXISTS pl_yolculuk_sehir ON atlas.saatlik_yolculuk;
CREATE POLICY pl_yolculuk_sehir ON atlas.saatlik_yolculuk
    FOR SELECT
    USING (istasyon_id IN (
        SELECT istasyon_id FROM atlas.istasyon
        WHERE sehir_id IN (SELECT atlas.fn_yetkili_sehirler())
    ));

DROP POLICY IF EXISTS pl_od_sehir ON atlas.od_akis;
CREATE POLICY pl_od_sehir ON atlas.od_akis
    FOR SELECT
    USING (cikis_istasyon_id IN (
        SELECT istasyon_id FROM atlas.istasyon
        WHERE sehir_id IN (SELECT atlas.fn_yetkili_sehirler())
    ));

DROP POLICY IF EXISTS pl_hava_sehir ON atlas.hava_durumu;
CREATE POLICY pl_hava_sehir ON atlas.hava_durumu
    FOR SELECT
    USING (sehir_id IN (SELECT atlas.fn_yetkili_sehirler()));

DROP POLICY IF EXISTS pl_ozel_gun_sehir ON atlas.ozel_gun;
CREATE POLICY pl_ozel_gun_sehir ON atlas.ozel_gun
    FOR SELECT
    USING (sehir_id IN (SELECT atlas.fn_yetkili_sehirler()));

DROP POLICY IF EXISTS pl_admin_tam ON atlas.istasyon;
CREATE POLICY pl_admin_tam ON atlas.istasyon FOR ALL TO datatlas_admin USING (true) WITH CHECK (true);
DROP POLICY IF EXISTS pl_admin_tam ON atlas.bolge;
CREATE POLICY pl_admin_tam ON atlas.bolge FOR ALL TO datatlas_admin USING (true) WITH CHECK (true);
DROP POLICY IF EXISTS pl_admin_tam ON atlas.saatlik_yolculuk;
CREATE POLICY pl_admin_tam ON atlas.saatlik_yolculuk FOR ALL TO datatlas_admin USING (true) WITH CHECK (true);
DROP POLICY IF EXISTS pl_admin_tam ON atlas.od_akis;
CREATE POLICY pl_admin_tam ON atlas.od_akis FOR ALL TO datatlas_admin USING (true) WITH CHECK (true);
DROP POLICY IF EXISTS pl_admin_tam ON atlas.hava_durumu;
CREATE POLICY pl_admin_tam ON atlas.hava_durumu FOR ALL TO datatlas_admin USING (true) WITH CHECK (true);
DROP POLICY IF EXISTS pl_admin_tam ON atlas.ozel_gun;
CREATE POLICY pl_admin_tam ON atlas.ozel_gun FOR ALL TO datatlas_admin USING (true) WITH CHECK (true);
