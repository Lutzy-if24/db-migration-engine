-- ============================================================
-- SCRIPT MIGRASI (ETL): legacy_orders_flat -> skema ternormalisasi
-- ============================================================

BEGIN;

-- 1. Migrasi customers: DISTINCT berdasarkan email (email dianggap
--    identitas unik customer) supaya data yang berulang di legacy
--    hanya tersimpan SATU KALI di tabel baru.
INSERT INTO customers (name, email, phone, address)
SELECT DISTINCT ON (customer_email)
    customer_name, customer_email, customer_phone, customer_address
FROM legacy_orders_flat
ORDER BY customer_email, row_id;

-- 2. Migrasi products: DISTINCT berdasarkan nama produk.
INSERT INTO products (name, category, price)
SELECT DISTINCT ON (product_name)
    product_name, product_category, product_price
FROM legacy_orders_flat
ORDER BY product_name, row_id;

-- 3. Migrasi orders: setiap baris legacy jadi satu order,
--    di-mapping ke customer_id yang sesuai lewat email.
INSERT INTO orders (customer_id, order_date, payment_method)
SELECT c.customer_id, l.order_date, l.payment_method
FROM legacy_orders_flat l
JOIN customers c ON c.email = l.customer_email
ORDER BY l.row_id;

-- 4. Migrasi order_items: mapping ke product_id yang sesuai.
--    Menggunakan row_number supaya urutan orders (dibuat di langkah 3
--    dengan urutan row_id yang sama) match 1-ke-1 dengan legacy_orders_flat.
WITH legacy_ordered AS (
    SELECT
        l.row_id,
        l.product_name,
        l.quantity,
        l.product_price,
        ROW_NUMBER() OVER (ORDER BY l.row_id) AS rn
    FROM legacy_orders_flat l
),
orders_ordered AS (
    SELECT
        order_id,
        ROW_NUMBER() OVER (ORDER BY order_id) AS rn
    FROM orders
)
INSERT INTO order_items (order_id, product_id, quantity, price_at_purchase)
SELECT
    oo.order_id,
    p.product_id,
    lo.quantity,
    lo.product_price
FROM legacy_ordered lo
JOIN orders_ordered oo ON oo.rn = lo.rn
JOIN products p ON p.name = lo.product_name;

COMMIT;

-- Verifikasi hasil migrasi
SELECT
    (SELECT COUNT(*) FROM legacy_orders_flat) AS baris_legacy,
    (SELECT COUNT(*) FROM customers) AS customer_unik,
    (SELECT COUNT(*) FROM products) AS produk_unik,
    (SELECT COUNT(*) FROM orders) AS total_orders,
    (SELECT COUNT(*) FROM order_items) AS total_order_items;
