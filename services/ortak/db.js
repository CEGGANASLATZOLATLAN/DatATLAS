import pg from 'pg';
import { ayarlar } from './ayarlar.js';

pg.types.setTypeParser(20, (v) => Number(v));
pg.types.setTypeParser(1700, (v) => Number(v));
pg.types.setTypeParser(1082, (v) => v);

export const havuz = new pg.Pool({ ...ayarlar.db, max: 10 });

export async function yetkiyleSorgula(kimlik, sql, parametreler = []) {
  const istemci = await havuz.connect();
  try {
    await istemci.query('BEGIN');
    await istemci.query("SELECT set_config('app.rol', $1, true), set_config('app.sehir_id', $2, true)", [
      kimlik.rol,
      kimlik.sehir_id == null ? '' : String(kimlik.sehir_id),
    ]);
    const sonuc = await istemci.query(sql, parametreler);
    await istemci.query('COMMIT');
    return sonuc.rows;
  } catch (hata) {
    await istemci.query('ROLLBACK').catch(() => {});
    throw hata;
  } finally {
    istemci.release();
  }
}

export const ANALIST = { rol: 'analist', sehir_id: null };
