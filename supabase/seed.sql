-- Initial System Genres
INSERT INTO public.genres (name, description, icon_name) VALUES
('Philosophy', 'Classical, modern, and analytical philosophy', 'menu_book'),
('Stoicism', 'Ethics, self-control, and resilience', 'self_improvement'),
('Classics', 'Classic Western and World literature', 'auto_stories'),
('Moral Philosophy', 'Ethics, duty, and human behavior', 'balance'),
('Epistemology', 'Study of knowledge, truth, and belief', 'psychology'),
('Feminism & Gender', 'Social philosophy and gender studies', 'diversity_3'),
('Fiction', 'Novels, drama, and literary fiction', 'book')
ON CONFLICT DO NOTHING;

-- Initial System Tags
INSERT INTO public.tags (name, is_system) VALUES
('Narrative', true),
('Intro', true),
('Stoicism', true),
('Soul', true),
('Linguistics', true),
('Feminism', true),
('Autonomy', true),
('Philosophy', true),
('Quality', true)
ON CONFLICT DO NOTHING;
