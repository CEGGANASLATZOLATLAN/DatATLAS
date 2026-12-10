import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import express from 'express';
import soap from 'soap';
import { ayarlar } from '../ortak/ayarlar.js';
import { havuz } from '../ortak/db.js';
import { sehirKarsilastir, sehirOzeti, GecersizIstek } from './metrikler.js';

const BURASI = path.dirname(fileURLToPath(import.meta.url));
const wsdl = readFileSync(path.join(BURASI, 'rapor.wsdl'), 'utf8')
  .replace('http://localhost:8001/rapor', `http://localhost:${ayarlar.soapPort}/rapor`);

function soapHatasi(hata) {
  const istemciHatasi = hata instanceof GecersizIstek;
  if (!istemciHatasi) console.error(hata);
  return {
    Fault: {
      faultcode: istemciHatasi ? 'soap:Client' : 'soap:Server',
      faultstring: istemciHatasi ? hata.message : 'Rapor oluşturulamadı',
      statusCode: istemciHatasi ? 400 : 500,
    },
  };
}

const servis = {
  RaporServisi: {
    RaporPort: {
      async SehirKarsilastir({ sehir1, sehir2, metrik }) {
        try {
          return await sehirKarsilastir(sehir1, sehir2, metrik);
        } catch (hata) {
          throw soapHatasi(hata);
        }
      },
      async SehirOzeti({ sehir }) {
        try {
          const o = await sehirOzeti(sehir);
          return {
            sehirKod: o.sehir_kod,
            sehirAd: o.sehir_ad,
            gunlukOrtalama: o.gunluk_ortalama,
            geceEndeksi: o.gece_endeksi,
            haftaSonuOrani: o.hafta_sonu_orani,
            sabahZirveSaati: o.sabah_zirve_saati,
            aksamZirveSaati: o.aksam_zirve_saati,
            yagmurEtkisi: o.yagmur_etkisi,
            olusturmaZamani: new Date().toISOString(),
          };
        } catch (hata) {
          throw soapHatasi(hata);
        }
      },
    },
  },
};

const app = express();

app.get('/saglik', async (_istek, yanit) => {
  try {
    await havuz.query('SELECT 1');
    yanit.json({ servis: 'soap-rapor', durum: 'ayakta', wsdl: `http://localhost:${ayarlar.soapPort}/rapor?wsdl` });
  } catch {
    yanit.status(503).json({ servis: 'soap-rapor', durum: 'veritabanına ulaşılamıyor' });
  }
});

app.listen(ayarlar.soapPort, () => {
  soap.listen(app, '/rapor', servis, wsdl, () => {
    console.log(`SOAP rapor servisi: http://localhost:${ayarlar.soapPort}/rapor?wsdl`);
  });
});
