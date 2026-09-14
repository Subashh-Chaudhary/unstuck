import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_spacing.dart';
import '../models/reading_entry.dart';
import '../services/reading_entries_service.dart';
import '../widgets/auth_profile_button.dart';

class ExplanationSheet extends StatefulWidget {
  final ReadingEntry entry;
  final VoidCallback? onSaveToggle;
  final VoidCallback? onClose;

  const ExplanationSheet({
    super.key,
    required this.entry,
    this.onSaveToggle,
    this.onClose,
  });

  static void show(BuildContext context, ReadingEntry entry) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ExplanationSheet(
        entry: entry,
        onClose: () => Navigator.pop(context),
      ),
    );
  }

  @override
  State<ExplanationSheet> createState() => _ExplanationSheetState();
}

class _ExplanationSheetState extends State<ExplanationSheet> {
  late bool _isBookmarked;
  final ReadingEntriesService _entriesService = ReadingEntriesService();

  @override
  void initState() {
    super.initState();
    _isBookmarked = widget.entry.isBookmarked;
  }

  void _toggleBookmark() {
    HapticFeedback.lightImpact();
    setState(() {
      _isBookmarked = !_isBookmarked;
      widget.entry.isBookmarked = _isBookmarked;
    });
    widget.onSaveToggle?.call();
    _entriesService.toggleBookmark(widget.entry.id, value: _isBookmarked);

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              _isBookmarked ? Icons.bookmark_added_rounded : Icons.bookmark_remove_rounded,
              color: AppColors.accentGold,
              size: 18,
            ),
            const SizedBox(width: 10),
            Text(
              _isBookmarked ? 'Saved to your Reading Log' : 'Removed from Reading Log',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.primary,
                fontSize: 13,
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xF21E1E22),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.accentGold.withValues(alpha: 0.3)),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _copyToClipboard() {
    HapticFeedback.selectionClick();
    final entry = widget.entry;
    final buffer = StringBuffer();
    buffer.writeln('📖 ${entry.bookTitle} by ${entry.author}');
    if (entry.chapter != null) buffer.writeln('📌 ${entry.chapter}');
    buffer.writeln('\n"${entry.content}"\n');
    if (entry.plainEnglishMeaning != null) {
      buffer.writeln('💡 In Plain English:\n${entry.plainEnglishMeaning}\n');
    }
    buffer.writeln('🧠 Literary Analysis:\n${entry.analysis}');
    buffer.writeln('\n✨ Analyzed with Unstuck AI');

    Clipboard.setData(ClipboardData(text: buffer.toString()));

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.accentGold, size: 18),
            const SizedBox(width: 10),
            Text(
              'Summary & explanation copied to clipboard',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.primary,
                fontSize: 13,
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xF21E1E22),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.accentGold.withValues(alpha: 0.3)),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 900;
    final isModal = widget.onClose != null;
    final entry = widget.entry;

    return Scaffold(
      backgroundColor: isModal ? Colors.transparent : theme.scaffoldBackgroundColor,
      body: Container(
        width: double.infinity,
        height: isModal ? null : double.infinity,
        constraints: isModal
            ? BoxConstraints(
                maxHeight: size.height * 0.90,
                maxWidth: isDesktop ? 720 : double.infinity,
              )
            : null,
        margin: isModal && isDesktop ? const EdgeInsets.all(24) : EdgeInsets.zero,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          borderRadius: isModal
              ? (isDesktop
                  ? AppSpacing.borderRadiusXl
                  : const BorderRadius.vertical(top: Radius.circular(28)))
              : BorderRadius.zero,
          border: isModal
              ? Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5))
              : null,
          boxShadow: isModal
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 36,
                    offset: const Offset(0, -6),
                  )
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag Handle for Modal Sheet
            if (isModal)
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 6),
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                    borderRadius: AppSpacing.borderRadiusFull,
                  ),
                ),
              ),

            // Top Header Bar with Unstuck AI Branding
            Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                isModal ? 6 : MediaQuery.of(context).padding.top + 20,
                24,
                14,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.accentGold.withValues(alpha: 0.25),
                              AppColors.accentGold.withValues(alpha: 0.08),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.accentGold.withValues(alpha: 0.4),
                            width: 1,
                          ),
                        ),
                        child: const Icon(
                          Icons.auto_awesome,
                          color: AppColors.accentGold,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'UNSTUCK AI',
                                style: AppTypography.labelCaps.copyWith(
                                  color: AppColors.accentGold,
                                  letterSpacing: 1.6,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: AppColors.accentGold.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'GEMINI',
                                  style: AppTypography.labelCaps.copyWith(
                                    color: AppColors.accentGold,
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'AI-Decoded Context & Literary Analysis',
                            style: AppTypography.labelSmall.copyWith(
                              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (isModal)
                    IconButton(
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.close_rounded, size: 22),
                      color: colorScheme.onSurfaceVariant,
                      tooltip: 'Close summary',
                    )
                  else
                    const AuthProfileButton(),
                ],
              ),
            ),

            Divider(
              height: 1,
              thickness: 1,
              color: colorScheme.outlineVariant.withValues(alpha: 0.3),
            ),

            // Scrollable Content Body
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  24,
                  20,
                  24,
                  isModal ? 28 : 120,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Book Title & Author Header
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.bookTitle,
                                style: AppTypography.headlineMedium.copyWith(
                                  color: colorScheme.primary,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    'by ${entry.author}',
                                    style: AppTypography.bodySans.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (entry.chapter != null && entry.chapter!.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 3,
                                      height: 3,
                                      decoration: BoxDecoration(
                                        color: colorScheme.onSurfaceVariant,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        entry.chapter!,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.labelSmall.copyWith(
                                          color: AppColors.accentGold,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Bookmark quick action
                        IconButton(
                          onPressed: _toggleBookmark,
                          icon: Icon(
                            _isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                            color: _isBookmarked ? AppColors.accentGold : colorScheme.onSurfaceVariant,
                            size: 24,
                          ),
                          tooltip: _isBookmarked ? 'Bookmarked' : 'Add bookmark',
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Scanned Excerpt Card with Champagne Border & Quotation mark
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: AppSpacing.borderRadiusLg,
                        border: Border(
                          left: const BorderSide(
                            color: AppColors.accentGold,
                            width: 3.5,
                          ),
                          top: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                          right: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                          bottom: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.format_quote_rounded,
                                    size: 16,
                                    color: AppColors.accentGold,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'SCANNED PASSAGE',
                                    style: AppTypography.labelCaps.copyWith(
                                      fontSize: 10,
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                              if (entry.word != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.accentGold.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    entry.word!,
                                    style: AppTypography.labelCaps.copyWith(
                                      fontSize: 10,
                                      color: AppColors.accentGold,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            entry.content,
                            style: AppTypography.excerptItalic.copyWith(
                              fontSize: 17,
                              height: 1.6,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          if (entry.phonetic != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              entry.phonetic!,
                              style: AppTypography.bodySans.copyWith(
                                fontSize: 13,
                                color: colorScheme.onSurfaceVariant,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // AI WRITTEN • IN PLAIN ENGLISH Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.accentGold.withValues(alpha: 0.10),
                            colorScheme.surfaceContainerHigh.withValues(alpha: 0.5),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: AppSpacing.borderRadiusLg,
                        border: Border.all(
                          color: AppColors.accentGold.withValues(alpha: 0.35),
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: AppColors.accentGold,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Icon(
                                  Icons.lightbulb_rounded,
                                  size: 14,
                                  color: Colors.black,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'AI WRITTEN • IN PLAIN ENGLISH',
                                style: AppTypography.labelCaps.copyWith(
                                  color: AppColors.accentGold,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.4,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            entry.plainEnglishMeaning ??
                                'This passage distills a foundational perspective into everyday terms, providing essential clarity without losing rhetorical nuance.',
                            style: AppTypography.bodyAi.copyWith(
                              fontSize: 15.5,
                              color: colorScheme.onSurface,
                              height: 1.65,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // CRITICAL ANALYSIS & LITERARY CONTEXT
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHigh,
                        borderRadius: AppSpacing.borderRadiusLg,
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.psychology_alt_rounded,
                                size: 17,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'CRITICAL ANALYSIS & CONTEXT',
                                style: AppTypography.labelCaps.copyWith(
                                  color: colorScheme.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.4,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            entry.analysis,
                            style: AppTypography.bodySans.copyWith(
                              fontSize: 14.5,
                              color: colorScheme.onSurface.withValues(alpha: 0.95),
                              height: 1.65,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Tags & Topic Pills
                    if (entry.tags.isNotEmpty) ...[
                      Text(
                        'THEMATIC TOPICS',
                        style: AppTypography.labelCaps.copyWith(
                          fontSize: 10,
                          color: colorScheme.onSurfaceVariant,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: entry.tags
                            .map(
                              (tag) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHigh,
                                  borderRadius: AppSpacing.borderRadiusSm,
                                  border: Border.all(
                                    color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '#',
                                      style: TextStyle(
                                        color: AppColors.accentGold,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      tag,
                                      style: AppTypography.labelCaps.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // AI Engine Attribution Footer
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: colorScheme.outlineVariant.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.verified_rounded,
                              size: 14,
                              color: AppColors.accentGold,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Powered by Unstuck Intelligence • Google Gemini',
                              style: AppTypography.labelCaps.copyWith(
                                fontSize: 9.5,
                                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Action Buttons Footer
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _toggleBookmark,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isBookmarked
                                  ? colorScheme.primaryContainer
                                  : colorScheme.surfaceContainerHighest,
                              foregroundColor: _isBookmarked
                                  ? colorScheme.onPrimaryContainer
                                  : colorScheme.onSurface,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: AppSpacing.borderRadiusFull,
                                side: BorderSide(
                                  color: _isBookmarked
                                      ? AppColors.accentGold
                                      : colorScheme.outlineVariant.withValues(alpha: 0.4),
                                ),
                              ),
                              elevation: 0,
                            ),
                            icon: Icon(
                              _isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                              size: 18,
                              color: _isBookmarked ? AppColors.accentGold : colorScheme.onSurface,
                            ),
                            label: Text(
                              _isBookmarked ? 'SAVED TO LOG' : 'SAVE TO LOG',
                              style: AppTypography.labelCaps.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: AppSpacing.borderRadiusFull,
                            border: Border.all(
                              color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                            ),
                          ),
                          child: IconButton(
                            onPressed: _copyToClipboard,
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            color: colorScheme.primary,
                            tooltip: 'Copy explanation',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
