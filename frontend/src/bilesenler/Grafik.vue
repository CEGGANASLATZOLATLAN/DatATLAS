<script setup>
import { onMounted, onBeforeUnmount, ref, watch } from 'vue';
import Chart from 'chart.js/auto';

const props = defineProps({
  tur: { type: String, default: 'line' },
  veri: { type: Object, required: true },
  secenekler: { type: Object, default: () => ({}) },
  yukseklik: { type: Number, default: 260 },
  notlar: { type: Array, default: () => [] },
});

const tuval = ref(null);
let grafik = null;

const GOVDE = "'Inter', system-ui, sans-serif";
const BASLIK = "'Montserrat', 'Inter', sans-serif";

const temel = {
  locale: 'tr-TR',
  responsive: true,
  maintainAspectRatio: false,
  animation: { duration: 250 },
  interaction: { mode: 'index', intersect: false },
  layout: { padding: { top: 22 } },
  plugins: {
    legend: { display: false },
    tooltip: {
      backgroundColor: '#050607', borderColor: '#2c2f35', borderWidth: 1, padding: 10, cornerRadius: 8,
      titleFont: { family: BASLIK, weight: '600' }, bodyFont: { family: GOVDE }, boxPadding: 4,
    },
  },
  scales: {
    x: { grid: { display: false }, border: { color: '#2c2f35' }, ticks: { font: { family: GOVDE, size: 11 }, color: '#8e919a', maxRotation: 0 } },
    y: { grid: { color: '#16181c' }, border: { display: false }, ticks: { font: { family: GOVDE, size: 11 }, color: '#5d6069' }, beginAtZero: true },
  },
};

function birlestir(a, b) {
  const sonuc = { ...a };
  for (const [k, v] of Object.entries(b || {})) {
    sonuc[k] = v && typeof v === 'object' && !Array.isArray(v) ? birlestir(a[k] || {}, v) : v;
  }
  return sonuc;
}

const notEklentisi = {
  id: 'notlar',
  afterDatasetsDraw(chart) {
    const { ctx, chartArea, scales } = chart;
    const notlar = chart.options.plugins.notlar?.liste || [];
    ctx.save();
    for (const n of notlar) {
      const x = scales.x.getPixelForValue(n.x);
      if (!Number.isFinite(x) || x < chartArea.left - 1 || x > chartArea.right + 1) continue;
      const renk = n.renk || '#8e919a';
      if (n.tur === 'cizgi') {
        ctx.strokeStyle = renk;
        ctx.globalAlpha = 0.55;
        ctx.setLineDash([3, 4]);
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.moveTo(x, chartArea.top);
        ctx.lineTo(x, chartArea.bottom);
        ctx.stroke();
        ctx.setLineDash([]);
        ctx.globalAlpha = 1;
        ctx.fillStyle = renk;
        ctx.font = `500 11px ${GOVDE}`;
        const genislik = ctx.measureText(n.metin).width;
        const tx = Math.min(Math.max(x - genislik / 2, chartArea.left), chartArea.right - genislik);
        ctx.fillText(n.metin, tx, chartArea.top - 8 - (n.kat || 0) * 13);
      } else {
        const y = scales.y.getPixelForValue(n.y);
        ctx.fillStyle = renk;
        ctx.beginPath();
        ctx.arc(x, y, 4, 0, Math.PI * 2);
        ctx.fill();
        ctx.strokeStyle = '#07080a';
        ctx.lineWidth = 2;
        ctx.stroke();
        if (!n.metin) continue;
        ctx.font = `700 12px ${BASLIK}`;
        const genislik = ctx.measureText(n.metin).width;
        const tx = Math.min(Math.max(x - genislik / 2, chartArea.left), chartArea.right - genislik);
        ctx.fillText(n.metin, tx, y - 11 - (n.kat || 0) * 15);
      }
    }
    ctx.restore();
  },
};

function ciz() {
  grafik?.destroy();
  grafik = new Chart(tuval.value, {
    type: props.tur,
    data: props.veri,
    options: birlestir(temel, birlestir(props.secenekler, { plugins: { notlar: { liste: props.notlar } } })),
    plugins: [notEklentisi],
  });
}

onMounted(ciz);
watch(() => [props.veri, props.secenekler, props.notlar], ciz, { deep: true });
onBeforeUnmount(() => grafik?.destroy());
</script>

<template>
  <div :style="{ height: yukseklik + 'px', position: 'relative' }">
    <canvas ref="tuval"></canvas>
  </div>
</template>
