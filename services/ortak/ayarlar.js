import { readFileSync, existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const KOK = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');

function envOku() {
  const dosya = path.join(KOK, '.env');
  const degerler = {};
  if (!existsSync(dosya)) return degerler;
  for (const satir of readFileSync(dosya, 'utf8').split('\n')) {
    const temiz = satir.trim();
    if (!temiz || temiz.startsWith('#') || !temiz.includes('=')) continue;
    const i = temiz.indexOf('=');
    degerler[temiz.slice(0, i).trim()] = temiz.slice(i + 1).trim();
  }
  return degerler;
}

const env = { ...envOku(), ...process.env };

export const ayarlar = {
  kok: KOK,
  db: {
    host: env.PGHOST || 'localhost',
    port: Number(env.PGPORT || 5432),
    database: env.POSTGRES_DB || 'datatlas',
    user: env.API_DB_USER || 'datatlas_api',
    password: env.API_DB_PASSWORD || 'api_demo_123',
  },
  gatewayPort: Number(env.GATEWAY_PORT || 3000),
  soapPort: Number(env.SOAP_PORT || 8001),
  soapUrl: env.SOAP_URL || `http://localhost:${env.SOAP_PORT || 8001}/rapor?wsdl`,
  grpcAdres: env.GRPC_ADRES || `localhost:${env.GRPC_PORT || 50051}`,
  jwtAnahtar: env.JWT_GIZLI_ANAHTAR || 'datatlas-demo-anahtar-degistir',
  jwtSure: env.JWT_SURE || '8h',
};
