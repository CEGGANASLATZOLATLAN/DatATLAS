function hata(durum, mesaj) {
  const e = new Error(mesaj);
  e.durum = durum;
  return e;
}

export const gecersiz = (m) => hata(400, m);
export const yetkisiz = (m = 'giriş yapmalısın') => hata(401, m);
export const yasak = (m = 'bu işlem için yetkin yok') => hata(403, m);
export const bulunamadi = (m) => hata(404, m);

export function hataYakalayici(err, _istek, yanit, _sonraki) {
  const durum = err.durum || 500;
  if (!err.durum) console.error(err);
  yanit.status(durum).json({ hata: durum >= 500 && !err.durum ? 'sunucu hatası' : err.message });
}
