import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../models/scan_context.dart';
import '../../domain/repositories/scan_context_repository.dart';

class ScanContextRepositoryImpl implements ScanContextRepository {
  const ScanContextRepositoryImpl([this._prefs]);

  final SharedPreferences? _prefs;
  static const _storageKey = 'unstuck_last_scan_context';

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ?? await SharedPreferences.getInstance();
  }

  @override
  Future<ScanContext?> loadSavedContext() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return null;

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final type = map['type'] as String?;
      if (type == 'quick') {
        return const QuickScanContext();
      } else if (type == 'book') {
        return BookScanContext(
          bookTitle: map['bookTitle'] as String? ?? QuickScanContext.fallbackTitle,
          author: map['author'] as String? ?? QuickScanContext.fallbackAuthor,
          bookId: map['bookId'] as String?,
          userBookId: map['userBookId'] as String?,
          chapter: map['chapter'] as String?,
        );
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<void> saveContext(ScanContext context) async {
    final prefs = await _getPrefs();
    if (context is QuickScanContext) {
      await prefs.setString(_storageKey, jsonEncode({'type': 'quick'}));
    } else if (context is BookScanContext) {
      await prefs.setString(
        _storageKey,
        jsonEncode({
          'type': 'book',
          'bookTitle': context.bookTitle,
          'author': context.author,
          'bookId': context.bookId,
          'userBookId': context.userBookId,
          'chapter': context.chapter,
        }),
      );
    }
  }
}
