<script setup>
import { onMounted, onBeforeUnmount, ref, watch } from 'vue';
import L from 'leaflet';

const props = defineProps({
  merkez: { type: Array, required: true },
  noktalar: { type: Array, default: () => [] },
  seciliId: { type: Number, default: null },
  yukseklik: { type: Number, default: 420 },
});
const emit = defineEmits(['sec']);

const DURAKLAR = ['#1f4f63', '#1f7699', '#2fafe0', '#7fd0f0', '#d4f2fd', '#ffffff'];

const kap = ref(null);
let harita = null;
let katman = null;
let lejant = null;

function hex2rgb(h) {
  return [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
}

function gradyan(t) {
  const x = Math.min(1, Math.max(0, t)) * (DURAKLAR.length - 1);
  const i = Math.min(DURAKLAR.length - 2, Math.floor(x));
  const a = hex2rgb(DURAKLAR[i]);
  const b = hex2rgb(DURAKLAR[i + 1]);
  const f = x - i;
  return `rgb(${a.map((v, k) => Math.round(v + (b[k] - v) * f)).join(',')})`;
}

function olcek(noktalar) {
  const degerler = noktalar.map((n) => n.gunluk_ortalama || 0).sort((x, y) => x - y);
  const n = degerler.length;
  const sira = (v) => {
    let lo = 0;
    let hi = n;
    while (lo < hi) {
      const m = (lo + hi) >> 1;
      if (degerler[m] < v) lo = m + 1;
      else hi = m;
    }
    return lo;
  };
  return {
    enKucuk: degerler[0] ?? 0,
    ortanca: degerler[Math.floor((n - 1) / 2)] ?? 0,
    enBuyuk: degerler[n - 1] ?? 0,
    t: (v) => (n > 1 ? sira(v) / (n - 1) : 0.5),
  };
}

function cekirdekSinir(noktalar) {
  const q = (dizi, p) => dizi[Math.min(dizi.length - 1, Math.max(0, Math.round(p * (dizi.length - 1))))];
  const latlar = noktalar.map((n) => n.lat).sort((x, y) => x - y);
  const lonlar = noktalar.map((n) => n.lon).sort((x, y) => x - y);
  return [[q(latlar, 0.03), q(lonlar, 0.03)], [q(latlar, 0.97), q(lonlar, 0.97)]];
}

const sayi = (v) => Math.round(v).toLocaleString('tr-TR');

function lejantCiz(o) {
  lejant?.remove();
  lejant = L.control({ position: 'bottomleft' });
  lejant.onAdd = () => {
    const d = L.DomUtil.create('div', 'lejant');
    d.innerHTML = `<div class="lejant-baslik">Günlük yolculuk</div>
      <div class="lejant-bar" style="background:linear-gradient(90deg,${DURAKLAR.join(',')})"></div>
      <div class="lejant-uclar"><span>${sayi(o.enKucuk)}<small>en az</small></span><span>${sayi(o.ortanca)}<small>ortanca</small></span><span>${sayi(o.enBuyuk)}<small>en çok</small></span></div>`;
    return d;
  };
  lejant.addTo(harita);
}

function ciz(sigdir = false) {
  if (!harita) return;
  katman?.remove();
  katman = L.layerGroup().addTo(harita);
  const konumlu = props.noktalar.filter((n) => n.lat != null && n.lon != null);
  const o = olcek(konumlu);
  const sirali = [...konumlu].sort((x, y) => (x.gunluk_ortalama || 0) - (y.gunluk_ortalama || 0));
  for (const n of sirali) {
    const secili = n.istasyon_id === props.seciliId;
    const renk = gradyan(o.t(n.gunluk_ortalama || 0));
    L.circleMarker([n.lat, n.lon], {
      radius: secili ? 8 : 5,
      color: secili ? '#f2b84b' : 'rgba(0,0,0,0.55)',
      weight: secili ? 2.5 : 0.8,
      fillColor: renk,
      fillOpacity: 0.95,
    })
      .bindTooltip(`<b>${n.ad}</b><br>${sayi(n.gunluk_ortalama || 0)} yolcu/gün`)
      .on('click', () => emit('sec', n.istasyon_id))
      .addTo(katman);
  }
  if (konumlu.length) lejantCiz(o);
  else lejant?.remove();
  if (sigdir) {
    harita.invalidateSize();
    if (konumlu.length) harita.fitBounds(cekirdekSinir(konumlu), { padding: [20, 20] });
    else harita.setView(props.merkez, 11);
  }
}

const CARTO_ANAHTAR = import.meta.env.VITE_CARTO_ANAHTAR;
const OSM_ATIF = '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>';
const ZEMIN = CARTO_ANAHTAR
  ? {
      url: `https://basemaps.cartocdn.com/rastertiles/dark_all/{z}/{x}/{y}{r}.png?key=${CARTO_ANAHTAR}`,
      atif: `${OSM_ATIF} katkıda bulunanlar, &copy; <a href="https://carto.com/attributions">CARTO</a>`,
    }
  : { url: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', atif: `${OSM_ATIF} katkıda bulunanlar` };

onMounted(() => {
  harita = L.map(kap.value, { zoomControl: true, attributionControl: true, scrollWheelZoom: false }).setView(props.merkez, 11);
  L.tileLayer(ZEMIN.url, { attribution: ZEMIN.atif, maxZoom: 18 }).addTo(harita);
  ciz(true);
});

watch(() => [props.noktalar, props.merkez], () => ciz(true));
watch(() => props.seciliId, (id) => {
  ciz(false);
  const n = props.noktalar.find((x) => x.istasyon_id === id);
  if (n && n.lat != null && harita) harita.flyTo([n.lat, n.lon], Math.max(harita.getZoom(), 13), { duration: 0.6 });
});
onBeforeUnmount(() => harita?.remove());
</script>

<template>
  <div ref="kap" class="harita" :style="{ height: yukseklik + 'px' }"></div>
</template>

<style scoped>
.harita { border-radius: 14px; overflow: hidden; border: 1px solid var(--cizgi); }
.harita :deep(.lejant) { background: rgba(7, 8, 10, 0.92); border: 1px solid var(--cizgi); padding: 8px 10px; border-radius: 8px; box-shadow: 0 2px 8px rgba(0, 0, 0, 0.4); font-size: 11px; color: var(--murekkep); min-width: 170px; }
.harita :deep(.lejant-baslik) { font-weight: 600; margin-bottom: 5px; }
.harita :deep(.lejant-bar) { height: 9px; border-radius: 5px; }
.harita :deep(.lejant-uclar) { display: flex; justify-content: space-between; gap: 10px; margin-top: 4px; color: var(--murekkep); font-variant-numeric: tabular-nums; }
.harita :deep(.lejant-uclar span) { display: flex; flex-direction: column; }
.harita :deep(.lejant-uclar span:nth-child(2)) { align-items: center; }
.harita :deep(.lejant-uclar span:last-child) { align-items: flex-end; }
.harita :deep(.lejant-uclar small) { color: var(--soluk); font-size: 10px; }
</style>
