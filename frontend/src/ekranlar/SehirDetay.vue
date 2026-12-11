<script setup>
import { computed, ref, watch } from 'vue';
import Grafik from '../bilesenler/Grafik.vue';
import Harita from '../bilesenler/Harita.vue';
import { api, SEHIR_RENK, sayi } from '../api.js';
import { saatYaz } from '../dil.js';

const props = defineProps({ sehirler: { type: Array, required: true } });

const kod = ref(props.sehirler[0]?.kod);
const istasyonlar = ref([]);
const haftaIci = ref([]);
const haftaSonu = ref([]);
const ozelGunler = ref([]);
const seciliId = ref(null);
const detay = ref(null);
const filtre = ref('');
const hata = ref('');

const sehir = computed(() => props.sehirler.find((s) => s.kod === kod.value));
const renk = computed(() => SEHIR_RENK[kod.value]);

async function yukle() {
  hata.value = '';
  seciliId.value = null;
  detay.value = null;
  try {
    const [i, a, b, o] = await Promise.all([
      api.istasyonlar(kod.value),
      api.saatlikProfil(kod.value, 'hafta_ici'),
      api.saatlikProfil(kod.value, 'hafta_sonu'),
      api.ozelGunler(kod.value).catch(() => []),
    ]);
    istasyonlar.value = i;
    haftaIci.value = a;
    haftaSonu.value = b;
    ozelGunler.value = o;
  } catch (e) {
    hata.value = e.message;
  }
}

async function sec(id) {
  seciliId.value = id;
  try {
    detay.value = await api.istasyon(id);
  } catch (e) {
    hata.value = e.message;
  }
}

watch(kod, yukle, { immediate: true });

const enCok = computed(() => Math.max(1, ...istasyonlar.value.map((i) => i.gunluk_ortalama || 0)));

const zirve = (satirlar) => (satirlar.length ? satirlar.reduce((a, b) => (b.ortalama_yolcu > a.ortalama_yolcu ? b : a)) : null);


const liste = computed(() => {
  const f = filtre.value.trim().toLocaleLowerCase('tr');
  return istasyonlar.value
    .filter((i) => !f || i.ad.toLocaleLowerCase('tr').includes(f) || (i.bolge || '').toLocaleLowerCase('tr').includes(f))
    .slice(0, 20);
});

const profilGrafik = computed(() => ({
  labels: Array.from({ length: 24 }, (_, i) => String(i).padStart(2, '0')),
  datasets: [
    { label: 'Hafta içi', data: haftaIci.value.map((s) => s.ortalama_yolcu), borderColor: renk.value, backgroundColor: renk.value + '1f', fill: true, borderWidth: 2.5, tension: 0.35, pointRadius: 0 },
    { label: 'Hafta sonu', data: haftaSonu.value.map((s) => s.ortalama_yolcu), borderColor: '#8e919a', backgroundColor: '#8e919a', borderDash: [5, 4], borderWidth: 2, tension: 0.35, pointRadius: 0 },
  ],
}));

const profilNotlari = computed(() => {
  const zi = zirve(haftaIci.value);
  const zs = zirve(haftaSonu.value);
  const n = [];
  if (zi) n.push({ x: String(zi.saat).padStart(2, '0'), y: zi.ortalama_yolcu, metin: saatYaz(zi.saat), renk: renk.value });
  if (zs) n.push({ x: String(zs.saat).padStart(2, '0'), y: zs.ortalama_yolcu, metin: saatYaz(zs.saat), renk: '#8e919a' });
  return n;
});

const gunlukGrafik = computed(() => {
  const g = detay.value?.gunluk_yolcu || [];
  const degerler = g.map((x) => x.yolcu);
  const ortalama = degerler.map((_, k) => {
    const pencere = degerler.slice(Math.max(0, k - 3), Math.min(degerler.length, k + 4));
    return Math.round(pencere.reduce((t, v) => t + v, 0) / pencere.length);
  });
  return {
    labels: g.map((x) => x.tarih.slice(5)),
    datasets: [
      { label: '7 günlük ortalama', data: ortalama, borderColor: renk.value, backgroundColor: renk.value + '1f', fill: true, borderWidth: 2.5, pointRadius: 0, tension: 0.35 },
      { label: 'Günlük', data: degerler, borderColor: renk.value + '50', borderWidth: 1, pointRadius: 0, tension: 0.2 },
    ],
  };
});

const KISA = {
  'Ramazan Bayramı': 'Ramazan Bayramı', 'Kurban Bayramı': 'Kurban Bayramı', 'Ulusal Egemenlik ve Çocuk Bayramı': '23 Nisan',
  'Emek ve Dayanışma Günü': '1 Mayıs', "Atatürk'ü Anma, Gençlik ve Spor Bayramı": '19 Mayıs', 'Yılbaşı': 'Yılbaşı',
  "New Year's Day": 'Yılbaşı', 'Martin Luther King Jr. Day': 'MLK Günü', "Presidents' Day": 'Başkanlar Günü',
  'Memorial Day': 'Memorial Day', 'Juneteenth': 'Juneteenth',
};

const gunNotlari = computed(() => {
  const etiketler = new Set((detay.value?.gunluk_yolcu || []).map((x) => x.tarih.slice(5)));
  const gruplar = [];
  for (const o of ozelGunler.value) {
    const tarih = String(o.tarih).slice(0, 10);
    const kok = o.ad.replace(/ (Arifesi|\d+\. gün)$/, '');
    const taban = o.tur === 'anomali' ? 'sapma' : KISA[kok] || kok;
    const son = gruplar.at(-1);
    const gun = new Date(`${tarih}T12:00:00`);
    if (son && son.taban === taban && (gun - son.sonGun) / 864e5 <= 1.01) {
      son.sonGun = gun;
      continue;
    }
    gruplar.push({ taban, ilk: tarih.slice(5), sonGun: gun, anomali: o.tur === 'anomali' });
  }
  return gruplar
    .filter((g) => etiketler.has(g.ilk))
    .map((g, i) => ({ tur: 'cizgi', x: g.ilk, metin: g.taban, renk: g.anomali ? '#f06a5d' : '#8e919a', kat: i % 3 }));
});


const gunlukSecenek = { layout: { padding: { top: 48 } }, scales: { x: { ticks: { maxTicksLimit: 7 } }, y: { beginAtZero: false } } };
</script>

<template>
  <div>
    <div v-if="hata" class="hata">{{ hata }}</div>

    <section class="bolum acilis">
      <div v-if="sehirler.length > 1" class="sehir-sec" role="tablist">
        <button
          v-for="s in sehirler" :key="s.kod" role="tab" :aria-selected="kod === s.kod"
          :class="{ secili: kod === s.kod }" :style="{ '--renk': SEHIR_RENK[s.kod] }" @click="kod = s.kod"
        >
          <i></i>{{ s.ad }}
        </button>
      </div>
    </section>

    <section class="harita-bolum">
      <Harita
        v-if="sehir" :merkez="[sehir.lat, sehir.lon]" :noktalar="istasyonlar"
        :secili-id="seciliId" :yukseklik="540" @sec="sec"
      />
    </section>

    <section class="bolum izgara iki">
      <div>
        <div class="bolum-bas">
          <div>
            <h2>En kalabalık istasyonlar</h2>
            <h3>Günlük ortalama yolculuk</h3>
          </div>
          <input v-model="filtre" class="ara" placeholder="İstasyon ya da ilçe ara" aria-label="İstasyon ara" />
        </div>
        <ol class="sira">
          <li v-for="i in liste" :key="i.istasyon_id" :class="{ secili: i.istasyon_id === seciliId }">
            <button @click="sec(i.istasyon_id)">
              <span class="ad">{{ i.ad }}<small>{{ i.bolge }}<template v-if="i.hatlar?.length">, {{ i.hatlar.join(', ') }}</template></small></span>
              <span class="cubuk"><span :style="{ width: (100 * i.gunluk_ortalama) / enCok + '%', background: renk }"></span></span>
              <span class="sayi">{{ sayi(i.gunluk_ortalama) }}</span>
            </button>
          </li>
        </ol>
      </div>

      <div>
        <template v-if="detay">
          <div class="bolum-bas">
            <div>
              <h2>{{ detay.ad }}</h2>
              <h3>{{ detay.bolge }}, {{ detay.ulasim_turu }}</h3>
            </div>
          </div>
          <Grafik :veri="gunlukGrafik" :secenekler="gunlukSecenek" :notlar="gunNotlari" :yukseklik="280" />
          <div class="lejant">
            <span class="anahtar"><i :style="{ background: renk }"></i>7 günlük ortalama</span>
            <span class="anahtar"><i class="ince" :style="{ background: renk }"></i>Günlük</span>
            <span class="anahtar"><i class="kesik"></i>Tatil</span>
            <span class="anahtar"><i class="kesik kirmizi"></i>Olağan dışı sapma</span>
          </div>
        </template>
        <template v-else>
          <div class="bolum-bas">
            <div>
              <h2>Saat saat {{ sehir?.ad }}</h2>
              <h3>Ortalama yolculuk, hafta içi ve hafta sonu</h3>
            </div>
          </div>
          <Grafik :veri="profilGrafik" :notlar="profilNotlari" :yukseklik="300" />
          <div class="lejant">
            <span class="anahtar"><i :style="{ background: renk }"></i>Hafta içi</span>
            <span class="anahtar"><i class="kesik gri"></i>Hafta sonu</span>
          </div>
        </template>
      </div>
    </section>
  </div>
</template>

<style scoped>
.acilis { padding-bottom: 8px; }
.sehir-sec { display: flex; gap: 8px; flex-wrap: wrap; margin-bottom: 20px; }
.sehir-sec button { display: flex; align-items: center; gap: 9px; border-radius: 999px; padding: 7px 15px 7px 11px; color: var(--soluk); font-family: var(--baslik-font); font-weight: 600; }
.sehir-sec button i { width: 22px; height: 6px; border-radius: 3px; background: var(--renk); opacity: 0.5; }
.sehir-sec button.secili { color: var(--murekkep); border-color: var(--renk); }
.sehir-sec button.secili i { opacity: 1; }

.harita-bolum { padding-bottom: 36px; }
.harita-alt { margin-top: 10px; }

.ara { width: 220px; }

.sira { list-style: none; margin: 0; padding: 0; counter-reset: sira; }
.sira li { counter-increment: sira; border-bottom: 1px solid var(--cizgi); }
.sira button {
  width: 100%; display: grid; grid-template-columns: 26px minmax(0, 1fr) 90px 76px; align-items: center; gap: 12px;
  background: none; border: none; border-radius: 0; padding: 10px 4px; text-align: left; color: var(--murekkep);
}
.sira button::before { content: counter(sira); color: var(--silik); font-size: 0.8rem; font-variant-numeric: tabular-nums; }
.sira button:hover { background: var(--yuzey); }
.sira li.secili button { background: rgba(47, 175, 224, 0.08); }
.ad { display: flex; flex-direction: column; min-width: 0; font-weight: 500; }
.ad small { color: var(--soluk); font-weight: 400; font-size: 0.8rem; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.cubuk { height: 6px; background: var(--cizgi); border-radius: 3px; overflow: hidden; }
.cubuk span { display: block; height: 100%; border-radius: 3px; }
.sira .sayi { text-align: right; font-weight: 600; }

.zirve { margin: -4px 0 14px; color: var(--soluk); }
.lejant { display: flex; gap: 18px; flex-wrap: wrap; margin-top: 12px; font-size: 0.85rem; color: var(--soluk); }
.anahtar { display: inline-flex; align-items: center; gap: 7px; }
.anahtar i { width: 18px; height: 3px; border-radius: 2px; }
.anahtar i.ince { height: 1px; opacity: 0.6; }
.anahtar i.kesik { height: 0; border-top: 1px dashed var(--soluk); }
.anahtar i.kesik.gri { border-top: 2px dashed var(--soluk); }
.anahtar i.kesik.kirmizi { border-top-color: var(--kotu); }
.ipucu { margin-top: 18px; }
</style>
