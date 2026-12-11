import { Router } from 'express';
import { girisYap, tokenGerekli, rolGerekli } from './kimlik.js';
import * as sehirler from './bilesenler/sehirler.js';
import * as istasyonlar from './bilesenler/istasyonlar.js';
import { tahminYap } from './surecler/tahminSureci.js';
import * as rapor from './surecler/raporSureci.js';
import { tahminServisi } from './entegrasyon/grpcIstemci.js';
import { raporServisi } from './entegrasyon/soapIstemci.js';
import { openMeteo } from './entegrasyon/openMeteo.js';
import { havuz, yetkiyleSorgula } from '../../ortak/db.js';

export const rotalar = Router();

rotalar.get('/saglik', async (_i, y) => {
  const kontrol = async (f) => { try { await f(); return 'ayakta'; } catch { return 'ulaşılamıyor'; } };
  const [veritabani, grpc, soap] = await Promise.all([
    kontrol(() => havuz.query('SELECT 1')),
    kontrol(() => tahminServisi.modelBilgisi()),
    kontrol(async () => { if (!(await raporServisi.hazirMi())) throw new Error(); }),
  ]);
  const hepsi = [veritabani, grpc, soap].every((d) => d === 'ayakta');
  y.status(hepsi ? 200 : 503).json({ gateway: 'ayakta', veritabani, tahmin_grpc: grpc, rapor_soap: soap });
});

rotalar.post('/giris', async (i, y) => {
  y.json(await girisYap(i.body?.eposta, i.body?.sifre));
});

rotalar.use(tokenGerekli);

rotalar.get('/ben', (i, y) => y.json(i.kimlik));

rotalar.get('/sehirler', async (i, y) => y.json(await sehirler.sehirleriListele(i.kimlik)));

rotalar.get('/sehirler/:kod/saatlik-profil', async (i, y) => {
  y.json(await sehirler.saatlikProfil(i.kimlik, i.params.kod, i.query.gun_tipi || 'hafta_ici'));
});

rotalar.get('/sehirler/:kod/haftalik-ritim', async (i, y) => {
  y.json(await sehirler.haftalikRitim(i.kimlik, i.params.kod));
});

rotalar.get('/sehirler/:kod/istasyonlar', async (i, y) => {
  y.json(await istasyonlar.istasyonlariListele(i.kimlik, i.params.kod));
});

rotalar.get('/sehirler/:kod/hava', async (i, y) => {
  const s = await sehirler.sehirGetir(i.kimlik, i.params.kod);
  y.json(await openMeteo.guncel(s));
});

rotalar.get('/istasyonlar/:id', async (i, y) => {
  y.json(await istasyonlar.istasyonDetay(i.kimlik, i.params.id));
});

rotalar.get('/anomaliler', async (i, y) => y.json(await sehirler.anomaliler(i.kimlik)));

rotalar.get('/sehirler/:kod/ozel-gunler', async (i, y) => y.json(await sehirler.ozelGunler(i.kimlik, i.params.kod)));

rotalar.post('/tahmin', async (i, y) => {
  y.json(await tahminYap(i.kimlik, i.body || {}));
});

rotalar.get('/model', async (_i, y) => y.json(await tahminServisi.modelBilgisi()));

rotalar.get('/rapor/ozet/:kod', async (i, y) => {
  y.json(await rapor.sehirOzeti(i.kimlik, i.params.kod));
});

rotalar.get('/rapor/karsilastir', rolGerekli('admin', 'analist'), async (i, y) => {
  y.json(await rapor.sehirKarsilastir(i.kimlik, i.query));
});

rotalar.get('/kullanicilar', rolGerekli('admin', 'analist'), async (i, y) => {
  y.json(await yetkiyleSorgula(i.kimlik, 'SELECT * FROM atlas.v_kullanici_maskeli ORDER BY kullanici_id'));
});
