-- ============================================================
-- SKEMA TERNORMALISASI (3NF)
-- Memecah tabel flat legacy menjadi 4 tabel relasional:
-- customers, products, orders, order_items.
-- Tujuan: setiap fakta hanya disimpan sekali (no duplication),
-- data konsisten, dan integritas dijaga lewat foreign key.
-- ============================================================

DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS products;

CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    phone VARCHAR(30),
    address VARCHAR(255)
);

CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    category VARCHAR(100),
    price NUMERIC(12,2) NOT NULL
);

CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id),
    order_date DATE NOT NULL,
    payment_method VARCHAR(30)
);

CREATE TABLE order_items (
    order_item_id SERIAL PRIMARY KEY,
    order_id INTEGER NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    product_id INTEGER NOT NULL REFERENCES products(product_id),
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    price_at_purchase NUMERIC(12,2) NOT NULL
);

-- Catatan: index BELUM ditambahkan di tahap ini secara sengaja.
-- Index akan ditambahkan di step 03 setelah kita identifikasi
-- query mana yang lambat (sesuai alur kerja nyata: migrate dulu,
-- baru optimize berdasarkan bottleneck yang benar-benar terjadi).
