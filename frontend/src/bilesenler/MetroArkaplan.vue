<script setup>
import { onBeforeUnmount, onMounted, ref } from 'vue';

const tuval = ref(null);
const RENKLER = ['#2fafe0'];
const YONLER = Array.from({ length: 8 }, (_, i) => [Math.cos((i * Math.PI) / 4), Math.sin((i * Math.PI) / 4)]);

let ctx = null;
let zemin = null;
let hatlar = [];
let kare = 0;
let onceki = 0;
let olcek = 1;
let w = 0;
let h = 0;

const rastgele = (a, b) => a + Math.random() * (b - a);
const sec = (dizi) => dizi[Math.floor(Math.random() * dizi.length)];

function merkezeDon(x, y) {
  const a = Math.atan2(h / 2 - y, w / 2 - x);
  return ((Math.round(a / (Math.PI / 4)) % 8) + 8) % 8;
}

function hatUret(renk, sira, toplamHat) {
  const sutun = sira % 3;
  const satir = Math.floor(sira / 3) % Math.max(1, Math.ceil(toplamHat / 3));
  const satirSayisi = Math.max(1, Math.ceil(toplamHat / 3));
  let x = ((sutun + rastgele(0.15, 0.85)) / 3) * w;
  let y = ((satir + rastgele(0.15, 0.85)) / satirSayisi) * h;
  let yon = Math.floor(Math.random() * 8);
  const noktalar = [[x, y]];
  const adim = Math.round(rastgele(7, 12));
  for (let i = 0; i < adim; i++) {
    if (i > 0 && Math.random() < 0.55) yon = (yon + sec([1, -1, 1, -1, 2, -2]) + 8) % 8;
    const uzunluk = rastgele(90, 240);
    const nx = x + YONLER[yon][0] * uzunluk;
    const ny = y + YONLER[yon][1] * uzunluk;
    if (nx < -0.05 * w || nx > 1.05 * w || ny < -0.05 * h || ny > 1.05 * h) yon = merkezeDon(x, y);
    x += YONLER[yon][0] * uzunluk;
    y += YONLER[yon][1] * uzunluk;
    noktalar.push([x, y]);
  }
  const parcalar = [];
  let toplam = 0;
  for (let i = 1; i < noktalar.length; i++) {
    const [ax, ay] = noktalar[i - 1];
    const [bx, by] = noktalar[i];
    const l = Math.hypot(bx - ax, by - ay);
    parcalar.push({ ax, ay, bx, by, l, bas: toplam });
    toplam += l;
  }
  const duraklar = [];
  for (const p of parcalar) {
    const n = Math.max(1, Math.round(p.l / 110));
    for (let k = 0; k < n; k++) duraklar.push(p.bas + (p.l * k) / n);
  }
  duraklar.push(toplam);
  const trenler = Array.from({ length: Math.random() < 0.5 ? 1 : 2 }, () => ({
    s: rastgele(0, toplam),
    hiz: rastgele(38, 72),
    yon: Math.random() < 0.5 ? 1 : -1,
    bekle: 0,
  }));
  return { renk, noktalar, parcalar, toplam, duraklar, trenler };
}

function konum(hat, s) {
  for (const p of hat.parcalar) {
    if (s <= p.bas + p.l) {
      const t = (s - p.bas) / p.l;
      return [p.ax + (p.bx - p.ax) * t, p.ay + (p.by - p.ay) * t, Math.atan2(p.by - p.ay, p.bx - p.ax)];
    }
  }
  const son = hat.parcalar.at(-1);
  return [son.bx, son.by, Math.atan2(son.by - son.ay, son.bx - son.ax)];
}

function zeminCiz() {
  zemin = document.createElement('canvas');
  zemin.width = w * olcek;
  zemin.height = h * olcek;
  const z = zemin.getContext('2d');
  z.scale(olcek, olcek);
  z.lineCap = 'round';
  z.lineJoin = 'round';
  for (const hat of hatlar) {
    z.globalAlpha = 0.18;
    z.strokeStyle = hat.renk;
    z.lineWidth = 6;
    z.beginPath();
    hat.noktalar.forEach(([x, y], i) => (i ? z.lineTo(x, y) : z.moveTo(x, y)));
    z.stroke();
  }
  for (const hat of hatlar) {
    for (const s of hat.duraklar) {
      const [x, y] = konum(hat, s);
      z.globalAlpha = 1;
      z.fillStyle = '#07080a';
      z.beginPath();
      z.arc(x, y, 5.5, 0, Math.PI * 2);
      z.fill();
      z.globalAlpha = 0.3;
      z.strokeStyle = hat.renk;
      z.lineWidth = 2.5;
      z.stroke();
    }
  }
}

function kur() {
  const c = tuval.value;
  if (!c) return;
  olcek = Math.min(window.devicePixelRatio || 1, 2);
  w = window.innerWidth;
  h = window.innerHeight;
  c.width = w * olcek;
  c.height = h * olcek;
  ctx = c.getContext('2d');
  ctx.setTransform(olcek, 0, 0, olcek, 0, 0);
  const sayi = Math.max(14, Math.min(26, Math.round((w * h) / 70000)));
  hatlar = Array.from({ length: sayi }, (_, i) => hatUret(RENKLER[i % RENKLER.length], i, sayi));
  zeminCiz();
}

function ciz(zaman) {
  const dt = onceki ? Math.min(0.05, (zaman - onceki) / 1000) : 0;
  onceki = zaman;
  ctx.clearRect(0, 0, w, h);
  ctx.drawImage(zemin, 0, 0, w, h);
  for (const hat of hatlar) {
    for (const t of hat.trenler) {
      if (t.bekle > 0) t.bekle -= dt;
      else {
        const eski = t.s;
        t.s += t.hiz * t.yon * dt;
        if (t.s >= hat.toplam || t.s <= 0) {
          t.s = Math.min(hat.toplam, Math.max(0, t.s));
          t.yon *= -1;
          t.bekle = 1.2;
        } else {
          const durak = hat.duraklar.find((d) => (eski - d) * (t.s - d) <= 0 && d !== eski);
          if (durak !== undefined && Math.random() < 0.45) {
            t.s = durak;
            t.bekle = 0.7;
          }
        }
      }
      const [x, y, a] = konum(hat, t.s);
      ctx.save();
      ctx.translate(x, y);
      ctx.rotate(a);
      ctx.globalAlpha = 0.85;
      ctx.shadowColor = hat.renk;
      ctx.shadowBlur = 14;
      ctx.fillStyle = hat.renk;
      ctx.beginPath();
      ctx.roundRect(-11, -4, 22, 8, 4);
      ctx.fill();
      ctx.restore();
    }
  }
  kare = requestAnimationFrame(ciz);
}

let yenidenKur = 0;
function boyut() {
  clearTimeout(yenidenKur);
  yenidenKur = setTimeout(() => {
    kur();
    if (sakin) ctx.drawImage(zemin, 0, 0, w, h);
  }, 150);
}

const sakin = window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;

onMounted(() => {
  kur();
  if (sakin) {
    ctx.drawImage(zemin, 0, 0, w, h);
  } else {
    kare = requestAnimationFrame(ciz);
  }
  window.addEventListener('resize', boyut);
});

onBeforeUnmount(() => {
  cancelAnimationFrame(kare);
  clearTimeout(yenidenKur);
  window.removeEventListener('resize', boyut);
});
</script>

<template>
  <div class="arkaplan" aria-hidden="true">
    <canvas ref="tuval"></canvas>
    <div class="perde"></div>
  </div>
</template>

<style scoped>
.arkaplan { position: fixed; inset: 0; z-index: 0; pointer-events: none; }
canvas { width: 100%; height: 100%; display: block; }
.perde {
  position: absolute; inset: 0;
  background: radial-gradient(ellipse 420px 520px at 50% 50%, rgba(7, 8, 10, 0.94) 0%, rgba(7, 8, 10, 0.75) 55%, rgba(7, 8, 10, 0) 100%);
}
</style>
