import path from 'node:path';
import grpc from '@grpc/grpc-js';
import protoLoader from '@grpc/proto-loader';
import { ayarlar } from '../../../ortak/ayarlar.js';

const tanim = protoLoader.loadSync(path.join(ayarlar.kok, 'proto', 'tahmin.proto'), {
  keepCase: true,
  longs: Number,
  defaults: true,
});
const paket = grpc.loadPackageDefinition(tanim).datatlas.tahmin;
const istemci = new paket.TahminServisi(ayarlar.grpcAdres, grpc.credentials.createInsecure());

function cagir(metod, istek) {
  return new Promise((coz, reddet) => {
    istemci[metod](istek, { deadline: Date.now() + 10000 }, (hata, yanit) => {
      if (!hata) return coz(yanit);
      const e = new Error(`tahmin servisi: ${hata.details || hata.message}`);
      e.durum = hata.code === grpc.status.NOT_FOUND ? 404
        : hata.code === grpc.status.INVALID_ARGUMENT ? 400 : 503;
      reddet(e);
    });
  });
}

export const tahminServisi = {
  yolcuTahmin: (istek) => cagir('YolcuTahmin', istek),
  gunlukProfil: (istek) => cagir('GunlukProfil', istek),
  modelBilgisi: () => cagir('ModelBilgisi', {}),
};
