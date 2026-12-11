import { yetkiyleSorgula } from '../../../ortak/db.js';
import { bulunamadi } from '../hatalar.js';

const YETKILI = 'm.sehir_id IN (SELECT atlas.fn_yetkili_sehirler())';

export async function sehirleriListele(kimlik) {
  return yetkiyleSorgula(kimlik, `
    SELECT s.kod, s.ad, s.ulke, s.saat_dilimi, s.lat, s.lon,
           (SELECT COUNT(*) FROM atlas.istasyon i WHERE i.sehir_id = s.sehir_id) AS istasyon_sayisi,
           (SELECT ROUND(AVG(g.yolcu)) FROM (
               SELECT m.tarih, SUM(m.yolcu) AS yolcu FROM atlas.mv_sehir_saatlik m
               WHERE m.sehir_id = s.sehir_id AND ${YETKILI} GROUP BY m.tarih) g) AS gunluk_ortalama
    FROM atlas.sehir s
    WHERE s.sehir_id IN (SELECT atlas.fn_yetkili_sehirler())
    ORDER BY s.kod`);
}

export async function sehirGetir(kimlik, kod) {
  const [s] = await yetkiyleSorgula(kimlik, `
    SELECT sehir_id, kod, ad, ulke, saat_dilimi, lat, lon FROM atlas.sehir
    WHERE kod = $1 AND sehir_id IN (SELECT atlas.fn_yetkili_sehirler())`, [String(kod).toUpperCase()]);
  if (!s) throw bulunamadi(`şehir bulunamadı ya da yetkin yok: ${kod}`);
  return s;
}

export async function saatlikProfil(kimlik, kod, gunTipi) {
  const s = await sehirGetir(kimlik, kod);
  const hs = gunTipi === 'hafta_sonu';
  return yetkiyleSorgula(kimlik, `
    SELECT m.saat, ROUND(AVG(m.yolcu)) AS ortalama_yolcu
    FROM atlas.mv_sehir_saatlik m
    WHERE m.sehir_id = $1 AND ${YETKILI}
      AND (EXTRACT(ISODOW FROM m.tarih) >= 6) = $2
    GROUP BY m.saat ORDER BY m.saat`, [s.sehir_id, hs]);
}

export async function haftalikRitim(kimlik, kod) {
  const s = await sehirGetir(kimlik, kod);
  return yetkiyleSorgula(kimlik, `
    WITH g AS (
      SELECT m.tarih, SUM(m.yolcu) AS yolcu FROM atlas.mv_sehir_saatlik m
      WHERE m.sehir_id = $1 AND ${YETKILI} GROUP BY m.tarih
    )
    SELECT EXTRACT(ISODOW FROM tarih)::INT AS gun_no, ROUND(AVG(yolcu)) AS ortalama_gunluk_yolcu,
           ROUND(100.0 * AVG(yolcu) / AVG(AVG(yolcu)) OVER (), 1) AS haftalik_ortalamaya_gore_yuzde
    FROM g GROUP BY gun_no ORDER BY gun_no`, [s.sehir_id]);
}

export async function anomaliler(kimlik) {
  return yetkiyleSorgula(kimlik, `
    SELECT s.kod AS sehir_kod, o.tarih, o.ad, o.tur
    FROM atlas.ozel_gun o JOIN atlas.sehir s USING (sehir_id)
    WHERE o.tur = 'anomali' ORDER BY s.kod, o.tarih`);
}

export async function ozelGunler(kimlik, kod) {
  return yetkiyleSorgula(kimlik, `
    SELECT o.tarih, o.ad, o.tur
    FROM atlas.ozel_gun o JOIN atlas.sehir s USING (sehir_id)
    WHERE s.kod = $1 ORDER BY o.tarih`, [String(kod).toUpperCase()]);
}

export async function ozelGunMu(kimlik, sehirId, tarih) {
  const [r] = await yetkiyleSorgula(kimlik, `
    SELECT EXISTS (SELECT 1 FROM atlas.ozel_gun
                   WHERE sehir_id = $1 AND tarih = $2 AND tur <> 'anomali') AS var`, [sehirId, tarih]);
  return r.var;
}

export async function gecmisHava(kimlik, sehirId, tarih) {
  return yetkiyleSorgula(kimlik, `
    SELECT saat, sicaklik_c::FLOAT AS sicaklik_c, yagis_mm::FLOAT AS yagis_mm
    FROM atlas.hava_durumu WHERE sehir_id = $1 AND tarih = $2 ORDER BY saat`, [sehirId, tarih]);
}
