import { yetkiyleSorgula } from '../../../ortak/db.js';
import { bulunamadi, gecersiz } from '../hatalar.js';
import { sehirGetir } from './sehirler.js';

export async function istasyonlariListele(kimlik, sehirKod) {
  const s = await sehirGetir(kimlik, sehirKod);
  return yetkiyleSorgula(kimlik, `
    SELECT i.istasyon_id, i.ad, b.ad AS bolge, u.ad AS ulasim_turu, i.lat, i.lon,
           ROUND(AVG(m.yolcu)) AS gunluk_ortalama,
           ARRAY(SELECT h.kod FROM atlas.istasyon_hat ih JOIN atlas.hat h USING (hat_id)
                 WHERE ih.istasyon_id = i.istasyon_id ORDER BY h.kod) AS hatlar
    FROM atlas.istasyon i
    JOIN atlas.bolge b ON b.bolge_id = i.bolge_id
    JOIN atlas.ulasim_turu u ON u.ulasim_turu_id = i.ulasim_turu_id
    LEFT JOIN atlas.mv_istasyon_gunluk m ON m.istasyon_id = i.istasyon_id
    WHERE i.sehir_id = $1
    GROUP BY i.istasyon_id, i.ad, b.ad, u.ad, i.lat, i.lon
    ORDER BY gunluk_ortalama DESC NULLS LAST`, [s.sehir_id]);
}

export async function istasyonGetir(kimlik, istasyonId) {
  const id = Number(istasyonId);
  if (!Number.isInteger(id)) throw gecersiz('istasyon_id tam sayı olmalı');
  const [i] = await yetkiyleSorgula(kimlik, `
    SELECT i.istasyon_id, i.ad, i.kaynak_kod, b.ad AS bolge, u.ad AS ulasim_turu, i.lat, i.lon,
           s.sehir_id, s.kod AS sehir_kod, s.ad AS sehir_ad, s.saat_dilimi,
           s.lat AS sehir_lat, s.lon AS sehir_lon
    FROM atlas.istasyon i
    JOIN atlas.bolge b ON b.bolge_id = i.bolge_id
    JOIN atlas.ulasim_turu u ON u.ulasim_turu_id = i.ulasim_turu_id
    JOIN atlas.sehir s ON s.sehir_id = i.sehir_id
    WHERE i.istasyon_id = $1`, [id]);
  if (!i) throw bulunamadi(`istasyon bulunamadı ya da yetkin yok: ${istasyonId}`);
  return i;
}

export async function istasyonDetay(kimlik, istasyonId) {
  const i = await istasyonGetir(kimlik, istasyonId);
  const [hafta_ici, hafta_sonu, gunluk] = await Promise.all([
    yetkiyleSorgula(kimlik, 'SELECT * FROM atlas.fn_zirve_saati($1, $2)', [i.istasyon_id, 'hafta_ici']),
    yetkiyleSorgula(kimlik, 'SELECT * FROM atlas.fn_zirve_saati($1, $2)', [i.istasyon_id, 'hafta_sonu']),
    yetkiyleSorgula(kimlik, `
      SELECT tarih, yolcu FROM atlas.mv_istasyon_gunluk
      WHERE istasyon_id = $1 ORDER BY tarih`, [i.istasyon_id]),
  ]);
  return { ...i, zirve_saatleri: { hafta_ici, hafta_sonu }, gunluk_yolcu: gunluk };
}
