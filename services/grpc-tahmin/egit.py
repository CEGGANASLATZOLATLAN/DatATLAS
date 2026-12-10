import argparse
import json
import os
import time
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
import psycopg
from sklearn.ensemble import HistGradientBoostingRegressor
from sklearn.metrics import mean_absolute_error, r2_score

KOK = Path(__file__).resolve().parents[2]
BURASI = Path(__file__).resolve().parent

OZELLIKLER = [
    "sehir_no", "saat", "isodow", "hafta_sonu", "ozel_gun",
    "sicaklik_c", "yagis_mm", "tipik_yolcu", "istasyon_gunluk_ort",
]

SORGU = """
SELECT
    s.kod AS sehir_kod,
    y.istasyon_id,
    y.tarih,
    y.saat,
    SUM(y.yolcu)::INT AS yolcu,
    MAX(h.sicaklik_c)::FLOAT AS sicaklik_c,
    MAX(h.yagis_mm)::FLOAT AS yagis_mm,
    BOOL_OR(o.ozel_gun_id IS NOT NULL) AS ozel_gun
FROM atlas.saatlik_yolculuk y
JOIN atlas.istasyon i USING (istasyon_id)
JOIN atlas.sehir s ON s.sehir_id = i.sehir_id
LEFT JOIN atlas.hava_durumu h ON h.sehir_id = i.sehir_id AND h.tarih = y.tarih AND h.saat = y.saat
LEFT JOIN atlas.ozel_gun o ON o.sehir_id = i.sehir_id AND o.tarih = y.tarih AND o.tur <> 'anomali'
GROUP BY s.kod, y.istasyon_id, y.tarih, y.saat
"""


def env_oku():
    d = {}
    yol = KOK / ".env"
    if yol.exists():
        for satir in yol.read_text().splitlines():
            if "=" in satir and not satir.strip().startswith("#"):
                k, v = satir.split("=", 1)
                d[k.strip()] = v.strip()
    return d


def argumanlar():
    p = argparse.ArgumentParser()
    p.add_argument("--host", default=os.getenv("PGHOST", "localhost"))
    p.add_argument("--port", default=os.getenv("PGPORT", "5432"))
    p.add_argument("--test-baslangic", default="2024-06-01")
    p.add_argument("--cikti", type=Path, default=BURASI / "model" / "tahmin_modeli.joblib")
    return p.parse_args()


def veri_cek(a, env):
    with psycopg.connect(
        host=a.host, port=a.port, dbname=env.get("POSTGRES_DB", "datatlas"),
        user=env.get("POSTGRES_USER", "datatlas"), password=env.get("POSTGRES_PASSWORD", ""),
    ) as con:
        with con.cursor() as cur:
            cur.execute(SORGU)
            kolonlar = [c.name for c in cur.description]
            df = pd.DataFrame(cur.fetchall(), columns=kolonlar)
    df["tarih"] = pd.to_datetime(df["tarih"])
    return df


def ozellik_ekle(df, tablolar):
    df = df.copy()
    df["isodow"] = df["tarih"].dt.isocalendar().day.astype(int)
    df["ay"] = df["tarih"].dt.month
    df["hafta_sonu"] = (df["isodow"] >= 6).astype(int)
    df["ozel_gun"] = df["ozel_gun"].fillna(False).astype(int)
    df["sehir_no"] = df["sehir_kod"].map(tablolar["sehir_no"]).astype(int)
    df = df.merge(tablolar["tipik"], on=["istasyon_id", "hafta_sonu", "saat"], how="left")
    df = df.merge(tablolar["gunluk"], on="istasyon_id", how="left")
    df["tipik_yolcu"] = df["tipik_yolcu"].fillna(0)
    df["istasyon_gunluk_ort"] = df["istasyon_gunluk_ort"].fillna(0)
    return df


def tablolari_hazirla(egitim):
    e = egitim.copy()
    e["hafta_sonu"] = (e["tarih"].dt.isocalendar().day.astype(int) >= 6).astype(int)
    normal = e[~e["ozel_gun"].fillna(False)]
    tipik = (
        normal.groupby(["istasyon_id", "hafta_sonu", "saat"])["yolcu"]
        .median().rename("tipik_yolcu").reset_index()
    )
    gunluk = (
        normal.groupby(["istasyon_id", "tarih"])["yolcu"].sum()
        .groupby("istasyon_id").mean().rename("istasyon_gunluk_ort").reset_index()
    )
    istasyon_sehir = e.groupby("istasyon_id")["sehir_kod"].first().to_dict()
    sehir_no = {k: i for i, k in enumerate(sorted(e["sehir_kod"].unique()))}
    return {"tipik": tipik, "gunluk": gunluk, "istasyon_sehir": istasyon_sehir, "sehir_no": sehir_no}


def main():
    a = argumanlar()
    env = env_oku()
    t0 = time.time()
    df = veri_cek(a, env)
    print(f"veri: {len(df):,} satır ({time.time() - t0:.0f} sn)")

    sinir = pd.Timestamp(a.test_baslangic)
    egitim_ham, test_ham = df[df["tarih"] < sinir], df[df["tarih"] >= sinir]
    tablolar = tablolari_hazirla(egitim_ham)
    egitim, test = ozellik_ekle(egitim_ham, tablolar), ozellik_ekle(test_ham, tablolar)

    egitim = egitim[egitim["tipik_yolcu"] > 0]
    oran = (egitim["yolcu"] / egitim["tipik_yolcu"]).clip(0, 5)
    model = HistGradientBoostingRegressor(
        max_iter=300, learning_rate=0.1, max_leaf_nodes=63,
        categorical_features=[0], random_state=42,
    )
    t0 = time.time()
    model.fit(egitim[OZELLIKLER], oran, sample_weight=egitim["tipik_yolcu"])
    print(f"eğitim: {time.time() - t0:.0f} sn")

    tahmin = np.clip(model.predict(test[OZELLIKLER]), 0, None) * test["tipik_yolcu"]
    bilgi = {
        "model_turu": "HistGradientBoostingRegressor (tipik seviyeye oran)",
        "egitim_donemi": f"{egitim_ham['tarih'].min():%Y-%m-%d} / {egitim_ham['tarih'].max():%Y-%m-%d}",
        "test_donemi": f"{test_ham['tarih'].min():%Y-%m-%d} / {test_ham['tarih'].max():%Y-%m-%d}",
        "test_mae": float(mean_absolute_error(test["yolcu"], tahmin)),
        "test_r2": float(r2_score(test["yolcu"], tahmin)),
        "referans_mae": float(mean_absolute_error(test["yolcu"], test["tipik_yolcu"])),
        "ozellikler": OZELLIKLER,
        "egitim_satir": int(len(egitim)),
    }
    sehir_bazli = {}
    for kod, g in test.assign(tahmin=tahmin).groupby("sehir_kod"):
        sehir_bazli[kod] = {
            "mae": round(float(mean_absolute_error(g["yolcu"], g["tahmin"])), 1),
            "r2": round(float(r2_score(g["yolcu"], g["tahmin"])), 3),
            "ortalama_yolcu": round(float(g["yolcu"].mean()), 1),
        }
    bilgi["sehir_bazli"] = sehir_bazli

    a.cikti.parent.mkdir(parents=True, exist_ok=True)
    joblib.dump({"model": model, "tablolar": tablolar, "bilgi": bilgi}, a.cikti)
    (a.cikti.parent / "model_bilgi.json").write_text(json.dumps(bilgi, ensure_ascii=False, indent=2))
    print(json.dumps(bilgi, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
