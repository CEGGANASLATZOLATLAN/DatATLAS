<script setup>
import { computed, ref, watch } from 'vue';
import Grafik from '../bilesenler/Grafik.vue';
import Harita from '../bilesenler/Harita.vue';
import { api, SEHIR_RENK, sayi } from '../api.js';

const props = defineProps({ sehirler: { type: Array, required: true } });

const kod = ref(props.sehirler[0]?.kod);
const istasyonlar = ref([]);
const hafta_ici = ref([]);
const hafta_sonu = ref([]);
const seciliId = ref(null);
const detay = ref(null);
const filtre = ref('');
const hata = ref('');

const sehir = computed(() => props.sehirler.find((s) => s.kod === kod.value));
const koordinatliMi = computed(() => istasyonlar.value.some((i) => i.lat != null));

async function yukle() {
  hata.value = '';
  seciliId.value = null;
  detay.value = null;
  try {
    const [i, a, b] = await Promise.all([
      api.istasyonlar(kod.value),
      api.saatlikProfil(kod.value, 'hafta_ici'),
      api.saatlikProfil(kod.value, 'hafta_sonu'),
    ]);
    istasyonlar.value = i;
    hafta_ici.value = a;
    hafta_sonu.value = b;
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

const liste = computed(() => {
  const f = filtre.value.trim().toLocaleLowerCase('tr');
  return istasyonlar.value
    .filter((i) => !f || i.ad.toLocaleLowerCase('tr').includes(f) || (i.bolge || '').toLocaleLowerCase('tr').includes(f))
    .slice(0, 25);
});

const profilGrafik = computed(() => ({
  labels: Array.from({ length: 24 }, (_, i) => String(i).padStart(2, '0')),
  datasets: [
    { label: 'Hafta içi', data: hafta_ici.value.map((s) => s.ortalama_yolcu), borderColor: SEHIR_RENK[kod.value], backgroundColor: SEHIR_RENK[kod.value], tension: 0.35, pointRadius: 0 },
    { label: 'Hafta sonu', data: hafta_sonu.value.map((s) => s.ortalama_yolcu), borderColor: '#9a9ca5', backgroundColor: '#9a9ca5', borderDash: [5, 4], tension: 0.35, pointRadius: 0 },
  ],
}));

const gunlukGrafik = computed(() => {
  const g = detay.value?.gunluk_yolcu || [];
  const degerler = g.map((x) => x.yolcu);
  const ortalama = degerler.map((_, k) => {
    const pencere = degerler.slice(Math.max(0, k - 3), Math.min(degerler.length, k + 4));
    return Math.round(pencere.reduce((t, v) => t + v, 0) / pencere.length);
  });
  const renk = SEHIR_RENK[kod.value];
  return {
    labels: g.map((x) => x.tarih.slice(5)),
    datasets: [
      { label: '7 günlük ortalama', data: ortalama, borderColor: renk, backgroundColor: renk + '22', fill: true, borderWidth: 2.5, pointRadius: 0, tension: 0.35 },
      { label: 'Günlük', data: degerler, borderColor: renk + '55', backgroundColor: renk + '55', borderWidth: 1, pointRadius: 0, tension: 0.2 },
    ],
  };
});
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
      <div class="not" v-if="sehir">{{ sehir.istasyon_sayisi }} istasyon · ortalama {{ sayi(sehir.gunluk_ortalama) }} yolcu/gün</div>
    </div>

    <div v-if="hata" class="hata">{{ hata }}</div>

    <div class="izgara iki">
      <div class="kart">
        <h2>İstasyon haritası</h2>
        <h3>Renk açıldıkça günlük yolcu artıyor (şehrin istasyonları arasındaki sıraya göre)</h3>
        <Harita v-if="sehir" :merkez="[sehir.lat, sehir.lon]" :noktalar="istasyonlar" :secili-id="seciliId" @sec="sec" />
        <p v-if="istasyonlar.length && !koordinatliMi" class="not">
          İBB verisinde istasyon koordinatı yok; istasyonları listeden seç.
        </p>
      </div>
      <div class="kart">
        <h2>Saatlik nabız</h2>
        <h3>Ortalama yolcu, hafta içi ve hafta sonu</h3>
        <Grafik :veri="profilGrafik" :yukseklik="420" />
      </div>
    </div>

    <div class="izgara iki">
      <div class="kart">
        <div class="baslik-satir">
          <h2>En yoğun istasyonlar</h2>
          <input v-model="filtre" placeholder="istasyon ya da bölge ara" />
        </div>
        <table>
          <thead><tr><th>İstasyon</th><th>Bölge</th><th>Hat</th><th class="sag">Yolcu/gün</th></tr></thead>
          <tbody>
            <tr v-for="i in liste" :key="i.istasyon_id" class="secilebilir" :class="{ secili: i.istasyon_id === seciliId }" @click="sec(i.istasyon_id)">
              <td>{{ i.ad }}</td>
              <td class="not">{{ i.bolge }}</td>
              <td class="not">{{ (i.hatlar || []).join(', ') }}</td>
              <td class="sag sayi">{{ sayi(i.gunluk_ortalama) }}</td>
            </tr>
          </tbody>
        </table>
      </div>

      <div class="kart">
        <template v-if="detay">
          <h2>{{ detay.ad }}</h2>
          <h3>{{ detay.bolge }} · {{ detay.ulasim_turu }}</h3>
          <div class="zirveler">
            <div v-for="(satirlar, tip) in detay.zirve_saatleri" :key="tip">
              <div class="etiket">{{ tip === 'hafta_ici' ? 'Hafta içi zirve' : 'Hafta sonu zirve' }}</div>
              <div v-for="z in satirlar" :key="z.saat" class="zirve">
                <span class="sayi">{{ String(z.saat).padStart(2, '0') }}:00</span>
                <span class="sayi">{{ sayi(z.ortalama_yolcu) }}</span>
                <span class="not">%{{ z.gunun_payi_yuzde }}</span>
              </div>
            </div>
          </div>
          <Grafik :veri="gunlukGrafik" :yukseklik="220" :secenekler="{ scales: { x: { ticks: { maxTicksLimit: 8 } }, y: { beginAtZero: false } } }" />
        </template>
        <p v-else class="not">Detay için haritadan ya da listeden bir istasyon seç.</p>
      </div>
    </div>
  </div>
</template>

<style scoped>
.arac { display: flex; align-items: end; justify-content: space-between; gap: 16px; }
.baslik-satir { display: flex; justify-content: space-between; align-items: center; gap: 12px; margin-bottom: 10px; }
h3 { margin: 2px 0 12px; }
.zirveler { display: grid; grid-template-columns: 1fr 1fr; gap: 16px; margin-bottom: 14px; }
.zirve { display: flex; gap: 12px; padding: 3px 0; }
</style>
