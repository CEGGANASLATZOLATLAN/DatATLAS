import soap from 'soap';
import { ayarlar } from '../../../ortak/ayarlar.js';

let istemciSozu = null;

function istemci() {
  if (!istemciSozu) {
    istemciSozu = soap.createClientAsync(ayarlar.soapUrl).catch((hata) => {
      istemciSozu = null;
      throw hata;
    });
  }
  return istemciSozu;
}

async function cagir(operasyon, govde) {
  let c;
  try {
    c = await istemci();
  } catch {
    const e = new Error('rapor servisine (SOAP) ulaşılamıyor');
    e.durum = 503;
    throw e;
  }
  try {
    const [sonuc] = await c[`${operasyon}Async`](govde);
    return sonuc;
  } catch (hata) {
    const fault = hata.root?.Envelope?.Body?.Fault;
    const e = new Error(fault?.faultstring || 'rapor servisi hatası');
    e.durum = fault?.faultcode?.endsWith('Client') ? 400 : 502;
    throw e;
  }
}

export const raporServisi = {
  sehirKarsilastir: (sehir1, sehir2, metrik) => cagir('SehirKarsilastir', { sehir1, sehir2, metrik }),
  sehirOzeti: (sehir) => cagir('SehirOzeti', { sehir }),
  hazirMi: async () => {
    try {
      await istemci();
      return true;
    } catch {
      return false;
    }
  },
};
