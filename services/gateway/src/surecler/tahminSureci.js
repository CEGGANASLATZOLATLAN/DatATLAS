import { tahminServisi } from '../entegrasyon/grpcIstemci.js';
import { openMeteo } from '../entegrasyon/openMeteo.js';
import { istasyonGetir } from '../bilesenler/istasyonlar.js';
import { gecmisHava, ozelGunMu } from '../bilesenler/sehirler.js';
import { gecersiz } from '../hatalar.js';

const TAHMIN_UFKU_GUN = 15;

function tarihDogrula(tarih) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(tarih || '') || Number.isNaN(Date.parse(tarih))) {
    throw gecersiz('tarih YYYY-MM-DD biçiminde olmalı');
  }
}

async function havaBul(kimlik, istasyon, tarih) {
  const gecmis = await gecmisHava(kimlik, istasyon.sehir_id, tarih);
  if (gecmis.length) return { kaynak: 'veritabanı (geçmiş ölçüm)', saatler: gecmis };

  const gunFarki = (Date.parse(tarih) - Date.now()) / 86400000;
  if (gunFarki > -1 && gunFarki <= TAHMIN_UFKU_GUN) {
    try {
      const saatler = await openMeteo.gunlukSaatlik(
        { lat: istasyon.sehir_lat, lon: istasyon.sehir_lon, saat_dilimi: istasyon.saat_dilimi },
        tarih,
      );
      return { kaynak: 'open-meteo.com (hava tahmini)', saatler };
    } catch {
      return { kaynak: 'varsayılan (open-meteo ulaşılamadı)', saatler: [] };
    }
  }
  return { kaynak: `varsayılan (tarih ${TAHMIN_UFKU_GUN} günlük tahmin ufkunun dışında)`, saatler: [] };
}

export async function tahminYap(kimlik, { istasyon_id, tarih, saat }) {
  tarihDogrula(tarih);
  if (saat != null && !(Number.isInteger(Number(saat)) && saat >= 0 && saat <= 23)) {
    throw gecersiz('saat 0-23 arası tam sayı olmalı');
  }
  const istasyon = await istasyonGetir(kimlik, istasyon_id);
  const [hava, ozel_gun] = await Promise.all([
    havaBul(kimlik, istasyon, tarih),
    ozelGunMu(kimlik, istasyon.sehir_id, tarih),
  ]);

  const ozet = {
    istasyon: { istasyon_id: istasyon.istasyon_id, ad: istasyon.ad, sehir_kod: istasyon.sehir_kod },
    tarih,
    ozel_gun,
    hava_kaynagi: hava.kaynak,
  };

  if (saat != null) {
    const h = hava.saatler.find((x) => x.saat === Number(saat));
    const sonuc = await tahminServisi.yolcuTahmin({
      istasyon_id: istasyon.istasyon_id, tarih, saat: Number(saat),
      sicaklik_c: h?.sicaklik_c ?? 15, yagis_mm: h?.yagis_mm ?? 0, ozel_gun,
    });
    return { ...ozet, hava: h || null, tahmin: sonuc };
  }

  const profil = await tahminServisi.gunlukProfil({
    istasyon_id: istasyon.istasyon_id, tarih, hava: hava.saatler, ozel_gun,
  });
  return {
    ...ozet,
    toplam_tahmin: profil.toplam_tahmin,
    saatler: profil.saatler.map((s) => ({
      saat: s.saat,
      tahmini_yolcu: s.tahmini_yolcu,
      tipik_yolcu: s.tipik_yolcu,
      aciklama: s.aciklama,
      ...(hava.saatler.find((h) => h.saat === s.saat) || {}),
    })),
  };
}
