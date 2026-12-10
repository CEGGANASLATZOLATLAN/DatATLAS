import argparse
import csv
import difflib
import json
import math
import os
import re
import statistics
import time
import urllib.parse
import urllib.request
from collections import defaultdict
from pathlib import Path

import psycopg

KOK = Path(__file__).resolve().parent.parent
CSV_YOL = KOK / "etl" / "esleme" / "ist_istasyon_koordinat.csv"
HAM_YOL = KOK / "veri" / "osm" / "istanbul_osm.json"

OVERPASS_ADRESLERI = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.private.coffee/api/interpreter",
    "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
]

SORGU = """
[out:json][timeout:120];
(
  nwr["railway"~"^(station|halt|tram_stop)$"](40.70,27.90,41.60,30.00);
  nwr["public_transport"="station"](40.70,27.90,41.60,30.00);
  nwr["amenity"="ferry_terminal"](40.70,27.90,41.60,30.00);
  nwr["ferry"="yes"]["public_transport"](40.70,27.90,41.60,30.00);
);
out center tags;
"""

RAYLI_ETIKETLER = ("train", "subway", "light_rail", "tram", "monorail", "funicular")

ATILACAK = {
    "ISKELESI", "ISKELE", "ISTASYONU", "ISTASYON", "DURAGI", "DURAK", "GARI", "GAR",
    "METRO", "METROSU", "TRAMVAY", "FUNIKULER", "TELEFERIK", "MARMARAY", "TERMINALI",
    "TERMINAL", "MAH", "MAHALLESI", "PIER", "STATION", "FERRY", "VAPUR", "MOTOR",
    "GUNEY", "KUZEY", "BATI", "DOGU", "HOL", "KONKORS", "GIRISI", "STAD", "VE", "IDO",
    "TURYOL", "FERIBOT", "FERIBOTU", "PRENSTUR", "ARABALI", "AHSAP",
}

DENIZ_ATILACAK = {"YENI", "ESKI"}

IFADELER = ("SEHIR HATLARI", "DENIZ OTOBUSU")

HAT_KODU = re.compile(r"^(M|T|TF|F)\d+[A-Z]?$")

TAKMA_ADLAR = {
    "HAVAALANI": "ATATURK HAVALIMANI",
    "IDTM": "DTM ISTANBUL FUAR MERKEZI",
    "M KEMAL": "MUSTAFA KEMAL",
    "FLORYA AQUA": "FLORYA AKVARYUM",
    "PIERLOTI": "PIERRE LOTI",
    "RUMELI HISARUSTU": "BOGAZICI UNIVERSITESI HISARUSTU",
    "EYUP": "EYUPSULTAN",
    "HAVALIMANI": "ISTANBUL HAVALIMANI",
    "VEYSELKARANI": "VEYSEL KARANI AKSEMSETTIN",
    "CEP OTOGAR": "ALIBEYKOY CEP OTOGARI",
}


def komsu_esigi(hat):
    if hat in ("MARMARAY", "TCDD"):
        return 12.0
    if re.match(r"^T\d", hat):
        return 2.5
    if re.match(r"^M\d", hat):
        return 5.0
    return 3.0

TR = str.maketrans({
    "İ": "I", "I": "I", "ı": "I", "i": "I", "Ş": "S", "ş": "S", "Ç": "C", "ç": "C",
    "Ğ": "G", "ğ": "G", "Ö": "O", "ö": "O", "Ü": "U", "ü": "U", "Â": "A", "â": "A",
    "Î": "I", "î": "I", "Û": "U", "û": "U",
})


def normal(ad, tur=None):
    s = (ad or "").translate(TR).upper()
    s = re.sub(r"[^A-Z0-9]+", " ", s)
    for ifade in IFADELER:
        s = s.replace(ifade, " ")
    atilacak = ATILACAK | (DENIZ_ATILACAK if tur == "DENİZ" else set())
    parcalar = [p for p in s.split() if p not in atilacak and not HAT_KODU.match(p)]
    while parcalar and parcalar[-1].isdigit():
        parcalar.pop()
    return " ".join(parcalar)


def mesafe_km(a, b):
    r = 6371.0
    f1, f2 = math.radians(a[0]), math.radians(b[0])
    df = f2 - f1
    dl = math.radians(b[1] - a[1])
    h = math.sin(df / 2) ** 2 + math.cos(f1) * math.cos(f2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(math.sqrt(h))


def env_oku():
    degerler = {}
    for satir in (KOK / ".env").read_text().splitlines():
        if "=" in satir and not satir.strip().startswith("#"):
            k, v = satir.split("=", 1)
            degerler[k.strip()] = v.strip()
    return degerler


def osm_indir(yenile):
    if HAM_YOL.exists() and not yenile:
        return json.loads(HAM_YOL.read_text())
    veri = urllib.parse.urlencode({"data": SORGU}).encode()
    son_hata = None
    for tur, adres in [(t, a) for t in range(2) for a in OVERPASS_ADRESLERI]:
        print(f"{adres} deneniyor...", flush=True)
        try:
            istek = urllib.request.Request(adres, data=veri, headers={"User-Agent": "DatATLAS-ogrenci-projesi"})
            with urllib.request.urlopen(istek, timeout=240) as cevap:
                ham = json.loads(cevap.read())
            HAM_YOL.parent.mkdir(parents=True, exist_ok=True)
            HAM_YOL.write_text(json.dumps(ham, ensure_ascii=False))
            return ham
        except Exception as e:
            son_hata = e
            print(f"{adres} olmadı: {e}", flush=True)
            time.sleep(5 + 10 * tur)
    raise SystemExit(f"Overpass'tan veri alınamadı: {son_hata}")


def tur_bul(etiket):
    if etiket.get("amenity") == "ferry_terminal" or etiket.get("ferry") == "yes":
        return "DENİZ"
    if etiket.get("railway") in ("station", "halt", "tram_stop") or etiket.get("aerialway") == "station":
        return "RAYLI"
    if etiket.get("public_transport") == "station" and any(etiket.get(k) == "yes" for k in RAYLI_ETIKETLER):
        return "RAYLI"
    return None


def osm_noktalari(ham):
    sozluk = {"RAYLI": defaultdict(list), "DENİZ": defaultdict(list)}
    for e in ham.get("elements", []):
        etiket = e.get("tags", {})
        tur = tur_bul(etiket)
        if not tur:
            continue
        lat = e.get("lat", e.get("center", {}).get("lat"))
        lon = e.get("lon", e.get("center", {}).get("lon"))
        if lat is None:
            continue
        adlar = {etiket.get(k) for k in ("name", "name:tr", "alt_name", "official_name", "short_name") if etiket.get(k)}
        for ad in adlar:
            for parca in ad.split(";"):
                anahtar = normal(parca, tur)
                if anahtar:
                    sozluk[tur][anahtar].append((lat, lon, parca.strip()))
    return sozluk


def istasyonlari_oku(pg):
    with pg.cursor() as cur:
        cur.execute("""
            SELECT i.kaynak_kod, i.ad, u.kod
            FROM atlas.istasyon i
            JOIN atlas.sehir s USING (sehir_id)
            JOIN atlas.ulasim_turu u USING (ulasim_turu_id)
            WHERE s.kod = 'IST'
            ORDER BY i.kaynak_kod
        """)
        return cur.fetchall()


def hat_kodu(kaynak_kod):
    return kaynak_kod.split("-")[0]


def merkez(noktalar):
    return (statistics.median(a[0] for a in noktalar), statistics.median(a[1] for a in noktalar))


def kumele(adaylar, esik=1.5):
    kumeler = []
    for a in adaylar:
        for k in kumeler:
            if mesafe_km(merkez(k), a[:2]) <= esik:
                k.append(a)
                break
        else:
            kumeler.append([a])
    return sorted(kumeler, key=len, reverse=True)


def alt_kume_adaylari(anahtar, sozluk):
    s = set(anahtar.split())
    en_iyi, secilenler = None, []
    for k in sozluk:
        t = set(k.split())
        ortak = s & t
        if not ortak or sum(len(x) for x in ortak) < 4 or not (s <= t or t <= s):
            continue
        fark = len(s ^ t)
        if en_iyi is None or fark < en_iyi:
            en_iyi, secilenler = fark, [k]
        elif fark == en_iyi:
            secilenler.append(k)
    return [nokta for k in secilenler for nokta in sozluk[k]]


def esle(istasyonlar, osm):
    sonuc = {}
    belirsiz = []
    for kod, ad, tur in istasyonlar:
        sozluk = osm.get(tur, {})
        anahtar = normal(ad, tur)
        adaylar = sozluk.get(anahtar)
        yontem = "tam"
        if not adaylar and anahtar in TAKMA_ADLAR:
            adaylar = sozluk.get(TAKMA_ADLAR[anahtar])
            yontem = "takma"
        if not adaylar and anahtar:
            adaylar = alt_kume_adaylari(anahtar, sozluk)
            yontem = "parca"
        if not adaylar and anahtar:
            yakin = difflib.get_close_matches(anahtar, list(sozluk.keys()), n=3, cutoff=0.86)
            if yakin:
                adaylar = [n for y in yakin for n in sozluk[y]]
                yontem = "benzer"
        if not adaylar:
            continue
        kumeler = kumele(adaylar)
        if len(kumeler) == 1:
            m = merkez(kumeler[0])
            sonuc[kod] = (m[0], m[1], yontem, kumeler[0][0][2])
        else:
            belirsiz.append((kod, tur, kumeler, yontem))

    hat_merkezi = defaultdict(list)
    for kod, (lat, lon, *_ ) in sonuc.items():
        hat_merkezi[hat_kodu(kod)].append((lat, lon))

    for kod, tur, kumeler, yontem in belirsiz:
        if len(kumeler[0]) >= 3 and len(kumeler[0]) >= 2 * len(kumeler[1]):
            m = merkez(kumeler[0])
            sonuc[kod] = (m[0], m[1], yontem + "+cogunluk", kumeler[0][0][2])
            continue
        noktalar = hat_merkezi.get(hat_kodu(kod))
        if not noktalar:
            continue
        hm = merkez(noktalar)
        secilen = min(kumeler, key=lambda k: mesafe_km(hm, merkez(k)))
        m = merkez(secilen)
        if mesafe_km(hm, m) <= 25:
            sonuc[kod] = (m[0], m[1], yontem + "+hat", secilen[0][2])

    return komsu_kontrolu(sonuc, {kod: tur for kod, _, tur in istasyonlar})


def komsu_kontrolu(sonuc, turler):
    hat_noktalari = defaultdict(dict)
    for kod, deger in sonuc.items():
        hat_noktalari[hat_kodu(kod)][kod] = deger[:2]
    temiz = {}
    for kod, deger in sonuc.items():
        if turler.get(kod) != "RAYLI":
            temiz[kod] = deger
            continue
        digerleri = [p for k, p in hat_noktalari[hat_kodu(kod)].items() if k != kod and p != deger[:2]]
        if len(digerleri) < 2:
            temiz[kod] = deger
            continue
        en_yakin = min(mesafe_km(deger[:2], p) for p in digerleri)
        if en_yakin <= komsu_esigi(hat_kodu(kod)):
            temiz[kod] = deger
        else:
            print(f"elendi: {kod} -> {deger[3]} (hattaki en yakın istasyon {en_yakin:.1f} km)")
    return temiz


def csv_yaz(istasyonlar, sonuc):
    CSV_YOL.parent.mkdir(parents=True, exist_ok=True)
    with open(CSV_YOL, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["kaynak_kod", "ad", "ulasim_turu", "lat", "lon", "eslesme", "osm_ad"])
        for kod, ad, tur in istasyonlar:
            if kod in sonuc:
                lat, lon, yontem, osm_ad = sonuc[kod]
                w.writerow([kod, ad, tur, f"{lat:.6f}", f"{lon:.6f}", yontem, osm_ad])
            else:
                w.writerow([kod, ad, tur, "", "", "yok", ""])


def csv_oku():
    with open(CSV_YOL, encoding="utf-8") as f:
        return [(r["kaynak_kod"], float(r["lat"]), float(r["lon"])) for r in csv.DictReader(f) if r["lat"]]


def db_guncelle(pg, satirlar):
    with pg.cursor() as cur:
        cur.executemany("""
            UPDATE atlas.istasyon i SET lat = %s, lon = %s
            FROM atlas.sehir s
            WHERE s.sehir_id = i.sehir_id AND s.kod = 'IST' AND i.kaynak_kod = %s
        """, [(lat, lon, kod) for kod, lat, lon in satirlar])
    pg.commit()


def argumanlar():
    p = argparse.ArgumentParser()
    p.add_argument("--host", default=os.getenv("PGHOST", "localhost"))
    p.add_argument("--port", default=os.getenv("PGPORT", "5432"))
    p.add_argument("--yenile", action="store_true")
    p.add_argument("--csvden", action="store_true")
    return p.parse_args()


def main():
    a = argumanlar()
    env = env_oku()
    with psycopg.connect(host=a.host, port=a.port, dbname=env["POSTGRES_DB"],
                         user=env["POSTGRES_USER"], password=env["POSTGRES_PASSWORD"]) as pg:
        if not a.csvden:
            istasyonlar = istasyonlari_oku(pg)
            osm = osm_noktalari(osm_indir(a.yenile))
            print(f"OSM: {sum(len(v) for v in osm['RAYLI'].values())} raylı, "
                  f"{sum(len(v) for v in osm['DENİZ'].values())} deniz noktası")
            sonuc = esle(istasyonlar, osm)
            csv_yaz(istasyonlar, sonuc)
            for tur in ("RAYLI", "DENİZ"):
                toplam = sum(1 for _, _, t in istasyonlar if t == tur)
                bulunan = sum(1 for k, _, t in istasyonlar if t == tur and k in sonuc)
                print(f"{tur}: {bulunan}/{toplam} istasyon eşleşti")
            print(f"yazıldı: {CSV_YOL.relative_to(KOK)}")
        satirlar = csv_oku()
        db_guncelle(pg, satirlar)
        print(f"veritabanında {len(satirlar)} İstanbul istasyonunun koordinatı güncellendi")


if __name__ == "__main__":
    main()
