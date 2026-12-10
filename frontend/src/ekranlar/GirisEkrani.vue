<script setup>
import { ref } from 'vue';
import { girisYap } from '../api.js';

const eposta = ref('');
const sifre = ref('');
const hata = ref('');
const bekliyor = ref(false);

const demolar = [
  { ad: 'Admin', rol: 'her şey', eposta: 'cagan.simsek@datatlas.dev', sifre: 'demo_admin_123' },
  { ad: 'Analist', rol: '3 şehir', eposta: 'cinar.mizrak@datatlas.dev', sifre: 'demo_analist_123' },
  { ad: 'İstanbul yetkilisi', rol: 'sadece İstanbul', eposta: 'harun.aydemir@datatlas.dev', sifre: 'demo_ist_123' },
  { ad: 'NYC yetkilisi', rol: 'sadece New York', eposta: 'john.cagan@datatlas.dev', sifre: 'demo_nyc_123' },
];

async function gonder() {
  hata.value = '';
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
  <div class="sayfa">
    <div class="kutu kart">
      <img src="/logo.svg" alt="" class="isaret" />
      <div class="logo">Dat<span>ATLAS</span></div>
      <p class="not">İstanbul · New York · San Francisco toplu ulaşım platformu</p>
      <form @submit.prevent="gonder">
        <label class="etiket">E-posta</label>
        <input v-model="eposta" type="email" autocomplete="username" required />
        <label class="etiket">Şifre</label>
        <input v-model="sifre" type="password" autocomplete="current-password" required />
        <button class="ana" :disabled="bekliyor">{{ bekliyor ? 'Giriş yapılıyor…' : 'Giriş yap' }}</button>
      </form>
      <div v-if="hata" class="hata">{{ hata }}</div>
      <div class="demolar">
        <div class="etiket">Demo kullanıcılar</div>
        <button v-for="d in demolar" :key="d.eposta" type="button" class="demo" @click="doldur(d)">
          <b>{{ d.ad }}</b><span>{{ d.rol }}</span>
        </button>
      </div>
    </div>
  </div>
</template>

<style scoped>
.sayfa { min-height: 100vh; display: grid; place-items: center; padding: 24px; }
.kutu { width: 100%; max-width: 400px; display: flex; flex-direction: column; gap: 14px; }
.isaret { width: 120px; height: auto; margin-bottom: 2px; }
.logo { font-family: var(--baslik-font); font-size: 1.8rem; font-weight: 700; letter-spacing: -0.02em; }
.logo span { color: var(--vurgu); }
form { display: flex; flex-direction: column; gap: 6px; }
form button { margin-top: 10px; }
.demolar { display: flex; flex-direction: column; gap: 6px; border-top: 1px solid var(--cizgi); padding-top: 12px; }
.demo { display: flex; justify-content: space-between; text-align: left; }
.demo span { color: var(--soluk); font-size: 0.85rem; }
</style>
