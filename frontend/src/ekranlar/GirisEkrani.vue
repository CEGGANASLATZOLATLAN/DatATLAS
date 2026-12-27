<script setup>
import { ref } from 'vue';
import { girisYap } from '../api.js';
import MetroArkaplan from '../bilesenler/MetroArkaplan.vue';

const eposta = ref('');
const sifre = ref('');
const hata = ref('');
const bekliyor = ref(false);

const demolar = [
  { ad: 'Sistem yöneticisi', renkler: ['ist', 'nyc', 'sf'], eposta: 'cagan.simsek@datatlas.dev', sifre: 'demo_admin_123' },
  { ad: 'Veri analisti', renkler: ['ist', 'nyc', 'sf'], eposta: 'cinar.mizrak@datatlas.dev', sifre: 'demo_analist_123' },
  { ad: 'İstanbul sorumlusu', renkler: ['ist'], eposta: 'harun.aydemir@datatlas.dev', sifre: 'demo_ist_123' },
  { ad: 'New York sorumlusu', renkler: ['nyc'], eposta: 'ibrahim.erarslan@datatlas.dev', sifre: 'demo_nyc_123' },
];

async function gonder() {
  hata.value = '';
  if (!eposta.value || !sifre.value) {
    hata.value = 'E-posta ve şifreyi gir.';
    return;
  }
  bekliyor.value = true;
  try {
    await girisYap(eposta.value, sifre.value);
  } catch (e) {
    hata.value = e.message;
  } finally {
    bekliyor.value = false;
  }
}

function doldur(d) {
  eposta.value = d.eposta;
  sifre.value = d.sifre;
  gonder();
}
</script>

<template>
  <main class="giris">
    <MetroArkaplan />
    <div class="ic">
    <div class="ust">
      <img src="/kure.svg" alt="" class="kure" />
      <h1 class="marka">Dat<b>ATLAS</b></h1>
      <div class="sehir-hat" aria-hidden="true">
        <span class="ray"></span>
        <span class="durak ist"><i></i>İstanbul</span>
        <span class="durak nyc"><i></i>New York</span>
        <span class="durak sf"><i></i>San Francisco</span>
      </div>
    </div>

    <form class="form" novalidate @submit.prevent="gonder">
      <label>
        <span class="etiket">E-posta</span>
        <input v-model="eposta" type="email" autocomplete="username" @input="hata = ''" />
      </label>
      <label>
        <span class="etiket">Şifre</span>
        <input v-model="sifre" type="password" autocomplete="current-password" @input="hata = ''" />
      </label>
      <p v-if="hata" class="hata-yazi" role="alert">{{ hata }}</p>
      <button class="ana" :disabled="bekliyor">{{ bekliyor ? 'Giriş yapılıyor…' : 'Giriş yap' }}</button>
    </form>

    <div class="demolar">
      <span class="etiket">Demo kullanıcıyla gir</span>
      <div class="demo-izgara">
        <button v-for="d in demolar" :key="d.eposta" type="button" class="demo" :disabled="bekliyor" @click="doldur(d)">
          <span class="noktalar"><i v-for="r in d.renkler" :key="r" :class="r"></i></span>
          {{ d.ad }}
        </button>
      </div>
    </div>
    </div>
  </main>
</template>

<style scoped>
.giris { min-height: 100vh; display: flex; padding: 48px 20px; }
.ic { position: relative; z-index: 1; margin: auto; display: flex; flex-direction: column; align-items: center; gap: 40px; width: 100%; }
.ust { display: flex; flex-direction: column; align-items: center; }
.kure { width: 120px; height: 120px; animation: gel 0.9s cubic-bezier(0.2, 0.8, 0.2, 1) both; }
.marka {
  margin-top: 22px; font-family: var(--baslik-font); font-weight: 800;
  font-size: clamp(2.6rem, 7vw, 4rem); letter-spacing: -0.045em; line-height: 1;
}
.marka b { color: var(--vurgu); font-weight: inherit; }

.sehir-hat { position: relative; display: flex; justify-content: space-between; width: min(360px, 84vw); margin-top: 30px; padding-top: 0; }
.ray { position: absolute; left: 7px; right: 7px; top: 5px; height: 5px; border-radius: 3px; background: linear-gradient(90deg, var(--ist), var(--nyc), var(--sf)); transform-origin: 0 50%; animation: ciz 1s 0.3s cubic-bezier(0.4, 0, 0.2, 1) both; }
.durak { position: relative; display: flex; flex-direction: column; align-items: center; gap: 8px; font-size: 0.78rem; color: var(--soluk); width: 14px; white-space: nowrap; }
.durak i { width: 15px; height: 15px; border-radius: 50%; background: var(--zemin); border: 3px solid currentColor; }
.durak.ist { color: var(--ist); }
.durak.nyc { color: var(--nyc); }
.durak.sf { color: var(--sf); }
.durak.ist { align-items: flex-start; }
.durak.sf { align-items: flex-end; }

.form { display: flex; flex-direction: column; gap: 14px; width: min(360px, 100%); }
.form label { display: flex; flex-direction: column; }
.form input { width: 100%; padding: 12px 14px; }
.form .ana { margin-top: 6px; padding: 12px; font-size: 1rem; }
.hata-yazi { color: var(--kotu); font-size: 0.88rem; margin: -2px 0 0; }

.demolar { width: min(360px, 100%); display: flex; flex-direction: column; }
.demo-izgara { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
.demo {
  display: flex; align-items: center; gap: 10px; padding: 10px 12px; text-align: left;
  background: rgba(7, 8, 10, 0.7); border-color: var(--cizgi-guclu); font-size: 0.86rem;
}
.demo:hover { border-color: var(--vurgu); }
.noktalar { display: inline-flex; gap: 3px; }
.noktalar i { width: 7px; height: 7px; border-radius: 50%; }
.noktalar .ist { background: var(--ist); }
.noktalar .nyc { background: var(--nyc); }
.noktalar .sf { background: var(--sf); }

@keyframes gel { from { opacity: 0; transform: scale(0.85); } to { opacity: 1; transform: none; } }
@keyframes ciz { from { transform: scaleX(0); } to { transform: scaleX(1); } }
</style>
