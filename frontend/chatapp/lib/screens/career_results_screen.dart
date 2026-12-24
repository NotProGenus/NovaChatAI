import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:share_plus/share_plus.dart';
import '../models/career_model.dart';
import '../services/career_service.dart';
import '../utils/app_toast.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';
import 'career_jobs_screen.dart';

class CareerResultsScreen extends StatelessWidget {
  final CareerAnalysis analysis;
  final String jobTitle;
  final String location;

  const CareerResultsScreen({
    super.key,
    required this.analysis,
    required this.jobTitle,
    this.location = '',
  });

  String get _jobQuery => analysis.jobSearchQuery.trim().isEmpty
      ? jobTitle
      : analysis.jobSearchQuery.trim();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final r = Responsive.of(context);
    final c = CareerPalette(isDark);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(
          'Your Results',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: r.sp(18)),
        ),
      ),
      body: ListView(
        padding: r.padding(left: 16, top: 8, right: 16, bottom: 32),
        children: [
          _AtsScoreCard(c: c, analysis: analysis),
          SizedBox(height: r.h(12)),
          _SearchJobsBox(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    CareerJobsScreen(query: _jobQuery, location: location),
              ),
            ),
          ),
          SizedBox(height: r.h(12)),
          _ResumeCard(
            c: c,
            resume: analysis.improvedResume,
            jobTitle: jobTitle,
          ),
          SizedBox(height: r.h(12)),
          _InterviewCard(
            c: c,
            initialQuestions: analysis.interviewQuestions,
            jobTitle: jobTitle,
            resume: analysis.improvedResume,
          ),
        ],
      ),
    );
  }
}

class CareerPalette {
  final bool isDark;
  const CareerPalette(this.isDark);

  Color get background =>
      isDark ? AppColors.darkBackground : AppColors.lightBackground;
  Color get card => isDark ? AppColors.darkCard : AppColors.lightSurface;
  Color get border => isDark ? AppColors.darkDivider : const Color(0xFFE3E3E3);
  Color get text => isDark ? AppColors.darkText : AppColors.lightText;
  Color get subText =>
      isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
  Color get iconBg =>
      isDark ? AppColors.suggestionIconBgDark : AppColors.suggestionIconBg;
  Color get fieldFill =>
      isDark ? const Color(0xFF363636) : const Color(0xFFF4F6FA);
}

class _ResultCard extends StatelessWidget {
  final CareerPalette c;
  final IconData icon;
  final String title;
  final Widget child;

  /// Small line under the title, e.g. a count.
  final String? subtitle;

  /// Widgets on the right of the header (buttons, chevron).
  final Widget? trailing;

  /// Makes the header tappable, e.g. to expand or collapse the card.
  final VoidCallback? onHeaderTap;

  /// When false only the header is shown.
  final bool expanded;

  const _ResultCard({
    required this.c,
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.onHeaderTap,
    this.expanded = true,
  });

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    final header = Row(
      children: [
        Container(
          padding: EdgeInsets.all(r.w(6)),
          decoration: BoxDecoration(
            color: c.iconBg,
            borderRadius: BorderRadius.circular(r.r(8)),
          ),
          child: Icon(icon, color: AppColors.primaryBlue, size: r.icon(18)),
        ),
        SizedBox(width: r.w(10)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: c.text,
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: TextStyle(color: c.subText, fontSize: r.sp(11.5)),
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    );

    return Container(
      padding: r.symmetricPadding(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(r.r(16)),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (onHeaderTap != null)
            InkWell(
              onTap: onHeaderTap,
              borderRadius: BorderRadius.circular(r.r(10)),
              child: header,
            )
          else
            header,
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: expanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: r.h(12)),
                      child,
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _AtsScoreCard extends StatelessWidget {
  final CareerPalette c;
  final CareerAnalysis analysis;

  const _AtsScoreCard({required this.c, required this.analysis});

  int get score => analysis.atsScore;

  Color get _scoreColor {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final tips = analysis.tips;

    return _ResultCard(
      c: c,
      icon: Icons.analytics_outlined,
      title: 'ATS Score',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: r.w(80),
                height: r.w(80),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: score / 100,
                      strokeWidth: 7,
                      backgroundColor: c.border,
                      color: _scoreColor,
                    ),
                    Center(
                      child: Text(
                        '$score',
                        style: TextStyle(
                          color: c.text,
                          fontSize: r.sp(24),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: r.w(16)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final tip in tips)
                      Padding(
                        padding: EdgeInsets.only(bottom: r.h(6)),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: r.icon(14),
                              color: AppColors.primaryBlue,
                            ),
                            SizedBox(width: r.w(6)),
                            Expanded(
                              child: Text(
                                tip,
                                style: TextStyle(
                                  color: c.subText,
                                  fontSize: r.sp(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (analysis.atsSummary.isNotEmpty) ...[
            SizedBox(height: r.h(12)),
            Text(
              analysis.atsSummary,
              style: TextStyle(color: c.text, fontSize: r.sp(13), height: 1.35),
            ),
          ],
          if (analysis.missingKeywords.isNotEmpty) ...[
            SizedBox(height: r.h(12)),
            Text(
              'Missing keywords',
              style: TextStyle(
                color: c.text,
                fontSize: r.sp(13),
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: r.h(8)),
            Wrap(
              spacing: r.w(6),
              runSpacing: r.h(6),
              children: [
                for (final keyword in analysis.missingKeywords)
                  Container(
                    padding: r.symmetricPadding(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(r.r(20)),
                    ),
                    child: Text(
                      keyword,
                      style: TextStyle(
                        color: Colors.orange.shade800,
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------- INTERVIEW QUESTIONS ----------------

/// Collapsed until the heading is tapped. Shows questions a page at a time;
/// "New set" replaces them with freshly written ones.
class _InterviewCard extends StatefulWidget {
  final CareerPalette c;
  final List<String> initialQuestions;
  final String jobTitle;
  final String resume;

  const _InterviewCard({
    required this.c,
    required this.initialQuestions,
    required this.jobTitle,
    required this.resume,
  });

  @override
  State<_InterviewCard> createState() => _InterviewCardState();
}

class _InterviewCardState extends State<_InterviewCard> {
  static const _perPage = 5;

  final _careerService = CareerService();

  late final List<String> _questions = List.of(widget.initialQuestions);

  // Every question shown so far, so new batches never repeat one.
  late final List<String> _seen = List.of(widget.initialQuestions);

  bool _expanded = false;
  int _page = 0;
  bool _regenerating = false;

  // Skeleton shown briefly the first time the card is opened.
  bool _revealing = false;
  bool _revealed = false;

  bool get _loading => _regenerating || _revealing;

  CareerPalette get c => widget.c;

  int get _pageCount => max(1, (_questions.length / _perPage).ceil());
  bool get _onLastPage => _page >= _pageCount - 1;
  bool get _busy => _loading;

  Future<List<String>> _generate(int count) {
    return _careerService.moreInterviewQuestions(
      jobTitle: widget.jobTitle,
      resume: widget.resume,
      exclude: _seen,
      count: count,
    );
  }

  Future<void> _toggle() async {
    final firstOpen = !_expanded && !_revealed;
    setState(() {
      _expanded = !_expanded;
      if (firstOpen) {
        _revealed = true;
        _revealing = true;
      }
    });
    if (!firstOpen) return;
    await Future.delayed(const Duration(milliseconds: 900));
    if (mounted) setState(() => _revealing = false);
  }

  void _next() {
    if (_busy || _onLastPage) return;
    setState(() => _page++);
  }

  Future<void> _newSet() async {
    if (_busy) return;

    setState(() {
      _regenerating = true;
      _expanded = true;
    });
    try {
      final fresh = await _generate(10);
      if (!mounted) return;
      if (fresh.isEmpty) return;
      setState(() {
        _questions
          ..clear()
          ..addAll(fresh);
        _seen.addAll(fresh);
        _page = 0;
      });
    } catch (e) {
      if (mounted) {
        AppToast.error(context, e, title: 'Could not get new questions');
      }
    } finally {
      if (mounted) setState(() => _regenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final count = _questions.length;

    return _ResultCard(
      c: c,
      icon: Icons.record_voice_over_outlined,
      title: 'Interview Questions',
      subtitle: _expanded
          ? '$count questions · page ${_page + 1} of $_pageCount'
          : '$count questions · tap to view',
      expanded: _expanded,
      onHeaderTap: _toggle,
      trailing: AnimatedRotation(
        turns: _expanded ? 0.5 : 0,
        duration: const Duration(milliseconds: 250),
        child: Icon(
          Icons.expand_more_rounded,
          color: c.subText,
          size: r.icon(26),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.05, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: KeyedSubtree(
              key: ValueKey(
                _loading ? 'loading' : 'page-$_page-$count',
              ),
              child: _loading ? _buildPlaceholder(r) : _buildPage(r),
            ),
          ),
          SizedBox(height: r.h(4)),
          _buildFooter(r),
        ],
      ),
    );
  }

  Widget _buildPage(Responsive r) {
    if (_questions.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(bottom: r.h(10)),
        child: Text(
          'No questions yet. Tap "New set" to create some.',
          style: TextStyle(color: c.subText, fontSize: r.sp(13)),
        ),
      );
    }

    final start = _page * _perPage;
    final end = min(start + _perPage, _questions.length);

    return Column(
      children: [
        for (var i = start; i < end; i++)
          Padding(
            padding: EdgeInsets.only(bottom: r.h(10)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: r.w(30),
                  child: Text(
                    'Q${i + 1}',
                    style: TextStyle(
                      color: AppColors.primaryBlue,
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(width: r.w(6)),
                Expanded(
                  child: Text(
                    _questions[i],
                    style: TextStyle(
                      color: c.text,
                      fontSize: r.sp(13),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildPlaceholder(Responsive r) {
    Widget bar({required double height, double? width, double right = 0}) {
      return Container(
        height: height,
        width: width ?? double.infinity,
        margin: EdgeInsets.only(right: right),
        decoration: BoxDecoration(
          color: c.fieldFill,
          borderRadius: BorderRadius.circular(r.r(6)),
        ),
      );
    }

    return _Shimmer(
      isDark: c.isDark,
      child: Column(
        children: [
          for (var i = 0; i < _perPage; i++)
            Padding(
              padding: EdgeInsets.only(bottom: r.h(14)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(height: r.h(14), width: r.w(26)),
                  SizedBox(width: r.w(10)),
                  Expanded(
                    child: Column(
                      children: [
                        bar(height: r.h(12)),
                        SizedBox(height: r.h(7)),
                        bar(height: r.h(12), right: r.w(i.isEven ? 70 : 40)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFooter(Responsive r) {
    return Row(
      children: [
        TextButton.icon(
          onPressed: _busy ? null : _newSet,
          icon: Icon(Icons.autorenew_rounded, size: r.icon(18)),
          label: const Text('New set'),
        ),
        const Spacer(),
        IconButton(
          tooltip: 'Previous',
          onPressed: _page == 0 || _busy ? null : () => setState(() => _page--),
          icon: Icon(Icons.chevron_left_rounded, size: r.icon(24)),
        ),
        IconButton(
          tooltip: 'Next',
          onPressed: _onLastPage || _busy ? null : _next,
          icon: Icon(Icons.chevron_right_rounded, size: r.icon(24)),
        ),
      ],
    );
  }
}

/// Sweeps a soft highlight across [child] to show content is loading.
class _Shimmer extends StatefulWidget {
  final Widget child;
  final bool isDark;

  const _Shimmer({required this.child, required this.isDark});

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.isDark
        ? const Color(0xFF363636)
        : const Color(0xFFE9ECF2);
    final highlight = widget.isDark
        ? const Color(0xFF4A4A4A)
        : const Color(0xFFF8F9FC);

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value * 2 - 0.5;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [base, highlight, base],
            stops: [
              (t - 0.3).clamp(0.0, 1.0),
              t.clamp(0.0, 1.0),
              (t + 0.3).clamp(0.0, 1.0),
            ],
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

enum _ExportFormat {
  pdf('pdf', 'PDF', 'Best for applying to jobs', Icons.picture_as_pdf_rounded),
  docx(
    'docx',
    'Word (.docx)',
    'Edit it further in Word or Google Docs',
    Icons.article_outlined,
  ),
  md(
    'md',
    'Markdown (.md)',
    'Plain text with simple formatting',
    Icons.code_rounded,
  );

  final String ext;
  final String label;
  final String subtitle;
  final IconData icon;

  const _ExportFormat(this.ext, this.label, this.subtitle, this.icon);

  String get mimeType => switch (this) {
    pdf => 'application/pdf',
    docx =>
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    md => 'text/markdown',
  };
}

class _ResumeCard extends StatefulWidget {
  final CareerPalette c;
  final String resume;
  final String jobTitle;

  const _ResumeCard({
    required this.c,
    required this.resume,
    required this.jobTitle,
  });

  @override
  State<_ResumeCard> createState() => _ResumeCardState();
}

class _ResumeCardState extends State<_ResumeCard> {
  final _careerService = CareerService();
  _ExportFormat? _busy;

  CareerPalette get c => widget.c;
  String get resume => widget.resume;

  String get _baseName {
    final slug = widget.jobTitle
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return 'resume_${slug.isEmpty ? 'improved' : slug}';
  }

  void _view(BuildContext context) {
    final r = Responsive.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.r(20))),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        builder: (context, scrollController) => ListView(
          controller: scrollController,
          padding: r.padding(left: 20, top: 12, right: 20, bottom: 32),
          children: [
            Center(
              child: Container(
                width: r.w(40),
                height: 4,
                margin: EdgeInsets.only(bottom: r.h(16)),
                decoration: BoxDecoration(
                  color: c.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            MarkdownBody(
              data: resume,
              selectable: true,
              styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context))
                  .copyWith(
                    p: TextStyle(color: c.text, fontSize: r.sp(13.5)),
                    listBullet: TextStyle(color: c.text, fontSize: r.sp(13.5)),
                    h1: TextStyle(
                      color: c.text,
                      fontSize: r.sp(22),
                      fontWeight: FontWeight.w700,
                    ),
                    h2: TextStyle(
                      color: AppColors.primaryBlue,
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Future<Uint8List> _bytesFor(_ExportFormat format) async {
    if (format == _ExportFormat.md) {
      return Uint8List.fromList(utf8.encode(resume));
    }
    return _careerService.exportResume(
      markdown: resume,
      format: format.ext,
      title: 'Resume - ${widget.jobTitle}',
    );
  }

  // Share sheet: "Save to Drive", Gmail, WhatsApp and so on. Google Drive
  // often refuses new files from the "Save to" screen, but accepts them here.
  Future<void> _share(_ExportFormat format) async {
    if (_busy != null) return;
    setState(() => _busy = format);

    final fileName = '$_baseName.${format.ext}';

    try {
      final bytes = await _bytesFor(format);
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: format.mimeType)],
          fileNameOverrides: [fileName],
          subject: 'Resume - ${widget.jobTitle}',
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      AppToast.error(context, e, title: 'Could not share the resume');
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: resume));
    if (!mounted) return;
    AppToast.show(
      context,
      'Paste it anywhere you like.',
      type: ToastType.success,
      title: 'Resume copied',
    );
  }

  void _showExportOptions() {
    final r = Responsive.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.r(20))),
      ),
      builder: (sheetContext) {
        Widget option({
          required IconData icon,
          required String title,
          required String subtitle,
          required VoidCallback onTap,
        }) {
          return ListTile(
            leading: Container(
              padding: EdgeInsets.all(r.w(8)),
              decoration: BoxDecoration(
                color: c.iconBg,
                borderRadius: BorderRadius.circular(r.r(10)),
              ),
              child: Icon(icon, color: AppColors.primaryBlue, size: r.icon(20)),
            ),
            title: Text(
              title,
              style: TextStyle(
                color: c.text,
                fontSize: r.sp(14.5),
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              subtitle,
              style: TextStyle(color: c.subText, fontSize: r.sp(12)),
            ),
            onTap: () {
              Navigator.pop(sheetContext);
              onTap();
            },
          );
        }

        return SafeArea(
          child: Padding(
            padding: r.padding(top: 12, bottom: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: r.padding(left: 20, bottom: 8),
                  child: Text(
                    'Export resume',
                    style: TextStyle(
                      color: c.text,
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                for (final format in _ExportFormat.values)
                  option(
                    icon: format.icon,
                    title: format.label,
                    subtitle: format.subtitle,
                    onTap: () => _share(format),
                  ),
                option(
                  icon: Icons.copy_rounded,
                  title: 'Copy text',
                  subtitle: 'Paste it into any resume builder',
                  onTap: _copy,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(r.r(10)),
    );
    final disabled = resume.isEmpty || _busy != null;
    final spinner = SizedBox(
      width: 16,
      height: 16,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: _busy == _ExportFormat.pdf
            ? Colors.white
            : AppColors.primaryBlue,
      ),
    );

    return _ResultCard(
      c: c,
      icon: Icons.description_outlined,
      title: 'Improved Resume',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'A version of your resume rewritten for your target job.',
            style: TextStyle(color: c.subText, fontSize: r.sp(13)),
          ),
          SizedBox(height: r.h(12)),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: resume.isEmpty ? null : () => _view(context),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('View'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(color: AppColors.primaryBlue),
                    shape: shape,
                  ),
                ),
              ),
              SizedBox(width: r.w(10)),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: disabled ? null : () => _share(_ExportFormat.pdf),
                  icon: _busy == _ExportFormat.pdf
                      ? spinner
                      : const Icon(Icons.picture_as_pdf_rounded, size: 18),
                  label: const Text('Download'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: shape,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: r.h(8)),
          TextButton.icon(
            onPressed: disabled ? null : _showExportOptions,
            icon: _busy != null && _busy != _ExportFormat.pdf
                ? spinner
                : const Icon(Icons.ios_share_rounded, size: 18),
            label: const Text('Export as Word, Markdown or text'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryBlue,
              shape: shape,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchJobsBox extends StatelessWidget {
  final VoidCallback onTap;

  const _SearchJobsBox({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final radius = BorderRadius.circular(r.r(16));
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryBlue, AppColors.gradientPurple],
        ),
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.gradientPurple.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: r.symmetricPadding(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                Icon(
                  Icons.travel_explore_rounded,
                  color: Colors.white,
                  size: r.icon(26),
                ),
                SizedBox(width: r.w(14)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Search jobs for this resume',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: r.sp(15),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: r.h(2)),
                      Text(
                        'LinkedIn · Naukri · Indeed',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: r.sp(12),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: r.icon(20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
