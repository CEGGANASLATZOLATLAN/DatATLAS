import argparse
from datetime import date
from pathlib import Path

import duckdb

PROJELER = Path.home() / "Desktop" / "projeler"
KOK = Path(__file__).resolve().parent.parent


def argumanlar():
    p = argparse.ArgumentParser()
    p.add_argument("--istanbul", type=Path, default=PROJELER / "istanbul" / "veri" / "islenmis")
    p.add_argument("--nyc", type=Path, default=PROJELER / "nycanaliz" / "veri" / "islenmis")
    p.add_argument("--sf", type=Path, default=PROJELER / "sfanaliz" / "veri" / "islenmis")
    p.add_argument("--esleme", type=Path, default=KOK / "etl" / "esleme")
    p.add_argument("--cikti", type=Path, default=KOK / "veri" / "ortak")
    p.add_argument("--baslangic", default="2024-01-01")
    p.add_argument("--bitis", default="2024-06-30")
    return p.parse_args()


def aylar(a):
    bas = date.fromisoformat(a.baslangic)
    bit = date.fromisoformat(a.bitis)
    y, m = bas.year, bas.month
    while (y, m) <= (bit.year, bit.month):
        yield f"{y}{m:02d}"
        y, m = (y + 1, 1) if m == 12 else (y, m + 1)


def dosyalar(klasor, desen, ay_listesi):
    return "[" + ", ".join(f"'{klasor / desen.format(ay=ay)}'" for ay in ay_listesi) + "]"


def kaynaklari_tanimla(con, a):
    ay_listesi = list(aylar(a))
    yillar = sorted({ay[:4] for ay in ay_listesi})
    sf_dosyalar = "[" + ", ".join(f"'{a.sf / f'bart_{y}.parquet'}'" for y in yillar) + "]"
    con.sql(f"""
        CREATE VIEW ist_ham AS
        SELECT
            h.transition_date AS tarih,
            CAST(h.transition_hour AS INTEGER) AS saat,
            h.road_type AS ulasim_turu,
            h.line_name AS hat_kod,
            h.station_poi_desc_cd AS istasyon_ad,
            h.line_name || '-' || h.station_poi_desc_cd AS istasyon_kod,
            COALESCE(h.town, m7.ilce) AS bolge,
            COALESCE(h.product_kind, 'BILINMIYOR') AS kart_tipi,
            h.number_of_passenger AS yolcu
        FROM read_parquet({dosyalar(a.istanbul, 'hourly_{ay}.parquet', ay_listesi)}) h
        LEFT JOIN read_csv('{a.esleme}/m7_istasyon_ilce.csv', header=true) m7
               ON h.line_name = 'M7' AND h.station_poi_desc_cd = m7.istasyon
        WHERE h.road_type IN ('RAYLI', 'DENİZ')
          AND h.station_poi_desc_cd IS NOT NULL
          AND h.line_name IS NOT NULL
          AND h.transition_date BETWEEN DATE '{a.baslangic}' AND DATE '{a.bitis}'
    """)
    con.sql(f"""
        CREATE VIEW nyc_ham AS
        SELECT
            CAST(transit_timestamp AS DATE) AS tarih,
            HOUR(transit_timestamp) AS saat,
            transit_mode AS ulasim_turu,
            station_complex_id AS istasyon_kod,
            station_complex AS istasyon_ad,
            borough AS bolge,
            fare_class_category AS kart_tipi,
            ridership AS yolcu,
            latitude AS lat,
            longitude AS lon
        FROM read_parquet({dosyalar(a.nyc, 'mta_{ay}.parquet', ay_listesi)})
        WHERE CAST(transit_timestamp AS DATE) BETWEEN DATE '{a.baslangic}' AND DATE '{a.bitis}'
    """)
    con.sql(f"""
        CREATE VIEW sf_ham AS
        SELECT date AS tarih, CAST(hour AS INTEGER) AS saat, origin, destination, riders AS yolcu
        FROM read_parquet({sf_dosyalar})
        WHERE date BETWEEN DATE '{a.baslangic}' AND DATE '{a.bitis}'
    """)
    con.sql(f"CREATE VIEW bart AS SELECT * FROM read_csv('{a.esleme}/bart_istasyonlar.csv', header=true)")


def istasyonlar(con, a):
    con.sql(f"""
        COPY (
            SELECT 'IST' AS sehir_kod, istasyon_kod, ANY_VALUE(istasyon_ad) AS istasyon_ad,
                   MODE(bolge) AS bolge, ANY_VALUE(ulasim_turu) AS ulasim_turu,
                   CAST(NULL AS DOUBLE) AS lat, CAST(NULL AS DOUBLE) AS lon
            FROM ist_ham GROUP BY istasyon_kod
            UNION ALL
            SELECT 'NYC', istasyon_kod, ANY_VALUE(istasyon_ad), ANY_VALUE(bolge), ANY_VALUE(ulasim_turu),
                   AVG(lat), AVG(lon)
            FROM nyc_ham GROUP BY istasyon_kod
            UNION ALL
            SELECT 'SF', kod, ad, county, 'bart', lat, lon FROM bart
        ) TO '{a.cikti}/istasyon.parquet' (FORMAT PARQUET, COMPRESSION ZSTD)
    """)


def istasyon_hatlari(con, a):
    con.sql(f"""
        COPY (
            SELECT DISTINCT 'IST' AS sehir_kod, istasyon_kod, hat_kod FROM ist_ham
            UNION ALL
            SELECT DISTINCT 'NYC', istasyon_kod, TRIM(hat) AS hat_kod
            FROM (
                SELECT istasyon_kod,
                       UNNEST(string_split(array_to_string(regexp_extract_all(istasyon_ad, '\\(([^)]*)\\)', 1), ','), ',')) AS hat
                FROM (SELECT DISTINCT istasyon_kod, istasyon_ad FROM nyc_ham)
            )
            WHERE TRIM(hat) <> ''
        ) TO '{a.cikti}/istasyon_hat.parquet' (FORMAT PARQUET, COMPRESSION ZSTD)
    """)


def yolculuklar(con, a):
    con.sql(f"""
        COPY (
            SELECT 'IST' AS sehir_kod, tarih, saat, istasyon_kod, kart_tipi, SUM(yolcu)::BIGINT AS yolcu
            FROM ist_ham GROUP BY ALL
            UNION ALL
            SELECT 'NYC', tarih, saat, istasyon_kod, kart_tipi, SUM(yolcu)::BIGINT
            FROM nyc_ham GROUP BY ALL
            UNION ALL
            SELECT 'SF', tarih, saat, origin, 'TUMU', SUM(yolcu)::BIGINT
            FROM sf_ham GROUP BY ALL
        ) TO '{a.cikti}/yolculuk.parquet' (FORMAT PARQUET, COMPRESSION ZSTD)
    """)


def od_akislari(con, a):
    con.sql(f"""
        COPY (
            SELECT tarih, saat, origin AS cikis_kod, destination AS varis_kod, yolcu
            FROM sf_ham
        ) TO '{a.cikti}/od_akis.parquet' (FORMAT PARQUET, COMPRESSION ZSTD)
    """)


def ozet(con, a):
    print(con.sql(f"""
        SELECT sehir_kod, COUNT(*) AS satir, SUM(yolcu) AS yolcu,
               COUNT(DISTINCT istasyon_kod) AS istasyon, COUNT(DISTINCT kart_tipi) AS kart_tipi,
               MIN(tarih) AS ilk, MAX(tarih) AS son
        FROM '{a.cikti}/yolculuk.parquet' GROUP BY 1 ORDER BY 1
    """))
    print(con.sql(f"""
        SELECT y.sehir_kod, COUNT(*) AS eslesmeyen_satir
        FROM '{a.cikti}/yolculuk.parquet' y
        ANTI JOIN '{a.cikti}/istasyon.parquet' i USING (sehir_kod, istasyon_kod)
        GROUP BY 1
    """))
    print(con.sql(f"SELECT sehir_kod, COUNT(*) AS istasyon, COUNT(bolge) AS bolgeli FROM '{a.cikti}/istasyon.parquet' GROUP BY 1"))
    print(con.sql(f"SELECT COUNT(*) AS od_satir FROM '{a.cikti}/od_akis.parquet'"))
    for f in sorted(a.cikti.glob("*.parquet")):
        print(f"{f.name}: {f.stat().st_size / 1e6:.1f} MB")


def main():
    a = argumanlar()
    a.cikti.mkdir(parents=True, exist_ok=True)
    con = duckdb.connect()
    kaynaklari_tanimla(con, a)
    istasyonlar(con, a)
    istasyon_hatlari(con, a)
    yolculuklar(con, a)
    od_akislari(con, a)
    ozet(con, a)


if __name__ == "__main__":
    main()
