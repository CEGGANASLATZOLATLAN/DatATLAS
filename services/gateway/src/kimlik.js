import jwt from 'jsonwebtoken';
import { havuz } from '../../ortak/db.js';
import { ayarlar } from '../../ortak/ayarlar.js';
import { gecersiz, yetkisiz, yasak } from './hatalar.js';

export async function girisYap(eposta, sifre) {
  if (!eposta || !sifre) throw gecersiz('eposta ve sifre gerekli');
  const { rows } = await havuz.query(`
    SELECT k.kullanici_id, k.ad_soyad, k.rol, k.sehir_id, s.kod AS sehir_kod
    FROM atlas.kullanici k
    LEFT JOIN atlas.sehir s ON s.sehir_id = k.sehir_id
    WHERE k.eposta = $1 AND k.aktif AND k.sifre_hash = crypt($2, k.sifre_hash)`, [eposta, sifre]);
  if (!rows.length) throw yetkisiz('e-posta ya da şifre hatalı');
  const k = rows[0];
  const yuk = { sub: k.kullanici_id, ad: k.ad_soyad, rol: k.rol, sehir_id: k.sehir_id, sehir_kod: k.sehir_kod };
  const token = jwt.sign(yuk, ayarlar.jwtAnahtar, { expiresIn: ayarlar.jwtSure });
  return { token, kullanici: yuk };
}

export function tokenGerekli(istek, _yanit, sonraki) {
  const [tur, token] = (istek.headers.authorization || '').split(' ');
  if (tur !== 'Bearer' || !token) return sonraki(yetkisiz('Authorization: Bearer <token> başlığı gerekli'));
  try {
    const yuk = jwt.verify(token, ayarlar.jwtAnahtar);
    istek.kimlik = { id: yuk.sub, ad: yuk.ad, rol: yuk.rol, sehir_id: yuk.sehir_id, sehir_kod: yuk.sehir_kod };
    sonraki();
  } catch {
    sonraki(yetkisiz('token geçersiz ya da süresi dolmuş'));
  }
}

export const rolGerekli = (...roller) => (istek, _yanit, sonraki) =>
  roller.includes(istek.kimlik?.rol) ? sonraki() : sonraki(yasak(`bu işlem için gereken rol: ${roller.join(' / ')}`));
