-- ============================================================
-- SEED DATA LEGACY
-- Generate ±200.000 baris data order dari 2.000 customer unik dan
-- 150 produk unik. Karena flat/denormalized, data customer & produk
-- yang sama akan berulang di banyak baris (persis kondisi nyata
-- data legacy yang sudah bertahun-tahun jalan tanpa normalisasi).
-- ============================================================

INSERT INTO legacy_orders_flat
    (customer_name, customer_email, customer_phone, customer_address,
     product_name, product_category, product_price, quantity, order_date, payment_method)
SELECT
    'Customer ' || cust_id,
    'customer' || cust_id || '@mail.com',
    '08' || LPAD((1000000000 + cust_id)::TEXT, 10, '0'),
    'Jl. Contoh No. ' || cust_id || ', Kota ' || (cust_id % 50),
    'Produk ' || prod_id,
    (ARRAY['Elektronik','Fashion','Makanan','Kesehatan','Rumah Tangga'])[1 + (prod_id % 5)],
    (50000 + (prod_id * 1234) % 950000)::NUMERIC(12,2),
    1 + floor(random() * 5)::INT,
    DATE '2023-01-01' + (floor(random() * 900))::INT,
    (ARRAY['tunai','transfer','kartu_kredit','e-wallet'])[1 + floor(random() * 4)::INT]
FROM (
    SELECT
        1 + floor(random() * 2000)::INT AS cust_id,
        1 + floor(random() * 150)::INT AS prod_id
    FROM generate_series(1, 200000)
) AS gen;

-- Cek jumlah baris & duplikasi customer (bukti data legacy denormalized)
SELECT COUNT(*) AS total_baris FROM legacy_orders_flat;
SELECT customer_email, COUNT(*) AS muncul_berapa_kali
FROM legacy_orders_flat
GROUP BY customer_email
ORDER BY muncul_berapa_kali DESC
LIMIT 5;
