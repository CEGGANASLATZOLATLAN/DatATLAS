# Veritabanı nesneleri

## View'lar (db/03_view)

| View | Ne gösteriyor |
|---|---|
| v_saatlik_profil | şehir × hafta içi/sonu × saat: ortalama yolcu ve günün içindeki pay |
| v_gece_endeksi | şehir × bölge: 00:00–04:59 arası yolcunun toplam içindeki payı |
| v_zirve_saatleri | her istasyonun hafta içi en yoğun saati |
| v_hava_etkisi | kuru / yağışlı / çok yağışlı günlerde ortalama yolcu, kuru güne göre fark |
| v_haftalik_ritim | haftanın her günü için ortalama yolcu, haftalık ortalamaya göre yüzde |
| v_kullanici_maskeli | kullanıcı listesi, e-posta ve telefon maskeli (db/06_guvenlik) |

Analiz view'ları `security_invoker = true` ile tanımlı: view'ı sorgulayan kullanıcının RLS kuralları geçerli.

## Fonksiyonlar (db/04_fonksiyon)

| Fonksiyon | Dönüş |
|---|---|
| fn_gece_endeksi(sehir_kod, baslangic, bitis) | NUMERIC: şehrin gece endeksi |
| fn_zirve_saati(istasyon_id, gun_tipi) | TABLE: en yoğun 3 saat |
| fn_maskele_eposta(eposta) | d***@***.dev |
| fn_maskele_telefon(telefon) | *********33 |
| fn_yetkili_sehirler() | oturumdaki kullanıcının görebileceği şehirler (RLS) |

## Stored procedure'ler (db/05_procedure, db/07_performans)

| Procedure | Ne yapıyor |
|---|---|
| sp_veri_yukle(sifirla) | stg → atlas aktarımı, yukleme_log |
| sp_anomali_isaretle(alt_esik, ust_esik) | haftanın aynı gününün medyanından çok sapan günleri ozel_gun'e 'anomali' olarak yazar |
| sp_mv_yenile() | materialized view'ları CONCURRENTLY yeniler |

## Güvenlik (db/06_guvenlik)

| Rol | Görebildiği |
|---|---|
| datatlas_admin | her şey, yazma dahil |
| datatlas_analist | tüm şehirler, kullanıcılar sadece maskeli view'dan |
| datatlas_sehir_yetkilisi | sadece kendi şehri (RLS), kullanıcı tablosuna erişim yok |

Demo kullanıcılar (sadece yerel demo için): demo_admin, demo_analist, demo_ist_yetkili, demo_nyc_yetkili.

## Performans (db/07_performans, db/demo/performans_explain.sql)

| Teknik | Sorgu | Önce | Sonra | Kazanç |
|---|---|---|---|---|
| Partition pruning | Mart 2024 toplam yolcu | 310 ms | 95 ms | ~3,3× |
| Index (istasyon_id, tarih) | Grand Central günlük yolcu | 736 ms | 54 ms | ~14× |
| Materialized view | şehirlerin hafta içi saatlik profili | 1919 ms | 2,8 ms | ~670× |

Ölçümler: PostgreSQL 18 (Docker, Mac), 10 Aralık 2026. Çıktının tamamı: docs/ekran_goruntuleri/explain.txt

Notlar:
- Pruning demosunda index taramaları kapatıldı; böylece sadece bölüm elemenin etkisi ölçülüyor.
- Index demosunda "önce" sıralı taramaya zorlandı. PostgreSQL 18'deki skip scan, (tarih, saat, istasyon_id, kart_tipi_id) birincil anahtarını istasyon_id filtresi için de kısmen kullanabildiği için, zorlamadan ölçülen fark küçük kalıyor (76 → 53 ms). Okunan sayfa sayısı yine de ~43 bin → ~370.
