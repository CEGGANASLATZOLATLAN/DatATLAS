<script setup>
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue';
import { oturum, cikisYap, api } from './api.js';
import GirisEkrani from './ekranlar/GirisEkrani.vue';
import GenelBakis from './ekranlar/GenelBakis.vue';
import SehirDetay from './ekranlar/SehirDetay.vue';
import TahminEkrani from './ekranlar/TahminEkrani.vue';
import Karsilastir from './ekranlar/Karsilastir.vue';

const ROL_AD = { admin: 'Admin', analist: 'Analist', sehir_yetkilisi: 'Şehir yetkilisi' };
const ROL_ACIKLAMA = {
  admin: 'Bütün şehirleri ve bütün bölümleri görür, veritabanında her işlemi yapabilir.',
  analist: 'Bütün şehirlerin verisini okur, şehirleri karşılaştırabilir.',
  sehir_yetkilisi: 'Sadece kendi şehrinin verisini görür.',
};

const IKONLAR = {
  genel: 'M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z',
  sehir: 'M12 21s-7-6.2-7-11.5A7 7 0 0 1 19 9.5C19 14.8 12 21 12 21zM12 12.2a2.7 2.7 0 1 0 0-5.4 2.7 2.7 0 0 0 0 5.4z',
  tahmin: 'M3 17l6-6 4 4 8-8M15 7h6v6',
  karsilastir: 'M6 20V10M12 20V4M18 20v-7',
  profil: 'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4 21a8 8 0 0 1 16 0',
  cikis: 'M15 4h4v16h-4M10 8l-4 4 4 4M6 12h10',
};

const sehirler = ref([]);
const sekme = ref('genel');
const hata = ref('');
const menuAcik = ref(false);
const profilAcik = ref(false);
const menuKap = ref(null);

const genisYetki = computed(() => ['admin', 'analist'].includes(oturum.kullanici?.rol));

const sekmeler = computed(() => [
  { id: 'genel', ad: 'Genel bakış', alt: 'Üç şehrin toplu ulaşım nabzı' },
  { id: 'sehir', ad: 'Şehir detayı', alt: 'İstasyon haritası, saatlik yoğunluk ve istasyon detayı' },
  { id: 'tahmin', ad: 'Tahmin', alt: 'İstasyon bazında saatlik yolcu tahmini' },
  ...(genisYetki.value && sehirler.value.length > 1
    ? [{ id: 'karsilastir', ad: 'Karşılaştır', alt: 'Şehirleri aynı metrikler üzerinden karşılaştır' }]
    : []),
]);

const aktif = computed(() => sekmeler.value.find((s) => s.id === sekme.value) || sekmeler.value[0]);
const basHarfler = computed(() =>
  (oturum.kullanici?.ad || '')
    .split(' ')
    .filter(Boolean)
    .slice(0, 2)
    .map((p) => p[0].toLocaleUpperCase('tr'))
    .join(''),
);

function profiliAc() {
  menuAcik.value = false;
  profilAcik.value = true;
}

function cik() {
  menuAcik.value = false;
  profilAcik.value = false;
  cikisYap();
}

function disariTik(e) {
  if (menuAcik.value && menuKap.value && !menuKap.value.contains(e.target)) menuAcik.value = false;
}

function tus(e) {
  if (e.key === 'Escape') {
    menuAcik.value = false;
    profilAcik.value = false;
  }
}

onMounted(() => {
  document.addEventListener('mousedown', disariTik);
  document.addEventListener('keydown', tus);
});
onBeforeUnmount(() => {
  document.removeEventListener('mousedown', disariTik);
  document.removeEventListener('keydown', tus);
});

watch(() => oturum.token, async (token) => {
  sehirler.value = [];
  sekme.value = 'genel';
  hata.value = '';
  if (!token) return;
  try {
    sehirler.value = await api.sehirler();
  } catch (e) {
    hata.value = e.message;
  }
}, { immediate: true });
</script>

<template>
  <GirisEkrani v-if="!oturum.token" />
  <div v-else class="kabuk">
    <footer class="alt-cubuk">
      <div class="sol">
        <button class="ana-link" title="Genel bakış" @click="sekme = 'genel'">
          <img src="/kure.svg" alt="" class="kure" />
          <span class="logo">Dat<b>ATLAS</b></span>
        </button>
      </div>

      <nav>
        <button v-for="s in sekmeler" :key="s.id" :class="{ aktif: sekme === s.id }" @click="sekme = s.id">
          <svg viewBox="0 0 24 24" aria-hidden="true"><path :d="IKONLAR[s.id]" /></svg>
          <span>{{ s.ad }}</span>
        </button>
      </nav>

      <div class="sag">
        <div ref="menuKap" class="menu-kap">
          <button class="avatar" :class="{ acik: menuAcik }" :title="oturum.kullanici?.ad" @click="menuAcik = !menuAcik">
            {{ basHarfler }}
          </button>
          <div v-if="menuAcik" class="menu">
            <div class="menu-kimlik">
              <b>{{ oturum.kullanici?.ad }}</b>
              <span>{{ ROL_AD[oturum.kullanici?.rol] }}<template v-if="oturum.kullanici?.sehir_kod"> · {{ oturum.kullanici.sehir_kod }}</template></span>
            </div>
            <button @click="profiliAc">
              <svg viewBox="0 0 24 24" aria-hidden="true"><path :d="IKONLAR.profil" /></svg>Profil
            </button>
            <button class="tehlike" @click="cik">
              <svg viewBox="0 0 24 24" aria-hidden="true"><path :d="IKONLAR.cikis" /></svg>Çıkış yap
            </button>
          </div>
        </div>
      </div>
    </footer>

    <div class="filigran" aria-hidden="true"></div>

    <main>
      <header v-if="aktif">
        <h1>{{ aktif.ad }}</h1>
        <p>{{ aktif.alt }}</p>
      </header>
      <div v-if="hata" class="hata">{{ hata }}</div>
      <template v-else-if="sehirler.length">
        <GenelBakis v-if="sekme === 'genel'" :sehirler="sehirler" />
        <SehirDetay v-else-if="sekme === 'sehir'" :sehirler="sehirler" />
        <TahminEkrani v-else-if="sekme === 'tahmin'" :sehirler="sehirler" />
        <Karsilastir v-else-if="sekme === 'karsilastir'" :sehirler="sehirler" />
      </template>
      <p v-else class="not">Yükleniyor…</p>
    </main>

    <div v-if="profilAcik" class="perde" @click.self="profilAcik = false">
      <div class="profil kart">
        <button class="kapat" title="Kapat" @click="profilAcik = false">×</button>
        <div class="profil-ust">
          <div class="avatar buyuk">{{ basHarfler }}</div>
          <div>
            <h2>{{ oturum.kullanici?.ad }}</h2>
            <div class="not">{{ ROL_AD[oturum.kullanici?.rol] }}</div>
          </div>
        </div>
        <p class="aciklama">{{ ROL_ACIKLAMA[oturum.kullanici?.rol] }}</p>
        <div class="satir">
          <div class="etiket">Erişebildiği şehirler</div>
          <div class="rozetler">
            <span v-for="s in sehirler" :key="s.kod" class="rozet" :class="s.kod">{{ s.ad }}</span>
          </div>
        </div>
        <div class="satir">
          <div class="etiket">Görebildiği bölümler</div>
          <div class="not">{{ sekmeler.map((s) => s.ad).join(' · ') }}</div>
        </div>
        <button class="cikis-genis" @click="cik">Çıkış yap</button>
      </div>
    </div>
  </div>
</template>

<style scoped>
.kabuk { min-height: 100vh; }

.alt-cubuk {
  position: fixed; left: 0; right: 0; bottom: 0; z-index: 20;
  height: 64px; padding: 0 20px;
  display: grid; grid-template-columns: 1fr auto 1fr; align-items: center;
  background: #040506;
  border-top: 1px solid var(--cizgi);
}
.sol { display: flex; align-items: center; }
.ana-link { display: flex; align-items: center; gap: 10px; border: none; background: none; padding: 6px 8px; border-radius: 8px; color: var(--murekkep); }
.ana-link:hover { background: var(--kart); }
.kure { width: 30px; height: 30px; }
.logo { font-family: var(--baslik-font); font-size: 1.15rem; font-weight: 700; letter-spacing: -0.01em; }
.logo b { color: var(--vurgu); font-weight: inherit; }
.sag { display: flex; justify-content: flex-end; }

nav { display: flex; gap: 4px; height: 100%; }
nav button {
  display: flex; align-items: center; gap: 8px; height: 100%;
  border: none; border-radius: 0; background: none;
  color: var(--soluk); padding: 0 16px; font-family: var(--baslik-font); font-weight: 600; font-size: 0.9rem;
  position: relative;
}
nav button:hover { color: var(--murekkep); }
nav button.aktif { color: var(--murekkep); }
nav button.aktif::before {
  content: ''; position: absolute; left: 12px; right: 12px; top: -1px;
  height: 3px; border-radius: 0 0 3px 3px; background: var(--vurgu);
}
nav button.aktif svg { stroke: var(--vurgu); }
svg { width: 18px; height: 18px; fill: none; stroke: currentColor; stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; flex: none; }

.menu-kap { position: relative; }
.avatar {
  width: 36px; height: 36px; border-radius: 50%; padding: 0;
  display: grid; place-items: center;
  background: rgba(47, 175, 224, 0.15); color: var(--vurgu);
  border: 1px solid transparent;
  font-size: 0.78rem; font-weight: 700; letter-spacing: 0.02em;
}
.avatar:hover, .avatar.acik { border-color: var(--vurgu); }
.avatar.buyuk { width: 52px; height: 52px; font-size: 1.05rem; flex: none; }

.menu {
  position: absolute; bottom: calc(100% + 12px); right: 0; width: 210px; z-index: 30;
  background: var(--kart); border: 1px solid var(--cizgi); border-radius: 10px;
  box-shadow: 0 -10px 30px rgba(0, 0, 0, 0.5);
  padding: 6px; display: flex; flex-direction: column; gap: 2px;
}
.menu-kimlik { display: flex; flex-direction: column; padding: 8px 10px 10px; border-bottom: 1px solid var(--cizgi); margin-bottom: 4px; }
.menu-kimlik b { font-size: 0.85rem; font-weight: 600; }
.menu-kimlik span { font-size: 0.75rem; color: var(--soluk); }
.menu button {
  display: flex; align-items: center; gap: 10px; width: 100%; text-align: left;
  border: none; background: none; padding: 8px 10px; border-radius: 6px; font-size: 0.88rem;
}
.menu button:hover { background: var(--kart-acik); }
.menu button.tehlike { color: var(--kotu); }
.menu svg { width: 16px; height: 16px; }

main { padding: 28px 36px 100px; max-width: 1360px; margin: 0 auto; width: 100%; position: relative; z-index: 1; }
header { margin-bottom: 22px; }
header h1 { font-size: 1.6rem; font-weight: 700; letter-spacing: -0.02em; }
header p { margin: 4px 0 0; color: var(--soluk); font-size: 0.9rem; }

.filigran {
  position: fixed; inset: 0; z-index: 0; pointer-events: none;
  background: url('/desen.svg') 0 0 / 132px 132px repeat;
  opacity: 0.1;
}

.perde {
  position: fixed; inset: 0; z-index: 50;
  background: rgba(0, 0, 0, 0.6); backdrop-filter: blur(2px);
  display: grid; place-items: center; padding: 20px;
}
.profil { width: 100%; max-width: 420px; position: relative; display: flex; flex-direction: column; gap: 16px; padding: 24px; }
.kapat { position: absolute; top: 12px; right: 12px; border: none; background: none; font-size: 1.4rem; line-height: 1; color: var(--soluk); padding: 4px 8px; }
.kapat:hover { color: var(--murekkep); }
.profil-ust { display: flex; align-items: center; gap: 14px; }
.aciklama { margin: 0; color: var(--soluk); font-size: 0.9rem; line-height: 1.5; }
.satir { display: flex; flex-direction: column; gap: 6px; }
.rozetler { display: flex; gap: 6px; flex-wrap: wrap; }
.cikis-genis { color: var(--kotu); margin-top: 4px; }
.cikis-genis:hover { border-color: var(--kotu); }

@media (max-width: 900px) {
  .alt-cubuk { grid-template-columns: auto 1fr auto; padding: 0 10px; }
  .logo { display: none; }
  nav { justify-content: center; gap: 0; }
  nav button { padding: 0 10px; }
  nav button span { display: none; }
  main { padding: 20px 20px 90px; }
}
</style>
