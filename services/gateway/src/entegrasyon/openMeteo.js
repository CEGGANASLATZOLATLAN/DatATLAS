const ADRES = 'https://api.open-meteo.com/v1/forecast';
const ONBELLEK_SURE_MS = 10 * 60 * 1000;
const onbellek = new Map();

async function getir(parametreler) {
  const url = `${ADRES}?${new URLSearchParams(parametreler)}`;
  const kayit = onbellek.get(url);
  if (kayit && Date.now() - kayit.zaman < ONBELLEK_SURE_MS) return kayit.veri;

  let yanit;
  try {
    yanit = await fetch(url, { signal: AbortSignal.timeout(8000) });
  } catch {
    const e = new Error('Open-Meteo servisine ulaşılamadı (internet bağlantısını kontrol et)');
    e.durum = 502;
    throw e;
  }
  if (!yanit.ok) {
    const e = new Error(`Open-Meteo ${yanit.status} döndü`);
    e.durum = 502;
    throw e;
  }
  const veri = await yanit.json();
  onbellek.set(url, { zaman: Date.now(), veri });
  return veri;
}

export const openMeteo = {
  async guncel(sehir) {
    const v = await getir({
      latitude: sehir.lat,
      longitude: sehir.lon,
      timezone: sehir.saat_dilimi,
      current: 'temperature_2m,precipitation,weather_code,wind_speed_10m',
      hourly: 'temperature_2m,precipitation',
      forecast_days: 2,
    });
    return {
      sehir_kod: sehir.kod,
      kaynak: 'open-meteo.com',
      simdi: {
        zaman: v.current.time,
        sicaklik_c: v.current.temperature_2m,
        yagis_mm: v.current.precipitation,
        hava_kodu: v.current.weather_code,
        ruzgar_kmh: v.current.wind_speed_10m,
      },
      saatlik: v.hourly.time.map((zaman, i) => ({
        zaman,
        sicaklik_c: v.hourly.temperature_2m[i],
        yagis_mm: v.hourly.precipitation[i],
      })),
    };
  },

  async gunlukSaatlik(sehir, tarih) {
    const v = await getir({
      latitude: sehir.lat,
      longitude: sehir.lon,
      timezone: sehir.saat_dilimi,
      hourly: 'temperature_2m,precipitation',
      start_date: tarih,
      end_date: tarih,
    });
    return v.hourly.time.map((zaman, i) => ({
      saat: Number(zaman.slice(11, 13)),
      sicaklik_c: v.hourly.temperature_2m[i] ?? 15,
      yagis_mm: v.hourly.precipitation[i] ?? 0,
    }));
  },
};
