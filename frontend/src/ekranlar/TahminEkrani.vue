<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import Grafik from '../bilesenler/Grafik.vue';
import { api, SEHIR_RENK, sayi } from '../api.js';

const props = defineProps({ sehirler: { type: Array, required: true } });

const yarin = new Date(Date.now() + 86400000).toISOString().slice(0, 10);
const kod = ref(props.sehirler[0]?.kod);
const istasyonlar = ref([]);
const istasyonId = ref(null);
const tarih = ref(yarin);
const sonuc = ref(null);
const model = ref(null);
const hata = ref('');
const bekliyor = ref(false);

watch(kod, async () => {
  istasyonlar.value = await api.istasyonlar(kod.value).catch(() => []);
  istasyonId.value = istasyonlar.value[0]?.istasyon_id ?? null;
}, { immediate: true });

onMounted(async () => {
  model.value = await api.model().catch(() => null);
});

async function tahminEt() {
  hata.value = '';
  bekliyor.value = true;
  try {
    sonuc.value = await api.tahmin({ istasyon_id: istasyonId.value, tarih: tarih.value });
  } catch (e) {
    hata.value = e.message;
    sonuc.value = null;
  } finally {
    bekliyor.value = false;
  }
}

const grafik = computed(() => {
  const s = sonuc.value?.saatler || [];
  const renk = SEHIR_RENK[sonuc.value?.istasyon?.sehir_kod] || '#2fafe0';
  return {
    labels: s.map((x) => String(x.saat).padStart(2, '0')),
    datasets: [
      { type: 'bar', label: 'Tahmin', data: s.map((x) => x.tahmini_yolcu), backgroundColor: renk + 'cc', borderRadius: 3, yAxisID: 'y' },
      { type: 'line', label: 'Tipik', data: s.map((x) => x.tipik_yolcu), borderColor: '#ececee', borderDash: [4, 4], pointRadius: 0, yAxisID: 'y' },
      { type: 'line', label: 'Sıcaklık (°C)', data: s.map((x) => x.sicaklik_c ?? null), borderColor: '#7d808a', pointRadius: 0, tension: 0.4, yAxisID: 'y2' },
    ],
  };
});

const grafikSecenek = {
  scales: {
    y2: { position: 'right', grid: { display: false }, beginAtZero: false, ticks: { font: { family: 'JetBrains Mono' }, color: '#7d808a' } },
  },
};

const kaynakAdi = (k) => (/open-meteo/i.test(k || '') ? 'Hava tahmini' : /veritaban/i.test(k || '') ? 'Geçmiş ölçüm' : 'Varsayılan değerler');

const yagisliSaat = computed(() => (sonuc.value?.saatler || []).filter((s) => (s.yagis_mm || 0) > 0.2).length);
</script>

<template>
  <div class="izgara">
    <div class="kart arac">
      <div>
        <div class="etiket">Şehir</div>
        <select v-model="kod">
          <option v-for="s in sehirler" :key="s.kod" :value="s.kod">{{ s.ad }}</option>
        </select>
      </div>
      <div class="genis">
        <div class="etiket">İstasyon</div>
        <select v-model="istasyonId">
          <option v-for="i in istasyonlar" :key="i.istasyon_id" :value="i.istasyon_id">{{ i.ad }} · {{ i.bolge }}</option>
        </select>
      </div>
      <div>
        <div class="etiket">Tarih</div>
        <input v-model="tarih" type="date" />
      </div>
      <button class="ana" :disabled="!istasyonId || bekliyor" @click="tahminEt">{{ bekliyor ? 'Hesaplanıyor…' : 'Tahmin et' }}</button>
    </div>

    <div v-if="hata" class="hata">{{ hata }}</div>

    <div v-if="sonuc" class="izgara">
      <div class="izgara uc">
        <div class="kart">
          <div class="etiket">Toplam tahmin</div>
          <div class="buyuk sayi">{{ sayi(sonuc.toplam_tahmin) }}</div>
          <div class="not">yolcu · {{ sonuc.tarih }}</div>
        </div>
        <div class="kart">
          <div class="etiket">Hava kaynağı</div>
          <div class="orta">{{ kaynakAdi(sonuc.hava_kaynagi) }}</div>
          <div class="not">{{ yagisliSaat ? `${yagisliSaat} saat yağışlı` : 'yağış beklenmiyor' }}</div>
        </div>
        <div class="kart">
          <div class="etiket">Özel gün</div>
          <div class="orta">{{ sonuc.ozel_gun ? 'Evet' : 'Hayır' }}</div>
          <div class="not">resmî tatil ve özel günler</div>
        </div>
      </div>
      <div class="kart">
        <h2>{{ sonuc.istasyon.ad }} · saatlik tahmin</h2>
        <h3>Çubuk: modelin tahmini · kesikli çizgi: o saatin tipik değeri</h3>
        <Grafik tur="bar" :veri="grafik" :secenekler="grafikSecenek" :yukseklik="320" />
      </div>
    </div>

    <div v-if="model" class="kart">
      <h2>Model bilgisi</h2>
      <table>
        <tbody>
          <tr><td class="not">Model</td><td>{{ model.model_turu }}</td></tr>
          <tr><td class="not">Eğitim / test</td><td class="sayi">{{ model.egitim_donemi }} · {{ model.test_donemi }}</td></tr>
          <tr><td class="not">Test R²</td><td class="sayi">{{ model.test_r2?.toFixed(3) }}</td></tr>
          <tr><td class="not">Test MAE</td><td class="sayi">{{ model.test_mae?.toFixed(1) }} yolcu/saat (tipik değerle {{ model.referans_mae?.toFixed(1) }})</td></tr>
          <tr><td class="not">Özellikler</td><td>{{ (model.ozellikler || []).join(', ') }}</td></tr>
        </tbody>
      </table>
    </div>
  </div>
</template>

<style scoped>
.arac { display: flex; align-items: end; gap: 14px; flex-wrap: wrap; }
.genis { flex: 1; min-width: 240px; }
.genis select { width: 100%; }
.buyuk { font-size: 1.9rem; font-weight: 600; margin: 4px 0; }
.orta { font-size: 1rem; font-weight: 600; margin: 8px 0 4px; }
h3 { margin: 2px 0 12px; }
</style>
