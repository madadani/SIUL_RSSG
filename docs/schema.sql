-- ==========================================================
-- DDL SCHEMA UNTUK SIUL PBJ - POSTGRESQL
-- ==========================================================

-- 1. ENUMS
CREATE TYPE role_enum AS ENUM ('pep', 'pptk', 'ppkom', 'pp');
CREATE TYPE tingkat_kepentingan_enum AS ENUM ('Sangat Penting', 'Penting', 'Biasa');
CREATE TYPE sumber_usulan_enum AS ENUM ('Publik', 'PPTK', 'PP');
CREATE TYPE pergeseran_enum AS ENUM ('TAMBAH', 'KURANG');
CREATE TYPE status_usulan_enum AS ENUM (
    'MENUNGGU_PEP',
    'DIDISPOSISI_PPTK',
    'DIKEMBALIKAN_KE_PEP',
    'GESER_TAHUN_DEPAN',
    'DIDISPOSISI_PPKOM',
    'DIDISPOSISI_PP',
    'REALISASI_SELESAI'
);

-- 2. TABEL USERS & OTORITAS
CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    nama VARCHAR(150) NOT NULL,
    username VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role role_enum NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE kategori_belanja (
    id SERIAL PRIMARY KEY,
    kode_kategori VARCHAR(50) UNIQUE NOT NULL,
    nama_kategori VARCHAR(150) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE kewenangan_pegawai (
    id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    kategori_belanja_id INT NOT NULL REFERENCES kategori_belanja(id) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (user_id, kategori_belanja_id)
);

-- 3. MASTER DATA RBA (REFERENSI HARGA/BARANG)
CREATE TABLE master_rincian_belanja (
    id SERIAL PRIMARY KEY,
    kategori_belanja_id INT NOT NULL REFERENCES kategori_belanja(id) ON DELETE RESTRICT,
    nama_barang VARCHAR(255) NOT NULL,
    spesifikasi TEXT,
    satuan VARCHAR(50),
    harga_referensi NUMERIC(15, 2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 4. MANAJEMEN ANGGARAN
CREATE TABLE anggaran (
    id SERIAL PRIMARY KEY,
    tahun_anggaran INT NOT NULL,
    kategori_belanja_id INT NOT NULL REFERENCES kategori_belanja(id) ON DELETE RESTRICT,
    pagu_awal NUMERIC(15, 2) NOT NULL,
    sisa_anggaran NUMERIC(15, 2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (tahun_anggaran, kategori_belanja_id)
);

CREATE TABLE histori_pergeseran_anggaran (
    id SERIAL PRIMARY KEY,
    anggaran_id INT NOT NULL REFERENCES anggaran(id) ON DELETE CASCADE,
    actor_id INT NOT NULL REFERENCES users(id),
    jenis_pergeseran pergeseran_enum NOT NULL,
    nominal NUMERIC(15, 2) NOT NULL,
    keterangan_alasan TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 5. TRANSAKSIONAL USULAN
CREATE TABLE usulan (
    id SERIAL PRIMARY KEY,
    kode_tiket VARCHAR(50) UNIQUE NOT NULL, -- Format: USL-YYYY-XXXXX
    nama_usulan VARCHAR(200) NOT NULL,
    keterangan TEXT,
    kategori_belanja_id INT NOT NULL REFERENCES kategori_belanja(id),
    tingkat_kepentingan tingkat_kepentingan_enum NOT NULL,
    sumber_usulan sumber_usulan_enum NOT NULL,
    status_kode status_usulan_enum NOT NULL DEFAULT 'MENUNGGU_PEP',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- (Opsional) Tabel detail_item jika usulan bisa punya lebih dari 1 barang secara spesifik
CREATE TABLE usulan_detail_item (
    id SERIAL PRIMARY KEY,
    usulan_id INT NOT NULL REFERENCES usulan(id) ON DELETE CASCADE,
    master_barang_id INT REFERENCES master_rincian_belanja(id) ON DELETE SET NULL,
    qty INT NOT NULL,
    harga_satuan NUMERIC(15, 2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 6. AUDIT TRAIL / TIMELINE STATUS
CREATE TABLE riwayat_usulan (
    id SERIAL PRIMARY KEY,
    usulan_id INT NOT NULL REFERENCES usulan(id) ON DELETE CASCADE,
    actor_id INT REFERENCES users(id) ON DELETE SET NULL, -- Nullable untuk publik
    status_awal status_usulan_enum,
    status_akhir status_usulan_enum NOT NULL,
    catatan_alasan TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 7. REALISASI & LAPORAN
CREATE TABLE realisasi_laporan (
    id SERIAL PRIMARY KEY,
    usulan_id INT NOT NULL UNIQUE REFERENCES usulan(id) ON DELETE RESTRICT,
    pp_id INT NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    nama_vendor VARCHAR(200) NOT NULL,
    nomor_kontrak VARCHAR(100),
    harga_final NUMERIC(15, 2) NOT NULL,
    dokumen_laporan VARCHAR(255), -- File path link
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ==========================================================
-- DDL TAMBAHAN (TRIGGERS / PROCEDURES) 
-- BISA DI-HANDLE OLEH GOLANG DI LAYER APLIKASI
-- ==========================================================
