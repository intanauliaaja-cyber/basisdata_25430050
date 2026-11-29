-- p09_agregasi_25430050.sql
-- Milestone Proyek 9: laporan ringkasan Toko Larosa IAN (basis data toko_050)
-- Prasyarat: toko_050 dibangun ulang (impor p05_ddl_25430050.sql, lalu p06_data_25430050.sql)
-- Omzet = SUM(qty x harga satuan saat transaksi), belum dikurangi potongan dan ongkos kirim
-- Semua kueri dijalankan dengan ONLY_FULL_GROUP_BY aktif
USE toko_050;
SET SESSION sql_mode = CONCAT(@@sql_mode, ',ONLY_FULL_GROUP_BY');

-- ---------------------------------------------------------------------------
-- Laporan 1 (KI-01): omzet dan jumlah pesanan per hari, dengan baris total (WITH ROLLUP)
-- Harapan: 8 baris (7 tanggal + baris total tanggal NULL)
--   2026-10-01  10 pesanan   6.225.000
--   2026-10-02  10 pesanan  10.170.000
--   2026-10-03   5 pesanan   2.895.000
--   2026-10-04   5 pesanan   1.510.000
--   2026-10-05  10 pesanan   7.515.000
--   2026-10-06  10 pesanan   8.745.000
--   2026-10-07  10 pesanan   5.895.000
--   NULL        60 pesanan  42.955.000 (total)
-- ---------------------------------------------------------------------------
SELECT DATE(ps.tanggal_jam_pesanan) AS tanggal,
       COUNT(DISTINCT ps.id_pesanan) AS pesanan,
       SUM(dp.qty_detail_pesanan * dp.harga_satuan_detail_pesanan) AS omzet
FROM pesanan ps
JOIN detail_pesanan dp ON dp.id_pesanan = ps.id_pesanan
GROUP BY DATE(ps.tanggal_jam_pesanan) WITH ROLLUP;

-- ---------------------------------------------------------------------------
-- Laporan 2 (KI-02): lima barang terlaris berdasarkan total qty (seluruh data Oktober 2026)
-- Harapan: 5 baris
--   BT-001 Kemeja Batik Parang M        27
--   BT-004 Kemeja Batik Mega Mendung L  27
--   BT-005 Kemeja Batik Sogan XL        27
--   BT-007 Dress Batik Sidomukti S      26
--   BT-012 Selendang Batik Sutra        22
-- ---------------------------------------------------------------------------
SELECT b.kode_barang, b.nama_barang,
       SUM(dp.qty_detail_pesanan) AS total_qty
FROM barang b
JOIN detail_pesanan dp ON dp.id_barang = b.id_barang
GROUP BY b.id_barang, b.kode_barang, b.nama_barang
ORDER BY total_qty DESC, b.kode_barang
LIMIT 5;

-- ---------------------------------------------------------------------------
-- Laporan 3 (KI-03): jumlah barang dan barang di bawah batas minimum stok per kategori
-- Harapan: 5 baris (stok setelah penyesuaian di akhir p06_data)
--   Kemeja     3 barang  0 menipis
--   Dress      3 barang  1 menipis (BT-007, stok 4 < batas 5)
--   Kain       3 barang  0 menipis
--   Rok        2 barang  1 menipis (BT-010, stok 2 < batas 3)
--   Selendang  1 barang  0 menipis
-- ---------------------------------------------------------------------------
SELECT k.nama_kategori,
       COUNT(*) AS jumlah_barang,
       SUM(b.stok_barang < b.batas_minimum_stok) AS barang_menipis
FROM kategori k
JOIN barang b ON b.id_kategori = k.id_kategori
GROUP BY k.id_kategori, k.nama_kategori;

-- ---------------------------------------------------------------------------
-- Laporan 4 (KI-04): pelanggan dengan belanja total minimal Rp5.000.000, belanja terbesar dulu
-- Memakai HAVING karena syaratnya berupa hasil agregat (total belanja per pelanggan)
-- Harapan: 4 baris (5 dari 9 pelanggan yang berbelanja tersaring)
--   PL-0131 Putri Ayuningtyas  10 pesanan  8.820.000
--   PL-0101 Rina Maharani       7 pesanan  6.500.000
--   PL-0152 Melati Kusuma       8 pesanan  6.060.000
--   PL-0105 Dimas Wicaksono     9 pesanan  5.890.000
-- ---------------------------------------------------------------------------
SELECT pl.kode_pelanggan, pl.nama_pelanggan,
       COUNT(DISTINCT ps.id_pesanan) AS pesanan,
       SUM(dp.qty_detail_pesanan * dp.harga_satuan_detail_pesanan) AS belanja
FROM pelanggan pl
JOIN pesanan ps ON ps.id_pelanggan = pl.id_pelanggan
JOIN detail_pesanan dp ON dp.id_pesanan = ps.id_pesanan
GROUP BY pl.id_pelanggan, pl.kode_pelanggan, pl.nama_pelanggan
HAVING SUM(dp.qty_detail_pesanan * dp.harga_satuan_detail_pesanan) >= 5000000
ORDER BY belanja DESC
LIMIT 10;

-- ---------------------------------------------------------------------------
-- Laporan 5 (KI-06): riwayat pembelian barang per pemasok (jumlah faktur dan nilai beli)
-- Harapan: 5 baris
--   CV Batik Sekar Jagad         2 faktur  8.235.000
--   UD Pesona Pekalongan         2 faktur  7.290.000
--   PT Kain Nusantara Lestari    1 faktur  3.624.000
--   CV Tenun Cipta Rasa          2 faktur  4.155.000
--   UD Warna Rembang             1 faktur  1.290.000
-- ---------------------------------------------------------------------------
SELECT pm.nama_pemasok,
       COUNT(DISTINCT pb.id_pembelian) AS faktur,
       SUM(db.qty_detail_pembelian * db.harga_beli_detail_pembelian) AS nilai_beli
FROM pemasok pm
JOIN pembelian pb ON pb.id_pemasok = pm.id_pemasok
JOIN detail_pembelian db ON db.id_pembelian = pb.id_pembelian
GROUP BY pm.id_pemasok, pm.nama_pemasok;

-- ---------------------------------------------------------------------------
-- Laporan 6 (KI-01, dirinci per kategori): omzet per kategori barang
-- Harapan: 5 baris, jumlah omzet 42.955.000 (sama dengan total Laporan 1)
--   Kemeja     39 pesanan  15.930.000
--   Dress      30 pesanan  14.760.000
--   Kain       29 pesanan   5.370.000
--   Rok        23 pesanan   3.925.000
--   Selendang  14 pesanan   2.970.000
-- ---------------------------------------------------------------------------
SELECT k.nama_kategori,
       COUNT(DISTINCT dp.id_pesanan) AS pesanan,
       SUM(dp.qty_detail_pesanan * dp.harga_satuan_detail_pesanan) AS omzet
FROM detail_pesanan dp
JOIN barang b ON b.id_barang = dp.id_barang
JOIN kategori k ON k.id_kategori = b.id_kategori
GROUP BY k.id_kategori, k.nama_kategori;
