-- ============================================================
-- Migration: User Preferences & Onboarding
-- Extends the initial schema with per-user reading preferences
-- stored after first-login onboarding wizard.
-- All columns are nullable to support full skip.
-- ============================================================

-- 1. Add onboarding completion flag to profiles
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS has_completed_onboarding BOOLEAN DEFAULT false NOT NULL;

-- 2. User Preferences Table
--    One row per user, upserted after the onboarding wizard.
--    Genres are stored in the existing user_genres join table.
CREATE TABLE IF NOT EXISTS public.user_preferences (
    user_id           UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,

    -- 'under_16' | '16_25' | '26_40' | 'over_40'
    age_range         TEXT CHECK (age_range IN ('under_16', '16_25', '26_40', 'over_40')),

    -- 'curious_student' | 'deep_thinker' | 'casual_reader' | 'academic'
    reader_personality TEXT CHECK (reader_personality IN ('curious_student', 'deep_thinker', 'casual_reader', 'academic')),

    -- 'under_15min' | '15_30min' | '30_60min' | 'over_60min'
    reading_duration  TEXT CHECK (reading_duration IN ('under_15min', '15_30min', '30_60min', 'over_60min')),

    -- ISO 639-1 language code, e.g. 'en', 'ne', 'hi', 'es', 'fr'
    -- Mirrors and overrides profiles.preferred_language
    preferred_language TEXT DEFAULT 'en',

    updated_at        TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- 3. Trigger: auto-update updated_at on user_preferences
CREATE TRIGGER trigger_update_user_preferences
  BEFORE UPDATE ON public.user_preferences
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- 4. Enable Row Level Security
ALTER TABLE public.user_preferences ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users manage own preferences"
  ON public.user_preferences
  FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- 5. Seed built-in genres (idempotent — uses ON CONFLICT DO NOTHING)
INSERT INTO public.genres (name, description, icon_name) VALUES
  ('Fantasy',             'Magic, mythical worlds, and epic adventures',           'auto_awesome'),
  ('Philosophy',          'Existential questions, ethics, and logic',              'psychology'),
  ('History',             'Historical events, civilisations, and biographies',     'history_edu'),
  ('Science',             'Natural sciences, physics, biology, and cosmology',     'science'),
  ('Self-Help',           'Personal growth, productivity, and mindset',            'self_improvement'),
  ('Poetry',              'Verse, lyrical prose, and literary expression',         'format_quote'),
  ('Mystery',             'Crime fiction, thrillers, and detective stories',       'search'),
  ('Biography',           'Life stories of remarkable people',                    'person'),
  ('Classic Literature',  'Timeless works from the literary canon',               'menu_book'),
  ('Religion & Spirituality', 'Faith traditions, mysticism, and scripture',       'church'),
  ('Politics & Society',  'Governance, sociology, and cultural commentary',       'account_balance'),
  ('Other',               'Everything else worth reading',                         'library_books')
ON CONFLICT (name) DO NOTHING;
