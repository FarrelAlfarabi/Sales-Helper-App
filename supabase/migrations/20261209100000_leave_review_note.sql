-- Alasan dari manajer saat menyetujui atau menolak izin/cuti, ditampilkan
-- ke karyawan di layar Izin dan cuti. Additive, nullable: safe to apply live.
alter table public.leave_requests add column if not exists review_note text;
