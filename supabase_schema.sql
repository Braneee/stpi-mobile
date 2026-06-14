-- ==========================================
-- STPI DATABASE SCHEMA FOR SUPABASE (POSTGRESQL)
-- Copy and run this script in your Supabase SQL Editor
-- ==========================================

-- Enable PostGIS extension for clinic locations if needed
create extension if not exists earthdistance cascade;

-- 1. USERS TABLE (Extends Supabase auth.users)
create table public.users (
  id uuid references auth.users on delete cascade primary key,
  name text not null,
  email text unique not null,
  phone_number varchar(20) unique,
  role text not null default 'kader' check (role in ('super_admin', 'kader')),
  is_active boolean not null default true,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 2. CLINIK TABLE (klinik)
create table public.klinik (
  id bigserial primary key,
  nama text not null,
  tipe text not null default 'Klinik',
  alamat text not null,
  provinsi text not null,
  kota text,
  telepon text not null,
  latitude decimal(10, 7),
  longitude decimal(10, 7),
  jam_buka varchar(5),
  jam_tutup varchar(5),
  hari_buka text,
  layanan jsonb,
  status text not null default 'aktif' check (status in ('aktif', 'nonaktif')),
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 3. KADERS TABLE
create table public.kaders (
  id bigserial primary key,
  user_id uuid references public.users(id) on delete set null,
  nama text not null,
  nik varchar(16) unique not null,
  klinik_id bigint references public.klinik(id) on delete set null,
  hp varchar(20) not null,
  email text unique not null,
  tempat_lahir varchar(100),
  tanggal_lahir date,
  jenis_kelamin varchar(1) check (jenis_kelamin in ('L', 'P')),
  alamat text,
  provinsi varchar(100),
  kab_kota varchar(100),
  kecamatan varchar(100),
  pekerjaan varchar(100),
  pendidikan varchar(10),
  motivasi text,
  pengalaman_tb varchar(50),
  ketersediaan varchar(50),
  tgl_bergabung date,
  status text not null default 'verifikasi' check (status in ('verifikasi', 'aktif', 'ditolak', 'suspend')),
  approved_at timestamp with time zone,
  approved_by uuid references public.users(id),
  rejected_at timestamp with time zone,
  rejected_by uuid references public.users(id),
  rejection_reason text,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 4. KEGIATAN SOSIAL TABLE (Social Events)
create table public.kegiatan_sosial (
  id bigserial primary key,
  created_by uuid references public.users(id) on delete restrict,
  judul text not null,
  slug text unique not null,
  tanggal date not null,
  jam_mulai time,
  jam_selesai time,
  lokasi text not null,
  latitude decimal(10, 7),
  longitude decimal(10, 7),
  deskripsi text not null,
  banner text, -- Supabase Storage file URL
  status text not null default 'draft' check (status in ('draft', 'published', 'ongoing', 'completed', 'cancelled')),
  published_at timestamp with time zone,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 5. KEGIATAN KADER PIVOT TABLE
create table public.kegiatan_kader (
  id bigserial primary key,
  kegiatan_id bigint references public.kegiatan_sosial(id) on delete cascade,
  kader_id bigint references public.kaders(id) on delete cascade,
  peran text not null default 'pelaksana' check (peran in ('koordinator', 'pelaksana', 'pendamping')),
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null,
  unique(kegiatan_id, kader_id)
);

-- 6. MATERI KEGIATAN TABLE (Educational material per event)
create table public.materi_kegiatan (
  id bigserial primary key,
  kegiatan_id bigint references public.kegiatan_sosial(id) on delete cascade,
  judul text not null,
  konten text not null,
  icon varchar(100),
  urutan smallint not null default 0,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 7. DOKUMENTASI KEGIATAN TABLE (Photo galleries)
create table public.dokumentasi_kegiatan (
  id bigserial primary key,
  kegiatan_id bigint references public.kegiatan_sosial(id) on delete cascade,
  file_path text not null, -- Supabase Storage file URL
  caption text,
  urutan smallint not null default 0,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 8. RINGKASAN KEGIATAN TABLE (Social recap / summary)
create table public.ringkasan_kegiatan (
  id bigserial primary key,
  kegiatan_id bigint references public.kegiatan_sosial(id) on delete cascade unique,
  jumlah_peserta integer not null default 0,
  jumlah_kader integer not null default 0,
  jumlah_materi integer not null default 0,
  catatan_internal text,
  diisi_oleh uuid references public.users(id) on delete set null,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 9. SCREENING SESSIONS TABLE
create table public.screening_sessions (
  id bigserial primary key,
  kader_id bigint references public.kaders(id) on delete cascade,
  kegiatan_id bigint references public.kegiatan_sosial(id) on delete set null,
  tanggal_sesi date not null,
  lokasi_alamat text not null,
  lokasi_lat decimal(10, 7),
  lokasi_lng decimal(10, 7),
  total_diperiksa integer not null default 0,
  total_rendah integer not null default 0,
  total_sedang integer not null default 0,
  total_tinggi integer not null default 0,
  status text not null default 'aktif' check (status in ('aktif', 'selesai')),
  closed_at timestamp with time zone,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 10. WARGAS TABLE (Citizens)
create table public.wargas (
  nik varchar(16) primary key,
  nama_lengkap text not null,
  alamat text not null,
  tanggal_lahir date,
  jenis_kelamin varchar(1) check (jenis_kelamin in ('L', 'P')),
  consent_verbal boolean not null default false,
  consent_at timestamp with time zone,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 11. SCREENING RESULTS TABLE
create table public.screening_results (
  id bigserial primary key,
  sesi_id bigint references public.screening_sessions(id) on delete cascade,
  warga_nik varchar(16) references public.wargas(nik) on delete cascade,
  jawaban_gejala jsonb not null,
  skor_total smallint not null default 0,
  level_risiko text not null check (level_risiko in ('rendah', 'sedang', 'tinggi')),
  rekomendasi_tindakan text,
  klinik_id bigint references public.klinik(id) on delete set null,
  catatan_kader text,
  diperiksa_pada timestamp with time zone default timezone('utc'::text, now()) not null,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null,
  unique(sesi_id, warga_nik)
);

-- 12. SCORING RULES TABLE
create table public.scoring_rules (
  id bigserial primary key,
  code varchar(100) unique not null,
  label text not null,
  "group" varchar(50) not null default 'gejala',
  score smallint not null default 0,
  is_gate boolean not null default false,
  is_active boolean not null default true,
  sort_order smallint not null default 0,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 13. ARTIKELS TABLE (Merged News & Articles)
create table public.artikels (
  id bigserial primary key,
  judul text not null,
  slug text unique not null,
  kategori text not null,
  cover_image text,
  penulis text not null default 'Tim STPI',
  tanggal date not null,
  status text not null default 'draft' check (status in ('draft', 'tayang')),
  isi text not null,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 14. NOTIFICATIONS TABLE
create table public.notifications (
  id bigserial primary key,
  user_id uuid references public.users(id) on delete cascade,
  title text not null,
  body text not null,
  is_read boolean not null default false,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 15. SEED INITIAL SCORING RULES
insert into public.scoring_rules (code, label, "group", score, is_gate, sort_order) values
('batuk_2_minggu', 'Batuk terus-menerus ≥ 2 minggu', 'gejala_utama', 3, true, 10),
('demam_2_minggu', 'Demam > 2 minggu', 'gejala_utama', 2, true, 20),
('keringat_malam', 'Keringat malam tanpa aktivitas', 'gejala_utama', 2, true, 30),
('bb_turun', 'Penurunan berat badan signifikan', 'gejala_utama', 2, true, 40),
('batuk_darah', 'Batuk darah atau hemoptisis', 'faktor_pemberat', 3, false, 50),
('kontak_serumah', 'Kontak serumah dengan pasien TBC aktif', 'faktor_pemberat', 3, false, 60),
('dm_hiv', 'Penyakit penyerta DM atau HIV', 'faktor_pemberat', 2, false, 70),
('merokok_aktif', 'Merokok aktif', 'faktor_pemberat', 1, false, 80),
('lingkungan_padat', 'Tinggal di lingkungan padat atau kumuh', 'faktor_pemberat', 1, false, 90);

-- Enable Row Level Security
alter table public.users enable row level security;
alter table public.kaders enable row level security;
alter table public.screening_sessions enable row level security;
alter table public.screening_results enable row level security;
alter table public.wargas enable row level security;
alter table public.kegiatan_sosial enable row level security;

-- Setup RLS Policies (Example: users read their own profile, kaders read/write data)
create policy "Users can read own profiles" on public.users for select using (auth.uid() = id);
create policy "Kaders can read/write screening sessions" on public.screening_sessions for all using (
  kader_id in (select id from public.kaders where user_id = auth.uid())
);
