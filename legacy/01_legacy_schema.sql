-- ============================================================
-- LEGACY SCHEMA
-- Mensimulasikan tabel hasil export dari sistem lama / spreadsheet:
-- semua data (customer, produk, order) ditumpuk jadi satu tabel flat.
-- Ini pola umum yang ditemukan saat migrasi dari sistem legacy:
-- - Data customer terduplikasi di setiap baris order
-- - Tidak ada foreign key / relasi
-- - Tidak ada index sama sekali
-- - Rawan inkonsistensi (typo nama customer yang sama, dsb)
-- ============================================================

DROP TABLE IF EXISTS legacy_orders_flat;

CREATE TABLE legacy_orders_flat (
    row_id SERIAL PRIMARY KEY,
    customer_name VARCHAR(150),
    customer_email VARCHAR(150),
    customer_phone VARCHAR(30),
    customer_address VARCHAR(255),
    product_name VARCHAR(150),
    product_category VARCHAR(100),
    product_price NUMERIC(12,2),
    quantity INTEGER,
    order_date DATE,
    payment_method VARCHAR(30)
);

-- Sengaja TIDAK dibuat index apapun di sini (kondisi awal "legacy")
-- supaya nanti bisa dibandingkan sebelum vs sesudah migrasi+indexing.
