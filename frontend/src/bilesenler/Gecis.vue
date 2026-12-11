<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue';

const props = defineProps({
  duraklar: { type: Array, required: true },
  kalkis: { type: Number, required: true },
});
const emit = defineEmits(['git']);

const kap = ref(null);
const p = ref(0);
let kare = 0;

const sakin = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;

function olc() {
  kare = 0;
  const r = kap.value?.getBoundingClientRect();
  if (!r) return;
  const yol = r.height - window.innerHeight;
  p.value = Math.min(1, Math.max(0, yol > 0 ? -r.top / yol : 0));
}

function kaydir() {
  if (!kare) kare = requestAnimationFrame(olc);
}

onMounted(() => {
  window.addEventListener('scroll', kaydir, { passive: true });
  window.addEventListener('resize', kaydir);
  olc();
});
onBeforeUnmount(() => {
  window.removeEventListener('scroll', kaydir);
  window.removeEventListener('resize', kaydir);
  if (kare) cancelAnimationFrame(kare);
});

const n = computed(() => props.duraklar.length);
const konum = (i) => (n.value > 1 ? (100 * i) / (n.value - 1) : 50);
const yumusak = (t) => (t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2);
const ilerleme = computed(() => (sakin ? (p.value > 0.5 ? 1 : 0) : yumusak(Math.min(1, Math.max(0, (p.value - 0.12) / 0.76)))));
const tren = computed(() => konum(props.kalkis) + (konum(props.kalkis + 1) - konum(props.kalkis)) * ilerleme.value);
const hedef = computed(() => props.kalkis + 1);

function durum(i) {
  if (i < props.kalkis) return 'gecildi';
  if (i === props.kalkis) return ilerleme.value < 0.98 ? 'kalkis' : 'gecildi';
  if (i === hedef.value) return ilerleme.value > 0.98 ? 'vardi' : 'hedef';
  return '';
}
</script>

<template>
  <section ref="kap" class="gecis" aria-hidden="false">
    <div class="yapiskan">
      <div class="hat">
        <div class="ray"><div class="dolu" :style="{ width: tren + '%' }"></div></div>
        <button
          v-for="(d, i) in duraklar" :key="d.id" class="durak" :class="durum(i)"
          :style="{ left: konum(i) + '%' }" @click="emit('git', d.id)"
        >
          <i></i><span>{{ d.ad }}</span>
        </button>
        <span class="tren" :style="{ left: tren + '%' }"></span>
      </div>
      <div class="marka">Dat<b>ATLAS</b></div>
    </div>
  </section>
</template>

<style scoped>
.gecis { position: relative; height: 320vh; }
.yapiskan {
  position: sticky; top: 0; height: 100vh;
  display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 72px;
  overflow: hidden;
}
.hat { position: relative; width: min(78vw, 880px); height: 70px; }
.ray { position: absolute; left: 0; right: 0; top: 13px; height: 8px; border-radius: 4px; background: var(--cizgi-guclu); }
.dolu { height: 100%; border-radius: 4px; background: var(--vurgu); }

.durak {
  position: absolute; top: 0; transform: translateX(-50%);
  display: flex; flex-direction: column; align-items: center; gap: 14px;
  padding: 0; border: none; border-radius: 0; background: none; cursor: pointer;
  color: var(--silik); font-family: var(--baslik-font); font-weight: 600; font-size: 0.95rem; white-space: nowrap;
  transition: color 0.3s ease;
}
.durak:hover { border: none; color: var(--murekkep); }
.durak i {
  width: 34px; height: 34px; border-radius: 50%; box-sizing: border-box;
  background: var(--zemin); border: 6px solid var(--cizgi-guclu);
  transition: border-color 0.3s ease, transform 0.3s ease;
}
.durak.gecildi, .durak.kalkis { color: var(--soluk); }
.durak.gecildi i, .durak.kalkis i { border-color: var(--vurgu); }
.durak.hedef { color: var(--murekkep); }
.durak.hedef i { border-color: var(--soluk); transform: scale(1.12); }
.durak.vardi { color: var(--murekkep); }
.durak.vardi i { border-color: var(--vurgu); transform: scale(1.2); }
.durak:focus-visible { outline: none; }
.durak:focus-visible i { box-shadow: 0 0 0 3px var(--zemin), 0 0 0 5px var(--vurgu); }

.tren {
  position: absolute; top: 17px; width: 46px; height: 0; transform: translate(-50%, -50%);
  pointer-events: none;
}
.tren::before {
  content: ''; position: absolute; left: 50%; top: 0; transform: translate(-50%, -50%);
  width: 46px; height: 22px; border-radius: 11px; background: var(--murekkep);
  box-shadow: 0 0 0 5px var(--zemin), 0 0 26px rgba(47, 175, 224, 0.55);
}
.tren::after {
  content: ''; position: absolute; left: 50%; top: 0; transform: translate(-50%, -50%);
  width: 28px; height: 6px; border-radius: 3px; background: var(--vurgu);
}

.marka {
  font-family: var(--baslik-font); font-weight: 800;
  font-size: clamp(2.6rem, 8vw, 6.4rem); letter-spacing: -0.045em; line-height: 1;
  color: var(--murekkep);
}
.marka b { color: var(--vurgu); font-weight: inherit; }

@media (max-width: 760px) {
  .durak span { display: none; }
  .durak.hedef span, .durak.vardi span { display: block; }
  .yapiskan { gap: 48px; }
}
</style>
