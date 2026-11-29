SET SESSION sql_mode = CONCAT(@@sql_mode, ',ONLY_FULL_GROUP_BY');
SELECT COUNT(*) AS nota, MIN(tgl_penjualan) AS awal, MAX(tgl_penjualan) AS akhir
FROM penjualan;

SET SESSION sql_mode = CONCAT(@@sql_mode, ',ONLY_FULL_GROUP_BY');
SELECT p.no_nota_penjualan,
       SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS jumlah
FROM penjualan p
JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
WHERE p.no_nota_penjualan = 'PJ-2609-0001'
GROUP BY p.id_penjualan, p.no_nota_penjualan;

-- D.3 KI-01: omzet harian 1-7 September 2026 (langkah 4)
-- Harapan: 4 hari (2, 4, 5, 7 Sep), baris total NULL = 8 nota, Rp166.000
SELECT DATE(p.tgl_penjualan) AS tanggal,
       COUNT(DISTINCT p.id_penjualan) AS nota,
       SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS omzet
FROM penjualan p
JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
WHERE p.tgl_penjualan >= '2026-09-01' AND p.tgl_penjualan < '2026-09-08'
GROUP BY DATE(p.tgl_penjualan) WITH ROLLUP;

-- D.3 KI-01: omzet per bulan (langkah 5)
-- Harapan: 2026-09 = 39 nota Rp691.000; 2026-10 = 36 nota Rp507.500; total 75 nota Rp1.198.500
SELECT DATE_FORMAT(p.tgl_penjualan, '%Y-%m') AS bulan,
       COUNT(DISTINCT p.id_penjualan) AS nota,
       SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS omzet
FROM penjualan p
JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
GROUP BY DATE_FORMAT(p.tgl_penjualan, '%Y-%m') WITH ROLLUP;

-- D.3 Titik Analisis 2: COUNT(*) vs COUNT(DISTINCT) pada data September
-- Harapan: baris_gabungan = 70, nota = 39
SELECT COUNT(*) AS baris_gabungan,
       COUNT(DISTINCT p.id_penjualan) AS nota
FROM penjualan p
JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
WHERE p.tgl_penjualan >= '2026-09-01' AND p.tgl_penjualan < '2026-10-01';

-- D.4 KI-01: kasir yang melayani lebih dari 20 nota (langkah 6)
-- Harapan: K01 Dimas = 30 nota, K02 Sari = 27 nota (Rina 18 nota tidak muncul)
SELECT pt.kode_petugas, pt.nama_petugas, COUNT(*) AS nota
FROM penjualan p JOIN petugas pt ON pt.id_petugas = p.id_petugas
GROUP BY pt.id_petugas, pt.kode_petugas, pt.nama_petugas
HAVING COUNT(*) > 20;

-- D.4 KI-01: barang dengan total qty terjual kurang dari 10 (langkah 6)
-- Harapan: hasil kosong (0 baris); Map Plastik terendah = 10, Penggaris tidak pernah terjual
SELECT b.kode_barang, b.nama_barang, SUM(d.qty_detail_penjualan) AS total_qty
FROM barang b JOIN detail_penjualan d ON d.id_barang = b.id_barang
GROUP BY b.id_barang, b.kode_barang, b.nama_barang
HAVING SUM(d.qty_detail_penjualan) < 10;

-- D.4 KI-01: variasi batas 20 supaya HAVING terlihat bekerja
-- Harapan: Map Plastik 10, Penghapus 15, Kopi Sachet 16, Roti Cokelat 19
SELECT b.kode_barang, b.nama_barang, SUM(d.qty_detail_penjualan) AS total_qty
FROM barang b JOIN detail_penjualan d ON d.id_barang = b.id_barang
GROUP BY b.id_barang, b.kode_barang, b.nama_barang
HAVING SUM(d.qty_detail_penjualan) < 20;

-- D.4 Titik Analisis 3: rata-rata belanja per nota, anggota saja
-- Syarat anggota ditulis di WHERE karena menyaring baris sebelum pengelompokan
-- Harapan: 32 nota, omzet 494000, rata_per_nota sekitar 15437.5
SELECT COUNT(DISTINCT p.id_penjualan) AS nota,
       SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS omzet,
       SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan)
         / COUNT(DISTINCT p.id_penjualan) AS rata_per_nota
FROM penjualan p
JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
WHERE p.id_anggota IS NOT NULL;