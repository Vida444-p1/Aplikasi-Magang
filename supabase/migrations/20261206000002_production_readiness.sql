-- ==============================================================================
-- MIGRATION: PRODUCTION READINESS (IPK PESERTA & INDEXING PERFORMA)
-- ==============================================================================

-- 1. Tambahkan kolom IPK riil pada tabel peserta_details agar AI Matcher akurat
ALTER TABLE public.peserta_details
    ADD COLUMN IF NOT EXISTS ipk NUMERIC(3, 2) CHECK (ipk >= 0.00 AND ipk <= 4.00);

-- 2. Index untuk mempercepat query paginasi dan filter pada produksi
CREATE INDEX IF NOT EXISTS idx_lowongan_status_created ON public.lowongan (status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_pendaftaran_lowongan_status ON public.pendaftaran (lowongan_id, status);
CREATE INDEX IF NOT EXISTS idx_kegiatan_peserta_tanggal ON public.kegiatan_magang (peserta_id, tanggal DESC);
CREATE INDEX IF NOT EXISTS idx_notifikasi_user_read ON public.notifikasi (user_id, is_read, created_at DESC);
