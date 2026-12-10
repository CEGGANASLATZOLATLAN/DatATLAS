import { yetkiyleSorgula, ANALIST } from '../ortak/db.js';

export const METRIKLER = {
  gunluk_ortalama: { aciklama: 'Ortalama günlük yolcu', birim: 'yolcu/gün', buyukIyi: true },
  gece_endeksi: { aciklama: '00:00-04:59 arası yolcunun toplam içindeki payı', birim: '%', buyukIyi: true },
  hafta_sonu_orani: { aciklama: 'Hafta sonu günlük yolcunun hafta içine oranı', birim: '%', buyukIyi: true },
  sabah_zirve_saati: { aciklama: 'Hafta içi 05:00-11:59 arasındaki en yoğun saat', birim: 'saat', buyukIyi: null },
  aksam_zirve_saati: { aciklama: 'Hafta içi 12:00-23:59 arasındaki en yoğun saat', birim: 'saat', buyukIyi: null },
  yagmur_etkisi: { aciklama: 'Hafta içi çok yağışlı günlerde yolcunun kuru günlere göre değişimi', birim: '%', buyukIyi: true },
};

const OZET_SQL = `
WITH s AS (
  SELECT sehir_id, kod, ad FROM atlas.sehir WHERE kod = $1
),
gunluk AS (
  SELECT m.tarih, SUM(m.yolcu) AS yolcu, EXTRACT(ISODOW FROM m.tarih) >= 6 AS hafta_sonu
  FROM atlas.mv_sehir_saatlik m JOIN s USING (sehir_id)
  WHERE m.sehir_id IN (SELECT atlas.fn_yetkili_sehirler())
  GROUP BY m.tarih
),
saatlik AS (
  SELECT m.saat, AVG(m.yolcu) AS ort
  FROM atlas.mv_sehir_saatlik m JOIN s USING (sehir_id)
  WHERE EXTRACT(ISODOW FROM m.tarih) BETWEEN 1 AND 5
    AND m.sehir_id IN (SELECT atlas.fn_yetkili_sehirler())
  GROUP BY m.saat
),
yagmur AS (
  SELECT g.yolcu, SUM(h.yagis_mm) AS yagis
  FROM gunluk g
  JOIN atlas.hava_durumu h ON h.sehir_id = (SELECT sehir_id FROM s) AND h.tarih = g.tarih
  WHERE NOT g.hafta_sonu
    AND NOT EXISTS (
      SELECT 1 FROM atlas.ozel_gun o
      WHERE o.sehir_id = (SELECT sehir_id FROM s) AND o.tarih = g.tarih AND o.tur <> 'anomali'
    )
  GROUP BY g.tarih, g.yolcu
),
toplam AS (
  SELECT SUM(m.yolcu) AS hepsi, SUM(m.yolcu) FILTER (WHERE m.saat BETWEEN 0 AND 4) AS gece
  FROM atlas.mv_sehir_saatlik m JOIN s USING (sehir_id)
  WHERE m.sehir_id IN (SELECT atlas.fn_yetkili_sehirler())
)
SELECT
  s.kod AS sehir_kod,
  s.ad AS sehir_ad,
  (SELECT ROUND(AVG(yolcu)) FROM gunluk) AS gunluk_ortalama,
  (SELECT ROUND(100.0 * gece / NULLIF(hepsi, 0), 3) FROM toplam) AS gece_endeksi,
  (SELECT ROUND(100.0 * AVG(yolcu) FILTER (WHERE hafta_sonu) / NULLIF(AVG(yolcu) FILTER (WHERE NOT hafta_sonu), 0), 1) FROM gunluk) AS hafta_sonu_orani,
  (SELECT saat FROM saatlik WHERE saat BETWEEN 5 AND 11 ORDER BY ort DESC LIMIT 1) AS sabah_zirve_saati,
  (SELECT saat FROM saatlik WHERE saat BETWEEN 12 AND 23 ORDER BY ort DESC LIMIT 1) AS aksam_zirve_saati,
  (SELECT ROUND(100.0 * (AVG(yolcu) FILTER (WHERE yagis >= 10) / NULLIF(AVG(yolcu) FILTER (WHERE yagis < 1), 0) - 1), 1)
     FROM yagmur) AS yagmur_etkisi
FROM s
`;

export class GecersizIstek extends Error {}

export async function sehirOzeti(sehirKod, kimlik = ANALIST) {
  const kod = String(sehirKod || '').trim().toUpperCase();
  const satirlar = await yetkiyleSorgula(kimlik, OZET_SQL, [kod]);
  if (!satirlar.length || satirlar[0].gunluk_ortalama == null) {
    throw new GecersizIstek(`Şehir bulunamadı ya da yetki yok: ${kod}`);
  }
  return satirlar[0];
}

function yorumla(metrik, a, b) {
  const t = METRIKLER[metrik];
  if (metrik.endsWith('zirve_saati')) {
    if (a.deger === b.deger) return `${a.sehirAd} ve ${b.sehirAd} aynı saatte (${a.deger}:00) zirve yapıyor.`;
    const erken = a.deger < b.deger ? a : b;
    const gec = erken === a ? b : a;
    return `${erken.sehirAd} zirveye ${gec.deger - erken.deger} saat daha erken ulaşıyor (${erken.deger}:00, ${gec.sehirAd} ${gec.deger}:00).`;
  }
  if (a.deger === b.deger) return `${a.sehirAd} ve ${b.sehirAd} bu metrikte eşit.`;
  const yuksek = a.deger > b.deger ? a : b;
  const dusuk = yuksek === a ? b : a;
  if (metrik === 'yagmur_etkisi') {
    const etkilenen = a.deger < b.deger ? a : b;
    const diger = etkilenen === a ? b : a;
    return `Yağmur ${etkilenen.sehirAd} ulaşımını daha çok etkiliyor (%${etkilenen.deger}, ${diger.sehirAd} %${diger.deger}).`;
  }
  const oran = dusuk.deger !== 0 ? yuksek.deger / dusuk.deger : Infinity;
  const fark = oran >= 1.5 ? `yaklaşık ${oran.toFixed(1)} kat` : `%${Math.round((oran - 1) * 100)} fazla`;
  return `${yuksek.sehirAd} daha yüksek: ${yuksek.deger} ${t.birim}, ${dusuk.sehirAd} ${dusuk.deger} ${t.birim} (${fark}).`;
}

export async function sehirKarsilastir(sehir1, sehir2, metrik) {
  if (!METRIKLER[metrik]) {
    throw new GecersizIstek(`Geçersiz metrik: ${metrik}. Geçerli: ${Object.keys(METRIKLER).join(', ')}`);
  }
  const [o1, o2] = await Promise.all([sehirOzeti(sehir1), sehirOzeti(sehir2)]);
  const a = { sehirKod: o1.sehir_kod, sehirAd: o1.sehir_ad, deger: Number(o1[metrik]) };
  const b = { sehirKod: o2.sehir_kod, sehirAd: o2.sehir_ad, deger: Number(o2[metrik]) };
  return {
    metrik,
    aciklama: METRIKLER[metrik].aciklama,
    birim: METRIKLER[metrik].birim,
    sehir1: a,
    sehir2: b,
    fark: Math.round((a.deger - b.deger) * 1000) / 1000,
    yorum: yorumla(metrik, a, b),
    olusturmaZamani: new Date().toISOString(),
  };
}
