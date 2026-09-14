import 'package:flutter/material.dart';
import '../models/scan_context.dart';
import '../models/scanned_passage.dart';
import '../models/reading_entry.dart';
import '../services/bookshelf_service.dart';
import '../services/gemini_service.dart';
import '../services/reading_entries_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/text_selection_overlay.dart';

/// Minimalist Reader Screen to pick stuck phrase & process AI context.
class PassageSelectionScreen extends StatefulWidget {
  final ScannedPassageSelection initialSelection;
  final Function(ReadingEntry entry)? onAnalysisCompleted;
  final String bookTitle;
  final String author;
  final String? chapter;
  final ScanContext? scanContext;

  const PassageSelectionScreen({
    super.key,
    required this.initialSelection,
    this.onAnalysisCompleted,
    this.bookTitle = QuickScanContext.fallbackTitle,
    this.author = QuickScanContext.fallbackAuthor,
    this.chapter,
    this.scanContext,
  });

  @override
  State<PassageSelectionScreen> createState() => _PassageSelectionScreenState();
}

class _PassageSelectionScreenState extends State<PassageSelectionScreen> {
  late ScannedPassageSelection _selection;
  final GeminiService _geminiService = GeminiService();
  final ReadingEntriesService _entriesService = ReadingEntriesService();
  final BookshelfService _bookshelfService = BookshelfService();
  bool _isAnalyzing = false;

  @override
  void initState() {
    super.initState();
    _selection = widget.initialSelection;
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _updateTargetSelection(int paragraphIndex, Set<int> selectedLines, String targetPhrase) {
    setState(() {
      _selection = _selection.copyWith(
        targetParagraphIndex: paragraphIndex,
        selectedLineIndices: selectedLines,
        targetPhrase: targetPhrase,
      );
    });
  }

  void _cycleContextDepth() {
    int current = _selection.contextBeforeCount;
    int nextCount;
    if (current >= 2) {
      nextCount = 0;
    } else if (current == 0) {
      nextCount = 1;
    } else {
      nextCount = 2;
    }

    setState(() {
      _selection = _selection.copyWith(
        contextBeforeCount: nextCount,
        contextAfterCount: nextCount,
      );
    });
  }

  Future<void> _startGeminiAnalysis() async {
    if (_isAnalyzing) return;

    setState(() {
      _isAnalyzing = true;
    });

    try {
      final entry = await _geminiService
          .analyzePassage(
            selection: _selection,
            bookTitle: widget.bookTitle,
            author: widget.author,
          )
          .timeout(const Duration(seconds: 30));

      if (!mounted) return;

      // Persist to Supabase in the background (fire-and-forget)
      _entriesService.saveEntry(entry, scanContext: widget.scanContext);

      // Auto-upsert book to Bookshelf when using book context
      final ctx = widget.scanContext;
      if (ctx is BookScanContext && ctx.bookId == null) {
        // User typed a title manually — create the book entry
        _bookshelfService.upsertBook(
          title: ctx.bookTitle,
          author: ctx.author,
        );
      }

      if (widget.onAnalysisCompleted != null) {
        widget.onAnalysisCompleted!(entry);
      }
      Navigator.of(context).pop(entry);
    } on GeminiServiceException catch (e) {
      // Gemini failed with a known, typed error — show an honest message
      // and let the user retry. Do NOT save a fake entry.
      debugPrint('Gemini analysis failed: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.wifi_off_rounded, color: AppColors.accentGold, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'AI analysis unavailable. Check your connection and try again.',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.primary,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xF21E1E22),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.accentGold, width: 1),
          ),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'Retry',
            textColor: AppColors.accentGold,
            onPressed: _startGeminiAnalysis,
          ),
        ),
      );
    } catch (e) {
      // Unexpected error (timeout, network exception, etc.)
      debugPrint('Gemini analysis unexpected error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Something went wrong. Please try again.',
            style: AppTypography.labelSmall.copyWith(color: AppColors.primary),
          ),
          backgroundColor: const Color(0xF21E1E22),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Retry',
            textColor: AppColors.accentGold,
            onPressed: _startGeminiAnalysis,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F12),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white70, size: 18),
          onPressed: _isAnalyzing ? null : () => Navigator.of(context).pop(),
        ),
        title: widget.scanContext is BookScanContext
            ? _buildBookContextChip()
            : Text(
                'QUICK SCAN',
                style: AppTypography.labelCaps.copyWith(
                  color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
                  letterSpacing: 1.6,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // Reader Document View
          Positioned.fill(
            child: ScannedTextSelectionOverlay(
              selection: _selection,
              onSelectionChanged: _updateTargetSelection,
            ),
          ),

          // Floating Minimal Glass Dock
          Positioned(
            left: 16,
            right: 16,
            bottom: 20,
            child: _buildFloatingDock(),
          ),

          if (_isAnalyzing) _buildLoadingOverlay(),
        ],
      ),
    );
  }

  Widget _buildBookContextChip() {
    final ctx = widget.scanContext as BookScanContext;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.accentGold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accentGold.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.menu_book_rounded, size: 13, color: AppColors.accentGold),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              ctx.bookTitle,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.accentGold,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingDock() {
    final hasSelection = _selection.targetPhrase.isNotEmpty && _selection.targetParagraphIndex != -1;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E24).withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasSelection
              ? AppColors.accentGold.withValues(alpha: 0.45)
              : AppColors.cardBorder.withValues(alpha: 0.25),
          width: 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 24,
            offset: Offset(0, 8),
          )
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Selected Phrase Preview
          Row(
            children: [
              Icon(
                hasSelection ? Icons.star_rounded : Icons.touch_app_outlined,
                size: 15,
                color: hasSelection ? AppColors.accentGold : AppColors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasSelection
                      ? '"${_selection.targetPhrase}"'
                      : 'Select the stuck phrase in text above',
                  style: AppTypography.bodySans.copyWith(
                    color: hasSelection ? Colors.white : AppColors.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: hasSelection ? FontWeight.w600 : FontWeight.normal,
                    fontStyle: hasSelection ? FontStyle.italic : FontStyle.normal,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Action Controls Row
          Row(
            children: [
              // Context Depth Chip
              InkWell(
                onTap: hasSelection ? _cycleContextDepth : null,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.layers_outlined, size: 14, color: AppColors.accentGold),
                      const SizedBox(width: 6),
                      Text(
                        !hasSelection
                            ? 'Context: ±2 Para'
                            : _selection.contextBeforeCount == 0
                                ? 'Context: Off'
                                : 'Context: ±${_selection.contextBeforeCount} Para',
                        style: AppTypography.labelSmall.copyWith(
                          color: _selection.contextBeforeCount == 0 ? Colors.white54 : AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Unstuck AI Button
              Expanded(
                child: ElevatedButton(
                  onPressed: (hasSelection && !_isAnalyzing) ? _startGeminiAnalysis : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: hasSelection ? AppColors.accentGold : Colors.grey.shade800,
                    foregroundColor: hasSelection ? Colors.black : Colors.white38,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: hasSelection ? 2 : 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        size: 16,
                        color: hasSelection ? Colors.black : Colors.white38,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        hasSelection ? 'UNSTUCK WITH AI' : 'SELECT STUCK PHRASE',
                        style: AppTypography.labelCaps.copyWith(
                          color: hasSelection ? Colors.black : Colors.white38,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.1,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.82),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            margin: const EdgeInsets.symmetric(horizontal: 28),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E24),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.accentGold.withValues(alpha: 0.6),
                width: 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.8,
                    color: AppColors.accentGold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'UNSTUCKING WITH GEMINI AI...',
                  style: AppTypography.labelCaps.copyWith(
                    color: AppColors.accentGold,
                    letterSpacing: 1.3,
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
