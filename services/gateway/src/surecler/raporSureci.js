import { raporServisi } from '../entegrasyon/soapIstemci.js';
import { sehirGetir } from '../bilesenler/sehirler.js';
import { gecersiz } from '../hatalar.js';

export async function sehirKarsilastir(kimlik, { sehir1, sehir2, metrik }) {
  if (!sehir1 || !sehir2 || !metrik) throw gecersiz('sehir1, sehir2 ve metrik gerekli');
  await Promise.all([sehirGetir(kimlik, sehir1), sehirGetir(kimlik, sehir2)]);
  return raporServisi.sehirKarsilastir(sehir1, sehir2, metrik);
}

export async function sehirOzeti(kimlik, kod) {
  await sehirGetir(kimlik, kod);
  return raporServisi.sehirOzeti(kod);
}
