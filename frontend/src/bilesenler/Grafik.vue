<script setup>
import { onMounted, onBeforeUnmount, ref, watch } from 'vue';
import Chart from 'chart.js/auto';

const props = defineProps({
  tur: { type: String, default: 'line' },
  veri: { type: Object, required: true },
  secenekler: { type: Object, default: () => ({}) },
  yukseklik: { type: Number, default: 260 },
});

const tuval = ref(null);
let grafik = null;

const temel = {
  locale: 'tr-TR',
  responsive: true,
  maintainAspectRatio: false,
  animation: { duration: 300 },
  interaction: { mode: 'index', intersect: false },
  plugins: {
    legend: { position: 'bottom', labels: { boxWidth: 12, usePointStyle: true, color: '#c9cbd1', font: { family: 'Inter' } } },
    tooltip: { backgroundColor: '#050607', borderColor: '#24262b', borderWidth: 1, titleFont: { family: 'Inter' }, bodyFont: { family: 'JetBrains Mono' } },
  },
  scales: {
    x: { grid: { display: false }, border: { color: '#24262b' }, ticks: { font: { family: 'Inter' }, color: '#9a9ca5' } },
    y: { grid: { color: '#1c1e22' }, border: { display: false }, ticks: { font: { family: 'JetBrains Mono' }, color: '#9a9ca5' }, beginAtZero: true },
  },
};

function birlestir(a, b) {
  const sonuc = { ...a };
  for (const [k, v] of Object.entries(b || {})) {
    sonuc[k] = v && typeof v === 'object' && !Array.isArray(v) ? birlestir(a[k] || {}, v) : v;
  }
  return sonuc;
}

function ciz() {
  grafik?.destroy();
  grafik = new Chart(tuval.value, {
    type: props.tur,
    data: props.veri,
    options: birlestir(temel, props.secenekler),
  });
}

onMounted(ciz);
watch(() => [props.veri, props.secenekler], ciz, { deep: true });
onBeforeUnmount(() => grafik?.destroy());
</script>

<template>
  <div :style="{ height: yukseklik + 'px', position: 'relative' }">
    <canvas ref="tuval"></canvas>
  </div>
</template>
