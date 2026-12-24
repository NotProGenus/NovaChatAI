import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';

class SuggestionCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool isLoading;
  final bool isDisabled;

  const SuggestionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isLoading = false,
    this.isDisabled = false,
  });

  @override
  State<SuggestionCard> createState() => _SuggestionCardState();
}

class _SuggestionCardState extends State<SuggestionCard> {
  bool _pressed = false;

  bool get _interactive => !widget.isDisabled && !widget.isLoading;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final r = Responsive.of(context);
    final icon = widget.icon;
    final title = widget.title;
    final subtitle = widget.subtitle;

    return GestureDetector(
      onTapDown: _interactive ? (_) => _setPressed(true) : null,
      onTapUp: _interactive ? (_) => _setPressed(false) : null,
      onTapCancel: () => _setPressed(false),
      onTap: _interactive ? widget.onTap : null,
      child: AnimatedScale(
        scale: _pressed || widget.isLoading ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: widget.isDisabled && !widget.isLoading ? 0.5 : 1.0,
          duration: const Duration(milliseconds: 200),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: EdgeInsets.all(r.w(14)),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.suggestionCardDark
                  : AppColors.suggestionCardLight,
              borderRadius: BorderRadius.circular(r.r(16)),
              border: Border.all(
                color: widget.isLoading
                    ? AppColors.primaryBlue
                    : (isDark ? AppColors.darkDivider : Colors.grey[200]!),
                width: widget.isLoading ? 1.5 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.all(r.w(8)),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.suggestionIconBgDark
                        : AppColors.suggestionIconBg,
                    borderRadius: BorderRadius.circular(r.r(10)),
                  ),
                  child: SizedBox(
                    width: r.icon(22),
                    height: r.icon(22),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: widget.isLoading
                          ? const Padding(
                              key: ValueKey('loading'),
                              padding: EdgeInsets.all(2),
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                              ),
                            )
                          : Icon(
                              icon,
                              key: const ValueKey('icon'),
                              color: AppColors.primaryBlue,
                              size: r.icon(22),
                            ),
                    ),
                  ),
                ),
                SizedBox(height: r.h(10)),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.darkText : AppColors.lightText,
                  ),
                ),
                SizedBox(height: r.h(3)),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: r.sp(11),
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SuggestionGrid extends StatelessWidget {
  final void Function(int index, String message) onSuggestionTap;

  /// Index of the card whose request is in flight, if any.
  final int? loadingIndex;

  /// Locks all cards (e.g. while another request is running).
  final bool disabled;

  const SuggestionGrid({
    super.key,
    required this.onSuggestionTap,
    this.loadingIndex,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    final suggestions = [
      {
        'icon': Icons.school_outlined,
        'title': 'Ask about\ncampus info',
        'subtitle': 'Timings, facilities, etc.',
        'message':
            'Tell me about campus information like timings and facilities',
      },
      {
        'icon': Icons.auto_stories_outlined,
        'title': 'Help with\nstudies',
        'subtitle': 'Explanations, doubts',
        'message': 'I need help with my studies',
      },
      {
        'icon': Icons.description_outlined,
        'title': 'Summarize\ndocuments',
        'subtitle': 'Notes, PDFs, etc.',
        'message': 'I want to summarize a document',
      },
      {
        'icon': Icons.lightbulb_outline,
        'title': 'Get ideas',
        'subtitle': 'Projects, career, more',
        'message': 'Give me some project ideas',
      },
    ];

    final aspectRatio = r.isSmallPhone ? 1.0 : (r.isLargePhone ? 1.25 : 1.15);

    return Padding(
      padding: r.symmetricPadding(horizontal: 20),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: r.w(12),
          mainAxisSpacing: r.h(12),
          childAspectRatio: aspectRatio,
        ),
        itemCount: suggestions.length,
        itemBuilder: (context, index) {
          final item = suggestions[index];
          return SuggestionCard(
            icon: item['icon'] as IconData,
            title: item['title'] as String,
            subtitle: item['subtitle'] as String,
            isLoading: loadingIndex == index,
            isDisabled:
                disabled || (loadingIndex != null && loadingIndex != index),
            onTap: () => onSuggestionTap(index, item['message'] as String),
          );
        },
      ),
    );
  }
}
