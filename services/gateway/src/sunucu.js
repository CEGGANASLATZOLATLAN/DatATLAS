import express from 'express';
import cors from 'cors';
import { ayarlar } from '../../ortak/ayarlar.js';
import { rotalar } from './rotalar.js';
import { hataYakalayici } from './hatalar.js';

const app = express();

app.use(cors());
app.use(express.json());
app.use((istek, yanit, sonraki) => {
  const baslangic = Date.now();
  yanit.on('finish', () => {
    console.log(`${istek.method} ${istek.originalUrl} → ${yanit.statusCode} (${Date.now() - baslangic} ms)`);
  });
  sonraki();
});

app.use('/api', rotalar);
app.use((_istek, yanit) => yanit.status(404).json({ hata: 'böyle bir uç nokta yok' }));
app.use(hataYakalayici);

app.listen(ayarlar.gatewayPort, () => {
  console.log(`DatATLAS gateway: http://localhost:${ayarlar.gatewayPort}/api`);
  console.log(`  tahmin (gRPC): ${ayarlar.grpcAdres}`);
  console.log(`  rapor (SOAP):  ${ayarlar.soapUrl}`);
});
