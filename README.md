# Relational Database Migration Engine

Migrasi data legacy (flat/denormalized, hasil simulasi sistem lama) ke skema
relasional PostgreSQL yang ternormalisasi (3NF), dilengkapi identifikasi
bottleneck query dan strategic indexing — dengan bukti benchmark nyata,
bukan klaim tanpa data.

## Masalah yang Disimulasikan

Banyak sistem lama menyimpan data secara flat (satu tabel besar berisi
semua informasi customer + produk + order tercampur). Ini menyebabkan:
- **Duplikasi data** — info customer yang sama tersimpan berulang di
  setiap baris order (di project ini, 200.000 baris legacy ternyata
  hanya berasal dari 2.000 customer unik saja).
- **Rawan inkonsistensi** — kalau alamat customer berubah, harus update
  di ratusan baris sekaligus.
- **Query lambat** — tidak ada struktur relasi yang bisa di-index secara
  efisien.

## Yang Dikerjakan

1. **Generate data legacy sintetis** (`legacy/`) — 200.000 baris data flat
   dengan duplikasi realistis, meniru kondisi data lama.
2. **Desain skema ternormalisasi 3NF** (`migration/01_normalized_schema.sql`)
   — dipecah jadi 4 tabel: `customers`, `products`, `orders`, `order_items`,
   dengan foreign key untuk menjaga integritas data.
3. **Migrasi data (ETL)** (`migration/02_migrate_data.sql`) — deduplikasi
   dan mapping data dari tabel flat ke skema baru, dibungkus dalam satu
   database transaction agar atomik.
4. **Identifikasi bottleneck & strategic indexing** (`migration/03_add_indexes.sql`)
   — index ditambahkan berdasarkan hasil `EXPLAIN ANALYZE`, bukan asal
   tebak, ditempatkan di kolom yang benar-benar sering dipakai untuk
   JOIN dan filter (foreign key, tanggal).
5. **Benchmark otomatis** (`benchmark/benchmark.js`) — script Node.js yang
   mengukur waktu eksekusi query secara langsung dan reproducible.

## Hasil Benchmark (Nyata, dari `EXPLAIN ANALYZE`)

Query: cari semua order milik satu customer tertentu.

| Tahap                                              | Waktu Eksekusi | Query Plan          |
|-----------------------------------------------------|---------------:|----------------------|
| Tabel legacy flat (200rb baris, tanpa index)         | 16.9 ms        | Seq Scan             |
| Setelah normalisasi, **sebelum** index ditambahkan   | 21.9 ms        | Seq Scan (join lambat)|
| Setelah normalisasi **+ strategic index**            | **0.59 ms**    | Index Scan            |

**Insight penting:** normalisasi struktur data saja **tidak otomatis**
membuat query lebih cepat — pada tahap awal migrasi, query justru sedikit
melambat karena join ke tabel baru belum punya index. Peningkatan performa
signifikan (±37x lebih cepat) baru didapat setelah index ditempatkan secara
strategis di kolom foreign key yang sesuai dengan pola akses query nyata.

## Tech Stack

- PostgreSQL 16
- SQL murni untuk migrasi & indexing (tanpa ORM, supaya kontrol penuh atas
  query plan)
- Node.js (`pg` driver) untuk script benchmark

## Struktur Project

```
db-migration-engine/
├── legacy/
│   ├── 01_legacy_schema.sql       # Skema tabel flat (kondisi awal)
│   └── 02_seed_legacy_data.sql    # Generate 200rb baris data sintetis
├── migration/
│   ├── 01_normalized_schema.sql   # Skema 3NF: customers, products, orders, order_items
│   ├── 02_migrate_data.sql        # ETL: migrasi + deduplikasi data
│   └── 03_add_indexes.sql         # Strategic indexing berdasarkan bottleneck
├── benchmark/
│   └── benchmark.js               # Benchmark otomatis before/after
└── README.md
```

## Cara Menjalankan

```bash
# 1. Buat database
createdb db_migration_engine

# 2. Setup data legacy
psql -d db_migration_engine -f legacy/01_legacy_schema.sql
psql -d db_migration_engine -f legacy/02_seed_legacy_data.sql

# 3. Jalankan migrasi ke skema ternormalisasi
psql -d db_migration_engine -f migration/01_normalized_schema.sql
psql -d db_migration_engine -f migration/02_migrate_data.sql

# 4. Tambahkan strategic index
psql -d db_migration_engine -f migration/03_add_indexes.sql

# 5. Jalankan benchmark
npm install
node benchmark/benchmark.js
```

## Rencana Pengembangan Selanjutnya

- Tambah composite index untuk query multi-kolom yang lebih kompleks
- Uji `VACUUM ANALYZE` dan pengaruhnya terhadap query planner
- Bandingkan dengan pendekatan partitioning untuk tabel `orders` yang
  jauh lebih besar (jutaan baris)
