// Script benchmark: menjalankan beberapa query representatif dan
// mengukur waktu eksekusinya secara langsung dari Node.js (bukan cuma
// dari psql), supaya hasilnya reproducible dan gampang dijalankan ulang.
//
// Jalankan: node benchmark/benchmark.js

const { Client } = require('pg');

const client = new Client({
  host: process.env.DB_HOST || 'localhost',
  port: process.env.DB_PORT || 5432,
  user: process.env.DB_USER || 'postgres',
  password: process.env.DB_PASSWORD || 'postgres',
  database: process.env.DB_NAME || 'db_migration_engine',
});

const queries = [
  {
    label: 'Cari semua order milik satu customer (JOIN customers-orders)',
    sql: `SELECT o.order_id, o.order_date, c.name
          FROM orders o JOIN customers c ON o.customer_id = c.customer_id
          WHERE c.email = 'customer484@mail.com'`,
  },
  {
    label: 'Detail lengkap satu order (3-way JOIN)',
    sql: `SELECT o.order_id, p.name, oi.quantity
          FROM orders o
          JOIN order_items oi ON oi.order_id = o.order_id
          JOIN products p ON p.product_id = oi.product_id
          WHERE o.order_id = 5000`,
  },
  {
    label: 'Laporan penjualan rentang tanggal',
    sql: `SELECT COUNT(*), SUM(oi.quantity * oi.price_at_purchase)
          FROM orders o JOIN order_items oi ON oi.order_id = o.order_id
          WHERE o.order_date BETWEEN '2023-06-01' AND '2023-06-30'`,
  },
];

async function ukurWaktu(sql) {
  const mulai = process.hrtime.bigint();
  await client.query(sql);
  const selesai = process.hrtime.bigint();
  return Number(selesai - mulai) / 1_000_000; // konversi ke milidetik
}

async function main() {
  await client.connect();
  console.log('=== Benchmark Query: Skema Ternormalisasi + Index ===\n');

  for (const q of queries) {
    // Jalankan 3x, ambil rata-rata (menghindari noise dari cold cache)
    const waktuList = [];
    for (let i = 0; i < 3; i++) {
      waktuList.push(await ukurWaktu(q.sql));
    }
    const rataRata = waktuList.reduce((a, b) => a + b, 0) / waktuList.length;
    console.log(`${q.label}`);
    console.log(`  Rata-rata: ${rataRata.toFixed(3)} ms (dari 3x run: ${waktuList.map(w => w.toFixed(2)).join(', ')} ms)\n`);
  }

  await client.end();
}

main().catch((err) => {
  console.error('Benchmark gagal:', err.message);
  process.exit(1);
});
