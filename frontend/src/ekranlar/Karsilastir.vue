<script setup>
import { onMounted, ref, watch } from 'vue';
import { api, SEHIR_RENK, sayi } from '../api.js';

const props = defineProps({ sehirler: { type: Array, required: true } });

const METRIKLER = [
  { kod: 'gece_endeksi', ad: 'Gece yolculuğunun payı', alan: 'geceEndeksi', birim: '%', aciklama: 'Yolculukların 00:00 ile 05:00 arasına düşen payı' },
  { kod: 'hafta_sonu_orani', ad: 'Hafta sonu yolculuğu', alan: 'haftaSonuOrani', birim: '%', aciklama: 'Hafta sonu bir günün, hafta içi bir güne oranı' },
  { kod: 'sabah_zirve_saati', ad: 'Sabah zirvesi', alan: 'sabahZirveSaati', birim: 'saat', aciklama: 'Hafta içi sabahın en kalabalık saati' },
  { kod: 'aksam_zirve_saati', ad: 'Akşam zirvesi', alan: 'aksamZirveSaati', birim: 'saat', aciklama: 'Hafta içi öğleden sonranın en kalabalık saati' },
  { kod: 'yagmur_etkisi', ad: 'Yağmur etkisi', alan: 'yagmurEtkisi', birim: '%', aciklama: 'Çok yağışlı hafta içi günlerinde yolculuğun kuru günlere göre değişimi' },
  { kod: 'gunluk_ortalama', ad: 'Günlük yolculuk', alan: 'gunlukOrtalama', birim: 'yolcu', aciklama: 'Ortalama günlük yolculuk sayısı' },
];

const s1 = ref(props.sehirler[0]?.kod);
const s2 = ref(props.sehirler[1]?.kod);
const metrik = ref('gece_endeksi');
const sonuc = ref(null);
const ozetler = ref([]);
const hata = ref('');

async function karsilastir() {
  hata.value = '';
  if (s1.value === s2.value) {
    hata.value = 'İki farklı şehir seç.';
    return;
  }
  try {
    sonuc.value = await api.karsilastir(s1.value, s2.value, metrik.value);
  } catch (e) {
    hata.value = e.message;
  }
}

onMounted(async () => {
  try {
    ozetler.value = await Promise.all(props.sehirler.map((s) => api.ozet(s.kod)));
  } catch (e) {
    hata.value = e.message;
  }
  karsilastir();
});

watch([s1, s2, metrik], karsilastir);

const deger = (v, birim) => {
  if (v == null) return '–';
  if (birim === 'saat') return `${String(v).padStart(2, '0')}:00`;
  if (birim === '%') return `%${Number(v).toLocaleString('tr-TR', { maximumFractionDigits: 1 })}`;
  return sayi(v);
};
const aktif = () => METRIKLER.find((m) => m.kod === metrik.value);

</script>

<template>
  <div>
    <section class="bolum acilis">
      <div class="form">
        <label>
          <span class="etiket">Şehir</span>
          <select v-model="s1"><option v-for="s in sehirler" :key="s.kod" :value="s.kod">{{ s.ad }}</option></select>
        </label>
        <span class="ile">ile</span>
        <label>
          <span class="etiket">Şehir</span>
          <select v-model="s2"><option v-for="s in sehirler" :key="s.kod" :value="s.kod">{{ s.ad }}</option></select>
        </label>
        <label class="genis">
          <span class="etiket">Neye göre</span>
          <select v-model="metrik"><option v-for="m in METRIKLER" :key="m.kod" :value="m.kod">{{ m.ad }}</option></select>
        </label>
      </div>

      <div v-if="hata" class="hata">{{ hata }}</div>

      <template v-if="sonuc && !hata">
        <div class="karsi">
          <div v-for="s in [sonuc.sehir1, sonuc.sehir2]" :key="s.sehirKod" :style="{ '--renk': SEHIR_RENK[s.sehirKod] }">
            <span class="buyuk sayi">{{ deger(s.deger, aktif().birim) }}</span>
            <span class="kim"><i></i>{{ s.sehirAd }}</span>
          </div>
        </div>
      </template>
    </section>

    <section class="bolum">
      <div class="bolum-bas">
        <div>
          <h2>Üç şehir yan yana</h2>
          <h3>Ocak ile Haziran 2024 arasının ortalamaları</h3>
        </div>
      </div>
      <table>
        <thead>
          <tr>
            <th></th>
            <th v-for="o in ozetler" :key="o.sehirKod" class="sag"><span class="rozet" :class="o.sehirKod">{{ o.sehirAd }}</span></th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="m in METRIKLER" :key="m.kod" :class="{ aktif: m.kod === metrik }" @click="metrik = m.kod">
            <td>{{ m.ad }}<small>{{ m.aciklama }}</small></td>
            <td v-for="o in ozetler" :key="o.sehirKod" class="sag sayi">{{ deger(o[m.alan], m.birim) }}</td>
          </tr>
        </tbody>
      </table>
    </section>
  </div>
</template>

<style scoped>
.acilis { padding-bottom: 36px; }
.form { display: flex; align-items: flex-end; gap: 14px; flex-wrap: wrap; margin-bottom: 34px; }
.form label { display: flex; flex-direction: column; }
.ile { padding-bottom: 10px; color: var(--soluk); }
.genis { min-width: 220px; }
.hata { margin-bottom: 20px; }
.karsi { display: flex; gap: 64px; flex-wrap: wrap; }
.karsi > div { display: flex; flex-direction: column; gap: 4px; }
.buyuk { font-size: clamp(2.6rem, 6vw, 4.2rem); font-weight: 700; line-height: 1; color: var(--renk); }
.kim { display: inline-flex; align-items: center; gap: 8px; color: var(--soluk); }
.kim i { width: 22px; height: 6px; border-radius: 3px; background: var(--renk); }
td small { display: block; color: var(--soluk); font-size: 0.8rem; }
tbody tr { cursor: pointer; }
tbody tr:hover td { background: var(--yuzey); }
tr.aktif td { background: rgba(47, 175, 224, 0.08); }
td.sayi { font-size: 1.05rem; font-weight: 600; }
</style>
