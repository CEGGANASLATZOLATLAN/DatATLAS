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

const renk = computed(() => SEHIR_RENK[sonuc.value?.istasyon?.sehir_kod] || '#2fafe0');
const saatler = computed(() => sonuc.value?.saatler || []);
const zirve = computed(() => (saatler.value.length ? saatler.value.reduce((a, b) => (b.tahmini_yolcu > a.tahmini_yolcu ? b : a)) : null));


const kaynakAdi = (k) => (/open-meteo/i.test(k || '') ? 'hava tahmini' : /veritaban/i.test(k || '') ? 'o günün ölçülmüş havası' : 'mevsim ortalaması');

const grafik = computed(() => ({
  labels: saatler.value.map((x) => String(x.saat).padStart(2, '0')),
  datasets: [
    { type: 'bar', label: 'Tahmin', data: saatler.value.map((x) => x.tahmini_yolcu), backgroundColor: renk.value, borderRadius: 3, yAxisID: 'y', order: 2 },
    { type: 'line', label: 'Tipik', data: saatler.value.map((x) => x.tipik_yolcu), borderColor: '#ececee', borderDash: [4, 4], borderWidth: 1.5, pointRadius: 0, yAxisID: 'y', order: 1 },
    { type: 'line', label: 'Sıcaklık', data: saatler.value.map((x) => x.sicaklik_c ?? null), borderColor: '#5d6069', borderWidth: 1.5, pointRadius: 0, tension: 0.4, yAxisID: 'y2', order: 0 },
  ],
}));

const notlar = computed(() => (zirve.value ? [{ x: String(zirve.value.saat).padStart(2, '0'), y: zirve.value.tahmini_yolcu, metin: sayi(zirve.value.tahmini_yolcu), renk: renk.value }] : []));

const grafikSecenek = {
  scales: {
    y2: { position: 'right', grid: { display: false }, border: { display: false }, beginAtZero: false, ticks: { color: '#5d6069', callback: (v) => `${v}°` } },
  },
  plugins: { tooltip: { callbacks: { title: (c) => `${c[0].label}:00` } } },
};

</script>

<template>
  <div>
    <section class="bolum acilis">
      <form class="form" @submit.prevent="tahminEt">
        <label>
          <span class="etiket">Şehir</span>
          <select v-model="kod">
            <option v-for="s in sehirler" :key="s.kod" :value="s.kod">{{ s.ad }}</option>
          </select>
        </label>
        <label class="genis">
          <span class="etiket">İstasyon</span>
          <select v-model="istasyonId">
            <option v-for="i in istasyonlar" :key="i.istasyon_id" :value="i.istasyon_id">{{ i.ad }}, {{ i.bolge }}</option>
          </select>
        </label>
        <label>
          <span class="etiket">Tarih</span>
          <input v-model="tarih" type="date" />
        </label>
        <button class="ana" :disabled="!istasyonId || bekliyor">{{ bekliyor ? 'Hesaplanıyor…' : 'Tahmin et' }}</button>
      </form>

      <div v-if="hata" class="hata">{{ hata }}</div>

    </section>

    <section v-if="sonuc" class="bolum">
      <div class="bolum-bas">
        <div>
          <h2>{{ sonuc.istasyon.ad }}, toplam {{ sayi(sonuc.toplam_tahmin) }} yolculuk</h2>
          <h3>Hava bilgisi: {{ kaynakAdi(sonuc.hava_kaynagi) }}</h3>
        </div>
      </div>
      <Grafik tur="bar" :veri="grafik" :secenekler="grafikSecenek" :notlar="notlar" :yukseklik="340" />
      <div class="lejant">
        <span class="anahtar"><i class="kare" :style="{ background: renk }"></i>Tahmin edilen yolculuk</span>
        <span class="anahtar"><i class="kesik"></i>O saatin tipik değeri</span>
        <span class="anahtar"><i class="gri"></i>Sıcaklık (sağ eksen)</span>
      </div>
    </section>

  </div>
</template>

<style scoped>
.acilis { padding-bottom: 8px; }
.form { display: flex; align-items: flex-end; gap: 14px; flex-wrap: wrap; margin-bottom: 34px; }
.form label { display: flex; flex-direction: column; }
.genis { flex: 1; min-width: 240px; }
.genis select { width: 100%; }
.hata { margin-bottom: 20px; }
.lejant { display: flex; gap: 18px; flex-wrap: wrap; margin-top: 12px; font-size: 0.85rem; color: var(--soluk); }
.anahtar { display: inline-flex; align-items: center; gap: 7px; }
.anahtar i { width: 18px; height: 2px; border-radius: 2px; }
.anahtar i.kare { width: 11px; height: 11px; border-radius: 2px; }
.anahtar i.kesik { height: 0; border-top: 2px dashed var(--murekkep); }
.anahtar i.gri { background: #5d6069; }
</style>
