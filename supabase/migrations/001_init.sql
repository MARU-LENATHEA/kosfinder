-- KosFinder v1 Initial Schema & Row Level Security (RLS)

-- 1. Tabel profiles (1:1 dengan auth.users)
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  name text NOT NULL,
  whatsapp_number text NOT NULL,
  role text NOT NULL DEFAULT 'owner' CHECK (role IN ('owner', 'admin')),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 2. Tabel kos (N:1 dengan profiles)
CREATE TABLE IF NOT EXISTS public.kos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL DEFAULT auth.uid() REFERENCES public.profiles(id) ON DELETE CASCADE,
  name text NOT NULL,
  area text NOT NULL,
  address text NOT NULL,
  category text NOT NULL CHECK (category IN ('Putra', 'Putri', 'Campur')),
  price_per_month integer NOT NULL CHECK (price_per_month > 0),
  available_rooms integer NOT NULL DEFAULT 0 CHECK (available_rooms >= 0),
  facilities text[] NOT NULL DEFAULT '{}',
  description text NOT NULL DEFAULT '',
  whatsapp_number text NOT NULL,
  gmaps_url text NOT NULL,
  photo_url text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_kos_owner_id ON public.kos(owner_id);
CREATE INDEX IF NOT EXISTS idx_kos_filter ON public.kos(category, price_per_month);

-- Trigger untuk memperbarui updated_at otomatis
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_kos_updated_at ON public.kos;
CREATE TRIGGER trg_kos_updated_at
  BEFORE UPDATE ON public.kos
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- 3. Helper fungsi peran (menghindari rekursi RLS pada profiles)
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role = 'admin'
  );
$$;

CREATE OR REPLACE FUNCTION public.current_user_role()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT role FROM public.profiles WHERE id = auth.uid();
$$;

-- 4. Aktifkan RLS & Policy untuk profiles
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Profil dapat dilihat pemilik sendiri atau admin" ON public.profiles;
CREATE POLICY "Profil dapat dilihat pemilik sendiri atau admin"
  ON public.profiles FOR SELECT
  TO authenticated
  USING (auth.uid() = id OR public.is_admin());

DROP POLICY IF EXISTS "User dapat membuat profil owner sendiri" ON public.profiles;
CREATE POLICY "User dapat membuat profil owner sendiri"
  ON public.profiles FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = id AND role = 'owner');

DROP POLICY IF EXISTS "User dapat mengubah profil sendiri tanpa ubah role" ON public.profiles;
CREATE POLICY "User dapat mengubah profil sendiri tanpa ubah role"
  ON public.profiles FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id AND role = public.current_user_role());

-- 5. Aktifkan RLS & Policy untuk kos
ALTER TABLE public.kos ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Publik dapat melihat semua kos" ON public.kos;
CREATE POLICY "Publik dapat melihat semua kos"
  ON public.kos FOR SELECT
  TO anon, authenticated
  USING (true);

DROP POLICY IF EXISTS "Pemilik dapat menambah kos miliknya" ON public.kos;
CREATE POLICY "Pemilik dapat menambah kos miliknya"
  ON public.kos FOR INSERT
  TO authenticated
  WITH CHECK (owner_id = auth.uid());

DROP POLICY IF EXISTS "Pemilik hanya dapat mengubah kos miliknya" ON public.kos;
CREATE POLICY "Pemilik hanya dapat mengubah kos miliknya"
  ON public.kos FOR UPDATE
  TO authenticated
  USING (owner_id = auth.uid())
  WITH CHECK (owner_id = auth.uid());

DROP POLICY IF EXISTS "Pemilik atau admin dapat menghapus kos" ON public.kos;
CREATE POLICY "Pemilik atau admin dapat menghapus kos"
  ON public.kos FOR DELETE
  TO authenticated
  USING (owner_id = auth.uid() OR public.is_admin());

-- 6. Storage bucket kos-photos & RLS policy
INSERT INTO storage.buckets (id, name, public)
VALUES ('kos-photos', 'kos-photos', true)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Publik dapat melihat foto kos" ON storage.objects;
CREATE POLICY "Publik dapat melihat foto kos"
  ON storage.objects FOR SELECT
  TO anon, authenticated
  USING (bucket_id = 'kos-photos');

DROP POLICY IF EXISTS "Pemilik dapat mengunggah foto ke folder sendiri" ON storage.objects;
CREATE POLICY "Pemilik dapat mengunggah foto ke folder sendiri"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'kos-photos'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

DROP POLICY IF EXISTS "Pemilik dapat mengubah foto miliknya" ON storage.objects;
CREATE POLICY "Pemilik dapat mengubah foto miliknya"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'kos-photos'
    AND auth.uid()::text = (storage.foldername(name))[1]
  )
  WITH CHECK (
    bucket_id = 'kos-photos'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

DROP POLICY IF EXISTS "Pemilik atau admin dapat menghapus foto kos" ON storage.objects;
CREATE POLICY "Pemilik atau admin dapat menghapus foto kos"
  ON storage.objects FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'kos-photos'
    AND (
      auth.uid()::text = (storage.foldername(name))[1]
      OR public.is_admin()
    )
  );

-- 7. Hak akses dasar role anon & authenticated pada schema dan tabel public
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT ON public.kos TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.kos TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.profiles TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION public.current_user_role() TO authenticated;
