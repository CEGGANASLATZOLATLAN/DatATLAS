import argparse
import os
import tempfile
import time
from pathlib import Path

import duckdb
import psycopg

KOK = Path(__file__).resolve().parent.parent

YUKLEMELER = [
    ("stg.istasyon", "veri/ortak/istasyon.parquet",
     "sehir_kod, istasyon_kod, istasyon_ad, bolge, ulasim_turu, lat, lon"),
    ("stg.istasyon_hat", "veri/ortak/istasyon_hat.parquet",
     "sehir_kod, istasyon_kod, hat_kod"),
    ("stg.yolculuk", "veri/ortak/yolculuk.parquet",
     "sehir_kod, tarih, saat, istasyon_kod, kart_tipi, yolcu"),
    ("stg.od_akis", "veri/ortak/od_akis.parquet",
     "tarih, saat, cikis_kod, varis_kod, yolcu"),
    ("stg.hava", "veri/hava/hava.parquet",
     "sehir_kod, tarih, saat, sicaklik_c, yagis_mm, yagmur_mm, kar_cm, ruzgar_kmh, hava_kodu"),
]


def env_oku():
    degerler = {}
    for satir in (KOK / ".env").read_text().splitlines():
        if "=" in satir and not satir.strip().startswith("#"):
            k, v = satir.split("=", 1)
            degerler[k.strip()] = v.strip()
    return degerler


def argumanlar():
    p = argparse.ArgumentParser()
    p.add_argument("--host", default=os.getenv("PGHOST", "localhost"))
    p.add_argument("--port", default=os.getenv("PGPORT", "5432"))
    p.add_argument("--sifirla", action="store_true")
    return p.parse_args()


def stg_yukle(pg, tablo, parquet, kolonlar, gecici):
    csv_yol = Path(gecici) / f"{tablo}.csv"
    duckdb.sql(f"COPY (SELECT {kolonlar} FROM read_parquet('{parquet}')) TO '{csv_yol}' (HEADER false)")
    with pg.cursor() as cur:
        cur.execute(f"TRUNCATE {tablo}")
        with cur.copy(f"COPY {tablo} ({kolonlar}) FROM STDIN WITH (FORMAT csv)") as copy:
            with open(csv_yol, "rb") as f:
                while parca := f.read(1 << 20):
                    copy.write(parca)
        cur.execute(f"SELECT COUNT(*) FROM {tablo}")
        return cur.fetchone()[0]


def main():
    a = argumanlar()
    env = env_oku()
    with psycopg.connect(
        host=a.host, port=a.port, dbname=env["POSTGRES_DB"],
        user=env["POSTGRES_USER"], password=env["POSTGRES_PASSWORD"],
    ) as pg, tempfile.TemporaryDirectory() as gecici:
        for tablo, dosya, kolonlar in YUKLEMELER:
            t0 = time.time()
            adet = stg_yukle(pg, tablo, KOK / dosya, kolonlar, gecici)
            print(f"{tablo}: {adet:,} satır ({time.time() - t0:.1f} sn)")
        pg.commit()

        print("atlas.sp_veri_yukle çalışıyor...")
        t0 = time.time()
        with pg.cursor() as cur:
            cur.execute("SELECT COALESCE(MAX(log_id), 0) FROM atlas.yukleme_log")
            son_log = cur.fetchone()[0]
            cur.execute("CALL atlas.sp_veri_yukle(%s)", (a.sifirla,))
            pg.commit()
            print(f"bitti ({time.time() - t0:.1f} sn)\n")
            cur.execute(
                "SELECT tablo, satir, sure_ms FROM atlas.yukleme_log WHERE log_id > %s ORDER BY log_id",
                (son_log,),
            )
            for tablo, satir, sure in cur.fetchall():
                print(f"{tablo:<18} {satir:>12,} satır {sure:>8,} ms")


if __name__ == "__main__":
    main()
