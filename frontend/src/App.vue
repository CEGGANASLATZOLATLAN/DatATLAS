<script setup>
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue';
import { oturum, cikisYap, api } from './api.js';
import { sehirAdi } from './dil.js';
import GirisEkrani from './ekranlar/GirisEkrani.vue';
import GenelBakis from './ekranlar/GenelBakis.vue';
import SehirDetay from './ekranlar/SehirDetay.vue';
import TahminEkrani from './ekranlar/TahminEkrani.vue';
import Karsilastir from './ekranlar/Karsilastir.vue';
import Gecis from './bilesenler/Gecis.vue';

const ROL_AD = { admin: 'Sistem yöneticisi', analist: 'Veri analisti', sehir_yetkilisi: 'Şehir sorumlusu' };

const IKONLAR = {
  profil: 'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4 21a8 8 0 0 1 16 0',
  cikis: 'M15 4h4v16h-4M10 8l-4 4 4 4M6 12h10',
};

const sehirler = ref([]);
const hata = ref('');
const profilAcik = ref(false);

const genisYetki = computed(() => ['admin', 'analist'].includes(oturum.kullanici?.rol));

const sekmeler = computed(() => [
  { id: 'genel', ad: 'Hatlar', alt: 'Üç şehrin toplu ulaşım nabzı' },
  { id: 'sehir', ad: 'Duraklar', alt: 'İstasyon haritası, saatlik yoğunluk ve istasyon detayı' },
  { id: 'tahmin', ad: 'Sefer tahmini', alt: 'İstasyon bazında saatlik yolcu tahmini' },
  ...(genisYetki.value && sehirler.value.length > 1
    ? [{ id: 'karsilastir', ad: 'Aktarma', alt: 'Şehirleri aynı metrikler üzerinden karşılaştır' }]
    : []),
]);

const logoT = ref(0);
const sakin = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
let kare = 0;

function logoOlc() {
  kare = 0;
  logoT.value = Math.min(1, Math.max(0, window.scrollY / 280));
}
function kaydir() {
  if (!kare) kare = requestAnimationFrame(logoOlc);
}

const logoStil = computed(() => {
  const t = logoT.value;
  const e = 1 - Math.pow(1 - t, 3);
  const olcek = 1 - 0.64 * e;
  const ust = 36 - 24 * e;
  return { transform: `translate(-50%, ${ust}px) scale(${olcek})` };
});

const seritT = computed(() => Math.min(1, Math.max(0, (logoT.value - 0.55) / 0.45)));

function git(id) {
  document.getElementById(`sayfa-${id}`)?.scrollIntoView({ behavior: sakin ? 'auto' : 'smooth', block: 'start' });
}
const rolAdi = computed(() => {
  const k = oturum.kullanici;
  if (!k) return '';
  return k.rol === 'sehir_yetkilisi' && k.sehir_kod ? `${sehirAdi(k.sehir_kod)} sorumlusu` : ROL_AD[k.rol] || k.rol;
});

const basHarfler = computed(() =>
  (oturum.kullanici?.ad || '')
    .split(' ')
    .filter(Boolean)
    .slice(0, 2)
    .map((p) => p[0].toLocaleUpperCase('tr'))
    .join(''),
);

const TR_HARF = { ç: 'c', ğ: 'g', ı: 'i', ö: 'o', ş: 's', ü: 'u' };
const fotoVar = ref(true);
const fotoYolu = computed(() => {
  const ad = (oturum.kullanici?.ad || '').toLocaleLowerCase('tr').replace(/[çğıöşü]/g, (h) => TR_HARF[h]);
  return `/avatar/${ad.replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '')}.jpg`;
});

function profiliAc() {
  profilAcik.value = true;
}

function cik() {
  profilAcik.value = false;
  cikisYap();
}

function tus(e) {
  if (e.key === 'Escape') profilAcik.value = false;
}

onMounted(() => {
  document.addEventListener('keydown', tus);
  window.addEventListener('scroll', kaydir, { passive: true });
  logoOlc();
});
onBeforeUnmount(() => {
  document.removeEventListener('keydown', tus);
  window.removeEventListener('scroll', kaydir);
  if (kare) cancelAnimationFrame(kare);
});

watch(() => oturum.token, async (token) => {
  sehirler.value = [];
  fotoVar.value = true;
  window.scrollTo(0, 0);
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
    <div class="ust-serit" :style="{ opacity: seritT }" aria-hidden="true"></div>
    <button class="ust-logo" :style="logoStil" title="Başa dön" @click="git('genel')">
      <img src="/kure.svg" alt="DatATLAS" />
    </button>

    <div v-if="hata" class="hata ust-hata">{{ hata }}</div>
    <template v-else-if="sehirler.length">
      <template v-for="(s, i) in sekmeler" :key="s.id">
        <section :id="`sayfa-${s.id}`" class="sayfa" :class="{ ilk: i === 0 }">
          <GenelBakis v-if="s.id === 'genel'" :sehirler="sehirler" />
          <SehirDetay v-else-if="s.id === 'sehir'" :sehirler="sehirler" />
          <TahminEkrani v-else-if="s.id === 'tahmin'" :sehirler="sehirler" />
          <Karsilastir v-else-if="s.id === 'karsilastir'" :sehirler="sehirler" />
        </section>
        <Gecis v-if="i < sekmeler.length - 1" :duraklar="sekmeler" :kalkis="i" @git="git" />
      </template>
      <footer class="son">
        <img src="/kure.svg" alt="" />
        <div class="son-marka">Dat<b>ATLAS</b></div>
        <button class="avatar-dugme" :title="oturum.kullanici?.ad" aria-label="Profil" @click="profiliAc">
          <img v-if="fotoVar" :src="fotoYolu" alt="" @error="fotoVar = false" />
          <span v-else>{{ basHarfler }}</span>
        </button>
      </footer>
    </template>
    <p v-else class="not yukleniyor">Yükleniyor…</p>

    <div v-if="profilAcik" class="perde" @click.self="profilAcik = false">
      <div class="profil kart">
        <button class="kapat" title="Kapat" @click="profilAcik = false">×</button>
        <div class="profil-ust">
          <div class="avatar buyuk"><img v-if="fotoVar" :src="fotoYolu" alt="" /><template v-else>{{ basHarfler }}</template></div>
          <div>
            <h2>{{ oturum.kullanici?.ad }}</h2>
            <div class="not">{{ rolAdi }}</div>
          </div>
        </div>
        <div class="satir">
          <div class="etiket">Şehirler</div>
          <div class="rozetler">
            <span v-for="s in sehirler" :key="s.kod" class="rozet" :class="s.kod">{{ s.ad }}</span>
          </div>
        </div>
        <button class="cikis-genis" @click="cik">Çıkış yap</button>
      </div>
    </div>
  </div>
</template>

<style scoped>
.kabuk { min-height: 100vh; }

.ust-logo {
  position: fixed; top: 0; left: 50%; z-index: 25;
  width: 132px; height: 132px; padding: 0; border: none; border-radius: 50%; background: transparent;
  transform-origin: 50% 0;
}
.ust-logo img { display: block; width: 100%; height: 100%; }
.ust-logo:hover { border: none; }
.ust-serit {
  position: fixed; top: 0; left: 0; right: 0; z-index: 24; height: 72px; pointer-events: none;
  background: var(--zemin);
  border-bottom: 1px solid var(--cizgi);
}

.avatar {
  width: 36px; height: 36px; border-radius: 50%; padding: 0;
  display: grid; place-items: center;
  background: rgba(47, 175, 224, 0.15); color: var(--vurgu);
  border: 1px solid transparent;
  font-size: 0.78rem; font-weight: 700; letter-spacing: 0.02em;
}
.avatar.buyuk { width: 56px; height: 56px; font-size: 1.05rem; flex: none; overflow: hidden; }


svg { width: 18px; height: 18px; fill: none; stroke: currentColor; stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; flex: none; }

.sayfa { max-width: 1280px; margin: 0 auto; padding: 120px 48px 40px; }
.sayfa.ilk { padding-top: 220px; }
.ust-hata { margin: 220px auto 0; max-width: 900px; }
.yukleniyor { text-align: center; padding-top: 240px; }

.son { display: flex; flex-direction: column; align-items: center; gap: 18px; padding: 120px 0 90px; }
.son img { width: 64px; height: 64px; opacity: 0.9; }
.son-marka { font-family: var(--baslik-font); font-weight: 800; font-size: 1.6rem; letter-spacing: -0.03em; }
.son-marka b { color: var(--vurgu); font-weight: inherit; }
.avatar-dugme {
  width: 60px; height: 60px; margin-top: 34px; padding: 0; border-radius: 50%; overflow: hidden;
  display: grid; place-items: center; border: 2px solid transparent;
  background: rgba(47, 175, 224, 0.15); color: var(--vurgu);
  font-family: var(--baslik-font); font-weight: 700; font-size: 1.05rem;
  transition: border-color 0.2s ease;
}
.avatar-dugme:hover { border-color: var(--vurgu); }
.avatar-dugme img, .avatar img { width: 100%; height: 100%; object-fit: cover; display: block; }

.perde {
  position: fixed; inset: 0; z-index: 50;
  background: rgba(0, 0, 0, 0.6); backdrop-filter: blur(2px);
  display: grid; place-items: center; padding: 20px;
}
.profil { width: 100%; max-width: 420px; position: relative; display: flex; flex-direction: column; gap: 16px; padding: 24px; }
.kapat { position: absolute; top: 12px; right: 12px; border: none; background: none; font-size: 1.4rem; line-height: 1; color: var(--soluk); padding: 4px 8px; }
.kapat:hover { color: var(--murekkep); }
.profil-ust { display: flex; align-items: center; gap: 14px; }
.satir { display: flex; flex-direction: column; gap: 6px; }
.rozetler { display: flex; gap: 6px; flex-wrap: wrap; }
.cikis-genis { color: var(--kotu); margin-top: 4px; }
.cikis-genis:hover { border-color: var(--kotu); }

@media (max-width: 760px) {
  .sayfa { padding: 90px 18px 30px; }
  .sayfa.ilk { padding-top: 180px; }
  .ust-logo { width: 104px; height: 104px; }
}
</style>
