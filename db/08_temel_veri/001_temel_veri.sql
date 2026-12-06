INSERT INTO atlas.sehir (kod, ad, ulke, saat_dilimi, lat, lon) VALUES
    ('IST', 'İstanbul',      'Türkiye', 'Europe/Istanbul',     41.00820,   28.97840),
    ('NYC', 'New York',      'ABD',     'America/New_York',    40.71280,  -74.00600),
    ('SF',  'San Francisco', 'ABD',     'America/Los_Angeles', 37.77490, -122.41940);

INSERT INTO atlas.ulasim_turu (kod, ad) VALUES
    ('RAYLI',                 'Raylı sistem'),
    ('DENİZ',                 'Deniz ulaşımı'),
    ('subway',                'Metro'),
    ('tram',                  'Teleferik'),
    ('staten_island_railway', 'Banliyö treni'),
    ('bart',                  'BART banliyö metrosu');

INSERT INTO atlas.ozel_gun (sehir_id, tarih, ad, tur)
SELECT s.sehir_id, v.tarih::date, v.ad, v.tur
FROM (VALUES
    ('IST', '2024-01-01', 'Yılbaşı',                                'resmi_tatil'),
    ('IST', '2024-04-09', 'Ramazan Bayramı Arifesi',                'arife'),
    ('IST', '2024-04-10', 'Ramazan Bayramı 1. gün',                 'dini_bayram'),
    ('IST', '2024-04-11', 'Ramazan Bayramı 2. gün',                 'dini_bayram'),
    ('IST', '2024-04-12', 'Ramazan Bayramı 3. gün',                 'dini_bayram'),
    ('IST', '2024-04-23', 'Ulusal Egemenlik ve Çocuk Bayramı',      'resmi_tatil'),
    ('IST', '2024-05-01', 'Emek ve Dayanışma Günü',                 'resmi_tatil'),
    ('IST', '2024-05-19', 'Atatürk''ü Anma, Gençlik ve Spor Bayramı', 'resmi_tatil'),
    ('IST', '2024-06-15', 'Kurban Bayramı Arifesi',                 'arife'),
    ('IST', '2024-06-16', 'Kurban Bayramı 1. gün',                  'dini_bayram'),
    ('IST', '2024-06-17', 'Kurban Bayramı 2. gün',                  'dini_bayram'),
    ('IST', '2024-06-18', 'Kurban Bayramı 3. gün',                  'dini_bayram'),
    ('IST', '2024-06-19', 'Kurban Bayramı 4. gün',                  'dini_bayram'),
    ('NYC', '2024-01-01', 'New Year''s Day',                        'resmi_tatil'),
    ('NYC', '2024-01-15', 'Martin Luther King Jr. Day',             'resmi_tatil'),
    ('NYC', '2024-02-19', 'Presidents'' Day',                       'resmi_tatil'),
    ('NYC', '2024-05-27', 'Memorial Day',                           'resmi_tatil'),
    ('NYC', '2024-06-19', 'Juneteenth',                             'resmi_tatil'),
    ('SF',  '2024-01-01', 'New Year''s Day',                        'resmi_tatil'),
    ('SF',  '2024-01-15', 'Martin Luther King Jr. Day',             'resmi_tatil'),
    ('SF',  '2024-02-19', 'Presidents'' Day',                       'resmi_tatil'),
    ('SF',  '2024-05-27', 'Memorial Day',                           'resmi_tatil'),
    ('SF',  '2024-06-19', 'Juneteenth',                             'resmi_tatil')
) AS v(sehir_kod, tarih, ad, tur)
JOIN atlas.sehir s ON s.kod = v.sehir_kod;
