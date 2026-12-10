<script setup>
import { onMounted, ref } from 'vue';
import { api, sayi } from '../api.js';

const props = defineProps({ sehirler: { type: Array, required: true } });

const METRIKLER = [
  { kod: 'gece_endeksi', ad: 'Gece endeksi' },
  { kod: 'hafta_sonu_orani', ad: 'Hafta sonu oranı' },
  { kod: 'sabah_zirve_saati', ad: 'Sabah zirve saati' },
  { kod: 'aksam_zirve_saati', ad: 'Akşam zirve saati' },
  { kod: 'yagmur_etkisi', ad: 'Yağmur etkisi' },
  { kod: 'gunluk_ortalama', ad: 'Günlük ortalama yolcu' },
];

const s1 = ref(props.sehirler[0]?.kod);
const s2 = ref(props.sehirler[1]?.kod);
const metrik = ref('gece_endeksi');
const sonuc = ref(null);
const ozetler = ref([]);
const hata = ref('');

async function karsilastir() {
  hata.value = '';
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

const deger = (v, birim) => (birim === 'saat' ? `${String(v).padStart(2, '0')}:00` : birim === '%' ? `%${v}` : sayi(v));
</script>

<template>
  <div class="izgara">
    <div class="kart arac">
      <div>
        <div class="etiket">Şehir 1</div>
        <select v-model="s1"><option v-for="s in sehirler" :key="s.kod" :value="s.kod">{{ s.ad }}</option></select>
      </div>
      <div>
        <div class="etiket">Şehir 2</div>
        <select v-model="s2"><option v-for="s in sehirler" :key="s.kod" :value="s.kod">{{ s.ad }}</option></select>
      </div>
      <div>
        <div class="etiket">Metrik</div>
        <select v-model="metrik"><option v-for="m in METRIKLER" :key="m.kod" :value="m.kod">{{ m.ad }}</option></select>
      </div>
      <button class="ana" @click="karsilastir">Karşılaştır</button>
    </div>

    <div v-if="hata" class="hata">{{ hata }}</div>

    <div v-if="sonuc" class="kart sonuc">
      <div class="etiket">{{ sonuc.aciklama }}</div>
      <div class="kiyas">
        <div v-for="s in [sonuc.sehir1, sonuc.sehir2]" :key="s.sehirKod">
          <span class="rozet" :class="s.sehirKod">{{ s.sehirKod }}</span>
          <div class="buyuk sayi">{{ deger(s.deger, sonuc.birim) }}</div>
          <div class="not">{{ s.sehirAd }}</div>
        </div>
      </div>
      <p class="yorum">{{ sonuc.yorum }}</p>
    </div>

    <div class="kart">
      <h2>Şehir özetleri</h2>
      <h3>Ocak – Haziran 2024 ortalamaları</h3>
      <table>
        <thead>
          <tr><th>Şehir</th><th class="sag">Yolcu/gün</th><th class="sag">Gece endeksi</th><th class="sag">Hafta sonu oranı</th><th class="sag">Sabah zirvesi</th><th class="sag">Akşam zirvesi</th><th class="sag">Yağmur etkisi</th></tr>
        </thead>
        <tbody>
          <tr v-for="o in ozetler" :key="o.sehirKod">
            <td><span class="rozet" :class="o.sehirKod">{{ o.sehirKod }}</span> {{ o.sehirAd }}</td>
            <td class="sag sayi">{{ sayi(o.gunlukOrtalama) }}</td>
            <td class="sag sayi">%{{ o.geceEndeksi }}</td>
            <td class="sag sayi">%{{ o.haftaSonuOrani }}</td>
            <td class="sag sayi">{{ String(o.sabahZirveSaati).padStart(2, '0') }}:00</td>
            <td class="sag sayi">{{ String(o.aksamZirveSaati).padStart(2, '0') }}:00</td>
            <td class="sag sayi">%{{ o.yagmurEtkisi }}</td>
          </tr>
        </tbody>
      </table>
    </div>
  </div>
</template>

<style scoped>
.arac { display: flex; align-items: end; gap: 14px; flex-wrap: wrap; }
.sonuc { display: flex; flex-direction: column; gap: 12px; }
.kiyas { display: grid; grid-template-columns: 1fr 1fr; gap: 16px; }
.buyuk { font-size: 2.2rem; font-weight: 600; margin: 6px 0 2px; }
.yorum { margin: 0; font-size: 1.05rem; border-top: 1px dashed var(--cizgi); padding-top: 12px; }
h3 { margin: 2px 0 12px; }
</style>
