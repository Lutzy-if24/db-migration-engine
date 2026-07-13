-- ============================================================
-- STRATEGIC INDEXING
-- Index ditambahkan BUKAN asal tebak, tapi berdasarkan hasil
-- EXPLAIN ANALYZE yang menunjukkan Seq Scan pada kolom-kolom
-- yang sering dipakai untuk JOIN dan WHERE:
--
-- 1. orders.customer_id  -> selalu di-join ke customers, dan
--    di-filter saat cari "semua order milik customer X"
-- 2. order_items.order_id -> di-join ke orders untuk ambil detail
--    item per transaksi
-- 3. order_items.product_id -> dipakai untuk laporan "produk
--    apa saja yang terjual" / join ke products
-- 4. orders.order_date -> dipakai untuk filter laporan per rentang
--    tanggal (pola query umum di sistem penjualan)
-- ============================================================

CREATE INDEX idx_orders_customer_id ON orders(customer_id);
CREATE INDEX idx_order_items_order_id ON order_items(order_id);
CREATE INDEX idx_order_items_product_id ON order_items(product_id);
CREATE INDEX idx_orders_order_date ON orders(order_date);

-- customers.email dan products.name sudah otomatis punya index
-- karena constraint UNIQUE di skema (tidak perlu dibuat ulang).

ANALYZE orders;
ANALYZE order_items;
ANALYZE customers;
ANALYZE products;
