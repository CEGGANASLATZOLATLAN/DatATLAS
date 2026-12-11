<script setup>
import { computed, onMounted, ref } from 'vue';
import Grafik from '../bilesenler/Grafik.vue';
import { api, SEHIR_RENK, GUNLER, sayi } from '../api.js';
import { saatYaz } from '../dil.js';

const props = defineProps({ sehirler: { type: Array, required: true } });

const hava = ref({});
const ritim = ref({});
const profil = ref({});
const hata = ref('');

const HAVA_ACIKLAMA = {
  0: 'açık', 1: 'az bulutlu', 2: 'parçalı bulutlu', 3: 'kapalı', 45: 'sisli', 48: 'sisli',
  51: 'çisenti', 53: 'çisenti', 55: 'çisenti', 61: 'hafif yağmur', 63: 'yağmurlu', 65: 'kuvvetli yağmur',
  71: 'hafif kar', 73: 'karlı', 75: 'yoğun kar', 80: 'sağanak', 81: 'sağanak', 82: 'kuvvetli sağanak', 95: 'gök gürültülü',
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

const sirali = computed(() => [...props.sehirler].sort((a, b) => b.gunluk_ortalama - a.gunluk_ortalama));
const enBuyuk = computed(() => sirali.value[0]?.gunluk_ortalama || 1);

const zirveler = computed(() => {
  const z = {};
  for (const [k, satirlar] of Object.entries(profil.value)) {
    if (!satirlar?.length) continue;
    const en = satirlar.reduce((a, b) => (b.ortalama_yolcu > a.ortalama_yolcu ? b : a));
    const toplam = satirlar.reduce((t, s) => t + s.ortalama_yolcu, 0) || 1;
    z[k] = { saat: en.saat, pay: (100 * en.ortalama_yolcu) / toplam };
  }
  return z;
});


const profilGrafik = computed(() => ({
  labels: Array.from({ length: 24 }, (_, i) => String(i).padStart(2, '0')),
  datasets: Object.entries(profil.value).map(([k, satirlar]) => {
    const toplam = satirlar.reduce((t, s) => t + s.ortalama_yolcu, 0) || 1;
    return {
      label: k,
      data: satirlar.map((s) => +((100 * s.ortalama_yolcu) / toplam).toFixed(2)),
      borderColor: SEHIR_RENK[k],
      backgroundColor: SEHIR_RENK[k],
      borderWidth: 2.5,
      tension: 0.35,
      pointRadius: 0,
    };
  }),
}));

const profilNotlari = computed(() =>
  Object.entries(zirveler.value).map(([k, z]) => ({
    x: String(z.saat).padStart(2, '0'),
    y: +z.pay.toFixed(2),
    metin: '',
    renk: SEHIR_RENK[k],
  })),
);

const ritimGrafik = computed(() => ({
  labels: GUNLER,
  datasets: Object.entries(ritim.value).map(([k, satirlar]) => ({
    label: k,
    data: satirlar.map((s) => s.haftalik_ortalamaya_gore_yuzde),
    borderColor: SEHIR_RENK[k],
    backgroundColor: SEHIR_RENK[k],
    borderWidth: 2.5,
    tension: 0.3,
    pointRadius: 3,
  })),
}));

const ritimSecenek = {
  scales: { y: { beginAtZero: false, ticks: { callback: (v) => `%${v}` } } },
  plugins: { tooltip: { callbacks: { label: (c) => ` ${c.dataset.label}: haftalık ortalamanın %${c.raw}'i` } } },
};
const profilSecenek = {
  scales: { y: { ticks: { callback: (v) => `%${v}` } } },
  plugins: { tooltip: { callbacks: { title: (c) => `${c[0].label}:00`, label: (c) => ` ${c.dataset.label}: günün %${c.raw}'i` } } },
};
</script>

<template>
  <div>
    <div v-if="hata" class="hata">{{ hata }}</div>

    <section class="bolum">
      <div class="hatlar">
        <div v-for="s in sirali" :key="s.kod" class="hat" :style="{ '--renk': SEHIR_RENK[s.kod] }">
          <div class="hat-ad">
            <h2>{{ s.ad }}</h2>
            <p class="not">
              {{ s.istasyon_sayisi }} istasyon<template v-if="hava[s.kod]">, şu an {{ Math.round(hava[s.kod].sicaklik_c) }} °C {{ HAVA_ACIKLAMA[hava[s.kod].hava_kodu] || '' }}</template>
            </p>
          </div>
          <div class="hat-cizgi">
            <span class="serit" :style="{ width: Math.max(4, (100 * s.gunluk_ortalama) / enBuyuk) + '%' }"><i></i><i></i></span>
          </div>
          <div class="hat-sayi">
            <span class="sayi">{{ sayi(s.gunluk_ortalama) }}</span>
            <span class="not">yolculuk / gün</span>
          </div>
        </div>
      </div>
    </section>

    <section class="bolum izgara iki">
      <div>
        <div class="bolum-bas">
          <div>
            <h2>Gün içinde yolculuk</h2>
            <h3>Hafta içi bir günün yolculuklarının saatlere dağılımı</h3>
          </div>
        </div>
        <Grafik :veri="profilGrafik" :secenekler="profilSecenek" :notlar="profilNotlari" :yukseklik="300" />
        <div class="lejant">
          <span v-for="s in sirali" :key="s.kod" class="rozet" :class="s.kod">{{ s.ad }}<template v-if="zirveler[s.kod]">, zirve {{ saatYaz(zirveler[s.kod].saat) }}</template></span>
        </div>
      </div>
      <div>
        <div class="bolum-bas">
          <div>
            <h2>Hafta boyunca</h2>
            <h3>Her günün yolculuğu, haftalık ortalamaya göre</h3>
          </div>
        </div>
        <Grafik :veri="ritimGrafik" :secenekler="ritimSecenek" :yukseklik="300" />
        <div class="lejant"><span v-for="s in sirali" :key="s.kod" class="rozet" :class="s.kod">{{ s.ad }}</span></div>
      </div>
    </section>
  </div>
</template>

<style scoped>
.acilis { padding-top: 8px; padding-bottom: 44px; }

.hatlar { display: flex; flex-direction: column; gap: 30px; }
.hat { display: grid; grid-template-columns: minmax(150px, 220px) 1fr minmax(150px, auto); align-items: center; gap: 28px; }
.hat-ad h2 { font-size: 1.25rem; }
.hat-ad .not { margin-top: 2px; }
.hat-cizgi { position: relative; height: 22px; display: flex; align-items: center; }
.hat-cizgi::before { content: ''; position: absolute; left: 0; right: 0; height: 2px; background: var(--cizgi); }
.serit { position: relative; display: block; height: 10px; border-radius: 6px; background: var(--renk); }
.serit i { position: absolute; top: 50%; width: 18px; height: 18px; margin-top: -9px; border-radius: 50%; background: var(--zemin); border: 4px solid var(--renk); }
.serit i:first-child { left: -4px; }
.serit i:last-child { right: -4px; }
.hat-sayi { display: flex; flex-direction: column; align-items: flex-end; }
.hat-sayi .sayi { font-size: 1.9rem; font-weight: 700; line-height: 1.1; }

.lejant { display: flex; gap: 8px; flex-wrap: wrap; margin-top: 12px; }

@media (max-width: 760px) {
  .hat { grid-template-columns: 1fr; gap: 10px; }
  .hat-sayi { align-items: flex-start; }
}
</style>
