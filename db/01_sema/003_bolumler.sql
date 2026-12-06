CREATE TABLE atlas.saatlik_yolculuk_2024_01 PARTITION OF atlas.saatlik_yolculuk FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');
CREATE TABLE atlas.saatlik_yolculuk_2024_02 PARTITION OF atlas.saatlik_yolculuk FOR VALUES FROM ('2024-02-01') TO ('2024-03-01');
CREATE TABLE atlas.saatlik_yolculuk_2024_03 PARTITION OF atlas.saatlik_yolculuk FOR VALUES FROM ('2024-03-01') TO ('2024-04-01');
CREATE TABLE atlas.saatlik_yolculuk_2024_04 PARTITION OF atlas.saatlik_yolculuk FOR VALUES FROM ('2024-04-01') TO ('2024-05-01');
CREATE TABLE atlas.saatlik_yolculuk_2024_05 PARTITION OF atlas.saatlik_yolculuk FOR VALUES FROM ('2024-05-01') TO ('2024-06-01');
CREATE TABLE atlas.saatlik_yolculuk_2024_06 PARTITION OF atlas.saatlik_yolculuk FOR VALUES FROM ('2024-06-01') TO ('2024-07-01');
CREATE TABLE atlas.saatlik_yolculuk_diger   PARTITION OF atlas.saatlik_yolculuk DEFAULT;
