\echo '=== 1. Partition pruning: Mart 2024 toplam yolcu ==='
\echo '--- index taramaları kapalı, sadece pruning etkisi ölçülüyor'
SET enable_indexscan = off;
SET enable_bitmapscan = off;
SET enable_indexonlyscan = off;

\echo '--- ÖNCE: pruning kapalı, 7 bölümün hepsi baştan sona taranır'
SET enable_partition_pruning = off;
EXPLAIN (ANALYZE, BUFFERS)
SELECT SUM(yolcu) FROM atlas.saatlik_yolculuk
WHERE tarih BETWEEN DATE '2024-03-01' AND DATE '2024-03-31';

\echo '--- SONRA: pruning açık, sadece Mart bölümü taranır'
RESET enable_partition_pruning;
EXPLAIN (ANALYZE, BUFFERS)
SELECT SUM(yolcu) FROM atlas.saatlik_yolculuk
WHERE tarih BETWEEN DATE '2024-03-01' AND DATE '2024-03-31';

RESET enable_indexscan;
RESET enable_bitmapscan;
RESET enable_indexonlyscan;


\echo '=== 2. Index: Grand Central istasyonunun günlük yolcusu ==='
\echo '--- ÖNCE: uygun index yok, sıralı tarama'
\echo '--- (PG18 skip scan ile PK index''ini kısmen kullanabildiği için index taramaları kapatıldı)'
DROP INDEX IF EXISTS atlas.ix_yolculuk_istasyon_tarih;
SET enable_indexscan = off;
SET enable_bitmapscan = off;
SET enable_indexonlyscan = off;
EXPLAIN (ANALYZE, BUFFERS)
SELECT y.tarih, SUM(y.yolcu)
FROM atlas.saatlik_yolculuk y
JOIN atlas.istasyon i USING (istasyon_id)
JOIN atlas.sehir s ON s.sehir_id = i.sehir_id
WHERE s.kod = 'NYC' AND i.kaynak_kod = '610'
GROUP BY y.tarih;
RESET enable_indexscan;
RESET enable_bitmapscan;
RESET enable_indexonlyscan;

\echo '--- index oluşturuluyor: (istasyon_id, tarih)'
CREATE INDEX ix_yolculuk_istasyon_tarih ON atlas.saatlik_yolculuk (istasyon_id, tarih);
ANALYZE atlas.saatlik_yolculuk;

\echo '--- SONRA: index ile sadece ilgili satırlar okunur'
EXPLAIN (ANALYZE, BUFFERS)
SELECT y.tarih, SUM(y.yolcu)
FROM atlas.saatlik_yolculuk y
JOIN atlas.istasyon i USING (istasyon_id)
JOIN atlas.sehir s ON s.sehir_id = i.sehir_id
WHERE s.kod = 'NYC' AND i.kaynak_kod = '610'
GROUP BY y.tarih;


\echo '=== 3. Materialized view: şehirlerin hafta içi saatlik profili ==='
\echo '--- ÖNCE: 19,6 milyon satırdan her seferinde hesaplanır'
EXPLAIN (ANALYZE, BUFFERS)
SELECT t.sehir_id, t.saat, ROUND(AVG(t.yolcu)) AS ortalama_yolcu
FROM (
    SELECT i.sehir_id, y.tarih, y.saat, SUM(y.yolcu) AS yolcu
    FROM atlas.saatlik_yolculuk y
    JOIN atlas.istasyon i USING (istasyon_id)
    WHERE EXTRACT(ISODOW FROM y.tarih) BETWEEN 1 AND 5
    GROUP BY i.sehir_id, y.tarih, y.saat
) t
GROUP BY t.sehir_id, t.saat;

\echo '--- SONRA: önceden hesaplanmış materialized view okunur'
EXPLAIN (ANALYZE, BUFFERS)
SELECT sehir_id, saat, ROUND(AVG(yolcu)) AS ortalama_yolcu
FROM atlas.mv_sehir_saatlik
WHERE EXTRACT(ISODOW FROM tarih) BETWEEN 1 AND 5
GROUP BY sehir_id, saat;
