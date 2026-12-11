const BULUNMA = { IST: "İstanbul'da", NYC: "New York'ta", SF: "San Francisco'da" };
const AD = { IST: 'İstanbul', NYC: 'New York', SF: 'San Francisco' };
const GUN_ADI = ['Pazar', 'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi'];

export const bulunma = (kod) => BULUNMA[kod] || kod;
export const sehirAdi = (kod) => AD[kod] || kod;
export const saatYaz = (saat) => `${String(saat).padStart(2, '0')}:00`;

export function kisaSayi(n) {
  const v = Number(n) || 0;
  if (v >= 1e6) return `${(v / 1e6).toLocaleString('tr-TR', { maximumFractionDigits: 1 })} milyon`;
  if (v >= 1e4) return `${Math.round(v / 1e3).toLocaleString('tr-TR')} bin`;
  return Math.round(v).toLocaleString('tr-TR');
}

export function tarihYaz(iso) {
  const d = new Date(`${iso}T12:00:00`);
  return `${d.toLocaleDateString('tr-TR', { day: 'numeric', month: 'long' })} ${GUN_ADI[d.getDay()]}`;
}

export function gunAdi(iso) {
  return GUN_ADI[new Date(`${iso}T12:00:00`).getDay()];
}
