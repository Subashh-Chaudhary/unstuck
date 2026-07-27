enum EntryType { quote, vocabulary, note }

class ReadingEntry {
  final String id;
  final String date;
  final String bookTitle;
  final String author;
  final String? chapter;
  final String content;
  final String? phonetic;
  final String? word;
  final String analysis;
  final String? plainEnglishMeaning;
  final List<String> tags;
  final EntryType type;
  bool isBookmarked;

  ReadingEntry({
    required this.id,
    required this.date,
    required this.bookTitle,
    required this.author,
    this.chapter,
    required this.content,
    this.phonetic,
    this.word,
    required this.analysis,
    this.plainEnglishMeaning,
    required this.tags,
    required this.type,
    this.isBookmarked = true,
  });

  static List<ReadingEntry> initialEntries() {
    return [
      ReadingEntry(
        id: '1',
        date: '14 OCT 2023 · 09:30 AM',
        bookTitle: 'The Great Gatsby',
        author: 'F. Scott Fitzgerald',
        chapter: 'Chapter I',
        content:
            '"In my younger and more vulnerable years my father gave me some advice that I\'ve been turning over in my mind ever since."',
        analysis:
            'The opening lines establish Nick Carraway\'s narrative voice—reflective, privileged, yet observational. The term "vulnerable" suggests an openness to experience that defines his journey through West Egg\'s decadence.',
        plainEnglishMeaning:
            'When Nick was young, his father told him not to criticize people because not everyone had the same advantages he had. This taught him to reserve judgment.',
        tags: ['Narrative', 'Intro'],
        type: EntryType.quote,
        isBookmarked: true,
      ),
      ReadingEntry(
        id: '2',
        date: '12 OCT 2023 · 11:45 PM',
        bookTitle: 'Meditations',
        author: 'Marcus Aurelius',
        chapter: 'Book V',
        content: '"The soul becomes dyed with the color of its thoughts."',
        analysis:
            'Marcus Aurelius emphasizes the internal transformation caused by persistent mental habits. The metaphor of "dye" suggests a deep, permanent shift in character based on intentional focus.',
        plainEnglishMeaning:
            'Whatever you spend time thinking about shapes your mindset and mood permanently. If you think noble thoughts, your mind becomes noble.',
        tags: ['Stoicism', 'Soul'],
        type: EntryType.quote,
        isBookmarked: true,
      ),
      ReadingEntry(
        id: '3',
        date: '10 OCT 2023 · 04:20 PM',
        bookTitle: 'Collected Essays',
        author: 'Virginia Woolf',
        word: 'Ephemeral',
        phonetic: '/əˈfem(ə)rəl/ • Adjective',
        content:
            'Lasting for a very short time. Originally used in a biological context for organisms with a one-day life cycle.',
        analysis:
            'Used frequently in modern literature to contrast transient human emotions with permanent architectural structures.',
        plainEnglishMeaning:
            'Something that vanishes quickly, like morning dew, a fleeting memory, or a short-lived trend.',
        tags: ['Linguistics'],
        type: EntryType.vocabulary,
        isBookmarked: true,
      ),
      ReadingEntry(
        id: '4',
        date: '08 OCT 2023 · 08:05 AM',
        bookTitle: 'A Room of One\'s Own',
        author: 'Virginia Woolf',
        chapter: 'Chapter I',
        content:
            '"A woman must have money and a room of her own if she is to write fiction."',
        analysis:
            'Virginia Woolf addresses the material conditions necessary for intellectual freedom. The "room" is both a literal space and a symbol of independence.',
        plainEnglishMeaning:
            'Creative genius requires financial security and uninterrupted personal space. Without basic freedom from hardship, talent remains silenced.',
        tags: ['Feminism', 'Autonomy'],
        type: EntryType.quote,
        isBookmarked: false,
      ),
      ReadingEntry(
        id: '5',
        date: '05 OCT 2023 · 02:15 PM',
        bookTitle: 'Zen and the Art of Motorcycle Maintenance',
        author: 'Robert M. Pirsig',
        chapter: 'Chapter IV',
        content:
            'What is good, Phaedrus, and what is not good—need we ask anyone to tell us these things? The concept of Quality began to reveal its true, elusive nature.',
        analysis:
            'Pirsig explores Quality as a pre-intellectual reality before subject and object split in rational analysis.',
        plainEnglishMeaning:
            'Imagine trying to put a sunset into a small wooden box. As soon as you close the lid, you don\'t have the sunset anymore—you just have a box.',
        tags: ['Philosophy', 'Quality'],
        type: EntryType.note,
        isBookmarked: true,
      ),
    ];
  }
}
