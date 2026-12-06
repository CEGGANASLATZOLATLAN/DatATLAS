import argparse
import json
import time
import urllib.parse
import urllib.request
from pathlib import Path

import duckdb

KOK = Path(__file__).resolve().parent.parent

SEHIRLER = {
    "IST": (41.0082, 28.9784, "Europe/Istanbul"),
    "NYC": (40.7128, -74.0060, "America/New_York"),
    "SF": (37.7749, -122.4194, "America/Los_Angeles"),
}

DEGISKENLER = [
    "temperature_2m",
    "precipitation",
    "rain",
    "snowfall",
    "wind_speed_10m",
    "weather_code",
]


def argumanlar():
    p = argparse.ArgumentParser()
    p.add_argument("--baslangic", default="2024-01-01")
    p.add_argument("--bitis", default="2024-06-30")
    p.add_argument("--cikti", type=Path, default=KOK / "veri" / "hava" / "hava.parquet")
    return p.parse_args()


def cek(lat, lon, tz, bas, bit):
    q = urllib.parse.urlencode({
        "latitude": lat,
        "longitude": lon,
        "start_date": bas,
        "end_date": bit,
        "hourly": ",".join(DEGISKENLER),
        "timezone": tz,
    })
    url = f"https://archive-api.open-meteo.com/v1/archive?{q}"
    for deneme in range(3):
        try:
            with urllib.request.urlopen(url, timeout=60) as r:
                return json.load(r)["hourly"]
        except Exception as e:
            if deneme == 2:
                raise
            print(f"tekrar deneniyor: {e}")
            time.sleep(5)


def main():
    a = argumanlar()
    a.cikti.parent.mkdir(parents=True, exist_ok=True)
    satirlar = []
    for kod, (lat, lon, tz) in SEHIRLER.items():
        h = cek(lat, lon, tz, a.baslangic, a.bitis)
        for i, zaman in enumerate(h["time"]):
            satirlar.append((
                kod,
                zaman[:10],
                int(zaman[11:13]),
                h["temperature_2m"][i],
                h["precipitation"][i],
                h["rain"][i],
                h["snowfall"][i],
                h["wind_speed_10m"][i],
                h["weather_code"][i],
            ))
        print(f"{kod}: {len(h['time'])} saat")

    con = duckdb.connect()
    con.sql("""
        CREATE TABLE hava (
            sehir_kod VARCHAR, tarih DATE, saat INTEGER,
            sicaklik_c DOUBLE, yagis_mm DOUBLE, yagmur_mm DOUBLE, kar_cm DOUBLE,
            ruzgar_kmh DOUBLE, hava_kodu INTEGER
        )
    """)
    con.executemany("INSERT INTO hava VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)", satirlar)
    con.sql(f"COPY hava TO '{a.cikti}' (FORMAT PARQUET, COMPRESSION ZSTD)")
    print(con.sql("""
        SELECT sehir_kod, COUNT(*) AS saat, COUNT(DISTINCT tarih) AS gun,
               ROUND(AVG(sicaklik_c), 1) AS ort_sicaklik,
               ROUND(SUM(yagis_mm), 0) AS toplam_yagis,
               COUNT(*) FILTER (sicaklik_c IS NULL) AS bos
        FROM hava GROUP BY 1 ORDER BY 1
    """))


if __name__ == "__main__":
    main()
