-- ==============================================================================
-- MIGRATION: EMAIL + PASSWORD AUTH & FIRST-TIME / RETURNING USER TRACKING
-- ==============================================================================

-- 1. Tambahkan kolom pelacakan registrasi & riwayat login pada public.profiles
ALTER TABLE public.profiles
    ADD COLUMN IF NOT EXISTS is_registered BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN IF NOT EXISTS first_login_at TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS last_login_at TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS login_count INTEGER NOT NULL DEFAULT 0;

-- 2. Perbarui fungsi trigger handle_new_user() untuk registrasi email/password
--    Menandai pengguna baru sebagai sudah terdaftar (is_registered = TRUE)
--    sehingga pada login berikutnya tidak perlu registrasi ulang.
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
    assigned_role user_role := 'peserta';
    user_name TEXT;
    raw_role TEXT;
BEGIN
    raw_role := LOWER(COALESCE(new.raw_user_meta_data->>'role', 'peserta'));
    IF raw_role IN ('peserta', 'perusahaan', 'admin') THEN
        assigned_role := raw_role::user_role;
    ELSE
        assigned_role := 'peserta';
    END IF;

    user_name := COALESCE(
        new.raw_user_meta_data->>'nama_lengkap',
        new.raw_user_meta_data->>'full_name',
        new.raw_user_meta_data->>'name',
        split_part(COALESCE(new.email, 'Pengguna'), '@', 1)
    );

    INSERT INTO public.profiles (
        id,
        email,
        nama_lengkap,
        role,
        is_registered,
        first_login_at,
        last_login_at,
        login_count
    )
    VALUES (
        new.id,
        COALESCE(new.email, ''),
        user_name,
        assigned_role,
        TRUE,
        NOW(),
        NOW(),
        1
    )
    ON CONFLICT (id) DO UPDATE SET
        email = EXCLUDED.email,
        nama_lengkap = COALESCE(EXCLUDED.nama_lengkap, public.profiles.nama_lengkap),
        is_registered = TRUE;

    IF assigned_role = 'peserta' THEN
        INSERT INTO public.peserta_details (user_id)
        VALUES (new.id)
        ON CONFLICT (user_id) DO NOTHING;
    ELSIF assigned_role = 'perusahaan' THEN
        INSERT INTO public.perusahaan_details (user_id, nama_perusahaan)
        VALUES (new.id, COALESCE(new.raw_user_meta_data->>'nama_perusahaan', user_name))
        ON CONFLICT (user_id) DO NOTHING;
    END IF;

    INSERT INTO public.notifikasi (user_id, judul, pesan, tipe)
    VALUES (
        new.id,
        'Selamat Datang di Aplikasi Magang!',
        'Registrasi akun Anda berhasil. Untuk login berikutnya, cukup masuk dengan email dan password yang sama.',
        'success'
    );

    RETURN new;
EXCEPTION
    WHEN OTHERS THEN
        RAISE WARNING 'Error pada handle_new_user trigger: %', SQLERRM;
        RETURN new;
END;
$$;

-- 3. RPC untuk mengecek apakah email sudah pernah terdaftar (dipanggil sebelum login)
--    Mengembalikan TRUE jika sudah pernah registrasi, FALSE jika pengguna pertama kali.
CREATE OR REPLACE FUNCTION public.check_email_registered(check_email TEXT)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.profiles
        WHERE LOWER(email) = LOWER(TRIM(check_email))
          AND is_registered = TRUE
    );
$$;

GRANT EXECUTE ON FUNCTION public.check_email_registered(TEXT) TO anon, authenticated;

-- 4. RPC untuk mencatat login pengguna yang sudah terdaftar (berkelanjutan)
CREATE OR REPLACE FUNCTION public.record_user_login()
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    UPDATE public.profiles
    SET
        first_login_at = COALESCE(first_login_at, NOW()),
        last_login_at = NOW(),
        login_count = COALESCE(login_count, 0) + 1,
        updated_at = NOW()
    WHERE id = auth.uid();
END;
$$;

GRANT EXECUTE ON FUNCTION public.record_user_login() TO authenticated;
