<script setup>
import { computed, onMounted, ref } from 'vue';
import Grafik from '../bilesenler/Grafik.vue';
import { api, SEHIR_RENK, GUNLER, sayi } from '../api.js';

const props = defineProps({ sehirler: { type: Array, required: true } });

const hava = ref({});
const ritim = ref({});
const profil = ref({});
const hata = ref('');

const HAVA_ACIKLAMA = {
  0: 'açık', 1: 'az bulutlu', 2: 'parçalı bulutlu', 3: 'kapalı', 45: 'sisli', 48: 'sisli',
  51: 'çisenti', 53: 'çisenti', 55: 'çisenti', 61: 'hafif yağmur', 63: 'yağmur', 65: 'kuvvetli yağmur',
  71: 'hafif kar', 73: 'kar', 75: 'yoğun kar', 80: 'sağanak', 81: 'sağanak', 82: 'kuvvetli sağanak', 95: 'gök gürültülü',
};

onMounted(async () => {
  try {
    const kodlar = props.sehirler.map((s) => s.kod);
    const [r, p] = await Promise.all([
      Promise.all(kodlar.map((k) => api.haftalikRitim(k))),
      Promise.all(kodlar.map((k) => api.saatlikProfil(k, 'hafta_ici'))),
    ]);
    kodlar.forEach((k, i) => { ritim.value[k] = r[i]; profil.value[k] = p[i]; });
    for (const k of kodlar) {
      api.hava(k).then((h) => { hava.value[k] = h.simdi; }).catch(() => { hava.value[k] = null; });
    }
  } catch (e) {
    hata.value = e.message;
  }
});

const ritimGrafik = computed(() => ({
  labels: GUNLER,
  datasets: Object.entries(ritim.value).map(([k, satirlar]) => ({
    label: k,
    data: satirlar.map((s) => s.haftalik_ortalamaya_gore_yuzde),
    borderColor: SEHIR_RENK[k],
    backgroundColor: SEHIR_RENK[k],
    tension: 0.3,
  })),
}));

const profilGrafik = computed(() => ({
  labels: Array.from({ length: 24 }, (_, i) => `${String(i).padStart(2, '0')}`),
  datasets: Object.entries(profil.value).map(([k, satirlar]) => {
    const toplam = satirlar.reduce((t, s) => t + s.ortalama_yolcu, 0) || 1;
    return {
      label: k,
      data: satirlar.map((s) => +(100 * s.ortalama_yolcu / toplam).toFixed(2)),
      borderColor: SEHIR_RENK[k],
      backgroundColor: SEHIR_RENK[k] + '22',
      fill: true,
      tension: 0.35,
      pointRadius: 0,
    };
  }),
}));
</script>

<template>
  <div class="izgara">
    <div v-if="hata" class="hata">{{ hata }}</div>

    <div class="izgara uc">
      <div v-for="s in sehirler" :key="s.kod" class="kart sehir">
        <div class="ust">
          <span class="rozet" :class="s.kod">{{ s.kod }}</span>
          <span class="not">{{ s.ulke }}</span>
        </div>
        <h2>{{ s.ad }}</h2>
        <div class="buyuk sayi">{{ sayi(s.gunluk_ortalama) }}</div>
        <div class="not">ortalama günlük yolcu · {{ s.istasyon_sayisi }} istasyon</div>
        <div class="hava">
          <template v-if="hava[s.kod]">
            <span class="sayi">{{ hava[s.kod].sicaklik_c }}°C</span>
            <span>{{ HAVA_ACIKLAMA[hava[s.kod].hava_kodu] || '' }}</span>
            <span class="not">şu an</span>
          </template>
          <span v-else-if="hava[s.kod] === null" class="not">hava bilgisi alınamadı</span>
          <span v-else class="not">hava yükleniyor…</span>
        </div>
      </div>
    </div>

    <div class="izgara iki">
      <div class="kart">
        <h2>Hafta içi saatlik nabız</h2>
        <h3>Günlük yolcunun saatlere dağılımı (%)</h3>
        <Grafik :veri="profilGrafik" :secenekler="{ plugins: { tooltip: { callbacks: { label: (c) => `${c.dataset.label}: %${c.raw}` } } } }" />
      </div>
      <div class="kart">
        <h2>Haftalık ritim</h2>
        <h3>Haftalık ortalamaya göre (%)</h3>
        <Grafik :veri="ritimGrafik" :secenekler="{ scales: { y: { beginAtZero: false } } }" />
      </div>
    </div>
  </div>
</template>

<style scoped>
.sehir { display: flex; flex-direction: column; gap: 4px; }
.ust { display: flex; justify-content: space-between; align-items: center; }
.buyuk { font-size: 1.9rem; font-weight: 600; margin-top: 6px; }
.hava { display: flex; gap: 10px; align-items: baseline; margin-top: 10px; padding-top: 10px; border-top: 1px dashed var(--cizgi); }
h3 { margin: 2px 0 12px; }
</style>
