-- Enable Extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- Define Custom Enums
CREATE TYPE reading_status_enum AS ENUM (
  'want_to_read', 
  'currently_reading', 
  'completed', 
  'dnf'
);

CREATE TYPE entry_type_enum AS ENUM (
  'quote', 
  'vocabulary', 
  'note', 
  'explanation'
);

-- 1. Profiles Table (Linked 1:1 with auth.users)
CREATE TABLE public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT,
    avatar_url TEXT,
    bio TEXT,
    preferred_language TEXT DEFAULT 'en',
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- 2. Genres & User Preferred Genres Tables
CREATE TABLE public.genres (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT UNIQUE NOT NULL,
    description TEXT,
    icon_name TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE TABLE public.user_genres (
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    genre_id UUID REFERENCES public.genres(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    PRIMARY KEY (user_id, genre_id)
);

-- 3. Books & Book Genres Tables
CREATE TABLE public.books (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title TEXT NOT NULL,
    author TEXT NOT NULL,
    isbn TEXT,
    description TEXT,
    cover_url TEXT,
    publisher TEXT,
    publication_year INT,
    created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    is_verified BOOLEAN DEFAULT true NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE TABLE public.book_genres (
    book_id UUID REFERENCES public.books(id) ON DELETE CASCADE,
    genre_id UUID REFERENCES public.genres(id) ON DELETE CASCADE,
    PRIMARY KEY (book_id, genre_id)
);

-- 4. User Books (Bookshelf & Reading Progress)
CREATE TABLE public.user_books (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    book_id UUID NOT NULL REFERENCES public.books(id) ON DELETE CASCADE,
    status reading_status_enum DEFAULT 'currently_reading' NOT NULL,
    rating NUMERIC(3, 1) CHECK (rating >= 0 AND rating <= 5),
    personal_notes TEXT,
    started_at TIMESTAMPTZ,
    finished_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    CONSTRAINT unique_user_book UNIQUE (user_id, book_id)
);

-- 5. Tags Table
CREATE TABLE public.tags (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL,
    is_system BOOLEAN DEFAULT false NOT NULL,
    created_by UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    CONSTRAINT unique_tag_per_scope UNIQUE (name, created_by)
);

-- 6. Reading Entries & Entry Tags Tables
CREATE TABLE public.reading_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    book_id UUID REFERENCES public.books(id) ON DELETE SET NULL,
    user_book_id UUID REFERENCES public.user_books(id) ON DELETE SET NULL,
    
    book_title TEXT NOT NULL,
    author TEXT NOT NULL,
    chapter TEXT,
    page_number INT,
    
    entry_type entry_type_enum DEFAULT 'quote' NOT NULL,
    
    target_content TEXT NOT NULL,
    context_before TEXT,
    context_after TEXT,
    
    word TEXT,
    phonetic TEXT,
    
    analysis TEXT NOT NULL,
    plain_english_meaning TEXT,
    
    scanned_image_url TEXT,
    
    is_bookmarked BOOLEAN DEFAULT true NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE TABLE public.reading_entry_tags (
    reading_entry_id UUID REFERENCES public.reading_entries(id) ON DELETE CASCADE,
    tag_id UUID REFERENCES public.tags(id) ON DELETE CASCADE,
    PRIMARY KEY (reading_entry_id, tag_id)
);

-- Performance Indexes
CREATE INDEX idx_user_books_user_status ON public.user_books(user_id, status);
CREATE INDEX idx_reading_entries_user ON public.reading_entries(user_id, created_at DESC);
CREATE INDEX idx_reading_entries_bookmarked ON public.reading_entries(user_id) WHERE is_bookmarked = true;
CREATE INDEX idx_books_search ON public.books USING gin ((title || ' ' || author) gin_trgm_ops);
CREATE INDEX idx_reading_entries_search ON public.reading_entries USING gin ((target_content || ' ' || analysis) gin_trgm_ops);

-- Enable Row Level Security (RLS)
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.genres ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_genres ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.books ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.book_genres ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_books ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tags ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reading_entries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reading_entry_tags ENABLE ROW LEVEL SECURITY;

-- Row Level Security Policies
CREATE POLICY "Public profiles viewable by everyone" ON public.profiles FOR SELECT USING (true);
CREATE POLICY "Users update own profile" ON public.profiles FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Genres viewable by authenticated users" ON public.genres FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "Users view own genre preferences" ON public.user_genres FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users insert own genre preferences" ON public.user_genres FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users delete own genre preferences" ON public.user_genres FOR DELETE USING (auth.uid() = user_id);

CREATE POLICY "Books viewable by authenticated users" ON public.books FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Users insert custom books" ON public.books FOR INSERT WITH CHECK (auth.uid() = created_by OR created_by IS NULL);
CREATE POLICY "Users update own custom books" ON public.books FOR UPDATE USING (auth.uid() = created_by);

CREATE POLICY "Book genres viewable by authenticated users" ON public.book_genres FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "Users manage own bookshelf" ON public.user_books FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Tags viewable by user" ON public.tags FOR SELECT USING (is_system = true OR created_by = auth.uid());
CREATE POLICY "Users insert custom tags" ON public.tags FOR INSERT WITH CHECK (auth.uid() = created_by);

CREATE POLICY "Users manage own reading entries" ON public.reading_entries FOR ALL USING (auth.uid() = user_id);
CREATE POLICY "Users manage own reading entry tags" ON public.reading_entry_tags FOR ALL USING (
    EXISTS (SELECT 1 FROM public.reading_entries re WHERE re.id = reading_entry_id AND re.user_id = auth.uid())
);

-- Automated Triggers & Functions

-- 1. Auto-create profile on Google signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, email, full_name, avatar_url)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'name', ''),
    COALESCE(NEW.raw_user_meta_data->>'avatar_url', NEW.raw_user_meta_data->>'picture', '')
  )
  ON CONFLICT (id) DO UPDATE SET
    email = EXCLUDED.email,
    full_name = EXCLUDED.full_name,
    avatar_url = EXCLUDED.avatar_url,
    updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 2. Auto update updated_at timestamp
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_profiles BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trigger_update_books BEFORE UPDATE ON public.books FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trigger_update_user_books BEFORE UPDATE ON public.user_books FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trigger_update_reading_entries BEFORE UPDATE ON public.reading_entries FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
