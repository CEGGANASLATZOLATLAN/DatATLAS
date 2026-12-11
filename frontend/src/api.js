import { reactive } from 'vue';

const ANAHTAR = 'datatlas_oturum';

function oku() {
  try {
    return JSON.parse(localStorage.getItem(ANAHTAR)) || null;
  } catch {
    return null;
  }
}

export const oturum = reactive({ token: null, kullanici: null, ...(oku() || {}) });

function kaydet() {
  try {
    if (oturum.token) localStorage.setItem(ANAHTAR, JSON.stringify({ token: oturum.token, kullanici: oturum.kullanici }));
    else localStorage.removeItem(ANAHTAR);
  } catch {}
}

export function cikisYap() {
  oturum.token = null;
  oturum.kullanici = null;
  kaydet();
}

async function istek(yol, { yontem = 'GET', govde } = {}) {
  const basliklar = { 'Content-Type': 'application/json' };
  if (oturum.token) basliklar.Authorization = `Bearer ${oturum.token}`;
  const yanit = await fetch(`/api${yol}`, {
    method: yontem,
    headers: basliklar,
    body: govde ? JSON.stringify(govde) : undefined,
  });
  const veri = await yanit.json().catch(() => ({}));
  if (yanit.status === 401 && oturum.token) cikisYap();
  if (!yanit.ok) throw new Error(veri.hata || `istek başarısız (${yanit.status})`);
  return veri;
}

export async function girisYap(eposta, sifre) {
  const v = await istek('/giris', { yontem: 'POST', govde: { eposta, sifre } });
  oturum.token = v.token;
  oturum.kullanici = v.kullanici;
  kaydet();
}

export const api = {
  saglik: () => istek('/saglik'),
  sehirler: () => istek('/sehirler'),
  saatlikProfil: (kod, gunTipi) => istek(`/sehirler/${kod}/saatlik-profil?gun_tipi=${gunTipi}`),
  haftalikRitim: (kod) => istek(`/sehirler/${kod}/haftalik-ritim`),
  istasyonlar: (kod) => istek(`/sehirler/${kod}/istasyonlar`),
  hava: (kod) => istek(`/sehirler/${kod}/hava`),
  istasyon: (id) => istek(`/istasyonlar/${id}`),
  anomaliler: () => istek('/anomaliler'),
  ozelGunler: (kod) => istek(`/sehirler/${kod}/ozel-gunler`),
  tahmin: (govde) => istek('/tahmin', { yontem: 'POST', govde }),
  model: () => istek('/model'),
  ozet: (kod) => istek(`/rapor/ozet/${kod}`),
  karsilastir: (s1, s2, m) => istek(`/rapor/karsilastir?sehir1=${s1}&sehir2=${s2}&metrik=${m}`),
};

export const SEHIR_RENK = { IST: '#f0704f', NYC: '#b39dfa', SF: '#f2b84b' };
export const GUNLER = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
export const sayi = (n) => (n == null ? '–' : Number(n).toLocaleString('tr-TR'));
