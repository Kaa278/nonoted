-- Jalankan SQL ini jika tabel nonoted_profiles sudah ada
alter table nonoted_profiles add column if not exists avatars text;
