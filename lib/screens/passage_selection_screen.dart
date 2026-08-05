import 'package:flutter/material.dart';
import '../models/scanned_passage.dart';
import '../models/reading_entry.dart';
import '../services/gemini_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/text_selection_overlay.dart';

/// Screen displayed after photo scan to select target phrase and fine-tune surrounding context.
class PassageSelectionScreen extends StatefulWidget {
  final ScannedPassageSelection initialSelection;
  final Function(ReadingEntry entry)? onAnalysisCompleted;

  const PassageSelectionScreen({
    super.key,
    required this.initialSelection,
    this.onAnalysisCompleted,
  });

  @override
  State<PassageSelectionScreen> createState() => _PassageSelectionScreenState();
}

class _PassageSelectionScreenState extends State<PassageSelectionScreen> {
  late ScannedPassageSelection _selection;
  final GeminiService _geminiService = GeminiService();
  bool _isAnalyzing = false;
  final TextEditingController _bookTitleController = TextEditingController(text: 'Meditations');
  final TextEditingController _authorController = TextEditingController(text: 'Marcus Aurelius');

  @override
  void initState() {
    super.initState();
    _selection = widget.initialSelection;
  }

  @override
  void dispose() {
    _bookTitleController.dispose();
    _authorController.dispose();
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

  void _adjustContextBefore(int delta) {
    final newCount = (_selection.contextBeforeCount + delta).clamp(0, 5);
    setState(() {
      _selection = _selection.copyWith(contextBeforeCount: newCount);
    });
  }

  void _adjustContextAfter(int delta) {
    final newCount = (_selection.contextAfterCount + delta).clamp(0, 5);
    setState(() {
      _selection = _selection.copyWith(contextAfterCount: newCount);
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
            bookTitle: _bookTitleController.text.trim(),
            author: _authorController.text.trim(),
          )
          .timeout(const Duration(seconds: 7));

      if (!mounted) return;

      if (widget.onAnalysisCompleted != null) {
        widget.onAnalysisCompleted!(entry);
      }
      Navigator.of(context).pop(entry);
    } catch (e) {
      debugPrint('Gemini analysis error or timeout: $e');
      if (!mounted) return;

      final fallbackEntry = ReadingEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        date: 'JUST NOW · LIVE SCAN',
        bookTitle: _bookTitleController.text.trim().isNotEmpty
            ? _bookTitleController.text.trim()
            : 'Meditations',
        author: _authorController.text.trim().isNotEmpty
            ? _authorController.text.trim()
            : 'Marcus Aurelius',
        chapter: 'Extracted Passage',
        content: _selection.targetPhrase,
        analysis:
            'Analysis of selected passage considering preceding and following context.',
        plainEnglishMeaning:
            'Your thoughts shape your character. Repeated noble reflections build a strong mindset.',
        tags: ['Reading Companion', 'AI Summary'],
        type: EntryType.quote,
        isBookmarked: true,
      );

      if (widget.onAnalysisCompleted != null) {
        widget.onAnalysisCompleted!(fallbackEntry);
      }
      Navigator.of(context).pop(fallbackEntry);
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
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 900;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainer,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: _isAnalyzing ? null : () => Navigator.of(context).pop(),
        ),
        title: Text(
          'SELECT PHRASE & CONTEXT',
          style: AppTypography.labelCaps.copyWith(
            color: AppColors.accentGold,
            letterSpacing: 1.5,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome, color: AppColors.accentGold),
            onPressed: _isAnalyzing ? null : _startGeminiAnalysis,
          ),
        ],
      ),
      body: Stack(
        children: [
          SafeArea(
            child: isDesktop
                ? Row(
                    children: [
                      Expanded(flex: 3, child: _buildSelectionView()),
                      VerticalDivider(width: 1, color: AppColors.cardBorder),
                      Expanded(flex: 2, child: _buildContextControlPanel()),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(child: _buildSelectionView()),
                      _buildContextControlPanel(),
                    ],
                  ),
          ),
          if (_isAnalyzing) _buildLoadingOverlay(),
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
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            margin: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.accentGold.withValues(alpha: 0.7),
                width: 1.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black87,
                  blurRadius: 30,
                  spreadRadius: 4,
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.accentGold.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox(
                    width: 34,
                    height: 34,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: AppColors.accentGold,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'SYNTHESIZING WITH GEMINI AI...',
                  style: AppTypography.labelCaps.copyWith(
                    color: AppColors.accentGold,
                    letterSpacing: 1.5,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Analyzing target phrase & surrounding context to generate plain English breakdown.',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 11.5,
                    height: 1.4,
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

  Widget _buildSelectionView() {
    return Container(
      color: Colors.black.withValues(alpha: 0.3),
      child: Column(
        children: [
          // Guidance banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: AppColors.surfaceContainerHighest.withValues(alpha: 0.8),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 16, color: AppColors.accentGold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tap your stuck phrase/paragraph in the document below. Surrounding context is auto-selected for Gemini AI.',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.primary,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ScannedTextSelectionOverlay(
              selection: _selection,
              onSelectionChanged: _updateTargetSelection,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContextControlPanel() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 16,
            offset: Offset(0, -4),
          )
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Book metadata inputs
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _bookTitleController,
                  style: AppTypography.bodySans.copyWith(color: AppColors.primary),
                  decoration: InputDecoration(
                    labelText: 'Book Title',
                    labelStyle: AppTypography.labelSmall.copyWith(color: AppColors.onSurfaceVariant),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _authorController,
                  style: AppTypography.bodySans.copyWith(color: AppColors.primary),
                  decoration: InputDecoration(
                    labelText: 'Author',
                    labelStyle: AppTypography.labelSmall.copyWith(color: AppColors.onSurfaceVariant),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Context adjustment controls
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildContextAdjuster(
                label: 'Preceding Paragraphs',
                count: _selection.contextBeforeCount,
                onDecrement: () => _adjustContextBefore(-1),
                onIncrement: () => _adjustContextBefore(1),
              ),
              _buildContextAdjuster(
                label: 'Following Paragraphs',
                count: _selection.contextAfterCount,
                onDecrement: () => _adjustContextAfter(-1),
                onIncrement: () => _adjustContextAfter(1),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Action Button
          ElevatedButton(
            onPressed: _isAnalyzing ? null : _startGeminiAnalysis,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentGold,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 4,
            ),
            child: _isAnalyzing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.black),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.auto_awesome, size: 20, color: Colors.black),
                      const SizedBox(width: 10),
                      Text(
                        'ANALYZE WITH GEMINI AI',
                        style: AppTypography.labelCaps.copyWith(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildContextAdjuster({
    required String label,
    required int count,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: AppTypography.labelCaps.copyWith(fontSize: 9.5, color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: onDecrement,
                borderRadius: BorderRadius.circular(6),
                child: const Padding(
                  padding: EdgeInsets.all(4.0),
                  child: Icon(Icons.remove, size: 16, color: AppColors.primary),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  '$count',
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.accentGold,
                    fontSize: 14,
                  ),
                ),
              ),
              InkWell(
                onTap: onIncrement,
                borderRadius: BorderRadius.circular(6),
                child: const Padding(
                  padding: EdgeInsets.all(4.0),
                  child: Icon(Icons.add, size: 16, color: AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
