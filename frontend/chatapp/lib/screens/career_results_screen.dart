import 'dart:convert';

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
          _InterviewCard(c: c, questions: analysis.interviewQuestions),
          SizedBox(height: r.h(12)),
          _ResumeCard(
            c: c,
            resume: analysis.improvedResume,
            jobTitle: jobTitle,
          ),
          SizedBox(height: r.h(12)),
          _SearchJobsBox(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CareerJobsScreen(
                  query: analysis.jobSearchQuery.trim().isEmpty
                      ? jobTitle
                      : analysis.jobSearchQuery.trim(),
                  location: location,
                ),
              ),
            ),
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

  const _ResultCard({
    required this.c,
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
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
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(r.w(6)),
                decoration: BoxDecoration(
                  color: c.iconBg,
                  borderRadius: BorderRadius.circular(r.r(8)),
                ),
                child: Icon(
                  icon,
                  color: AppColors.primaryBlue,
                  size: r.icon(18),
                ),
              ),
              SizedBox(width: r.w(10)),
              Text(
                title,
                style: TextStyle(
                  color: c.text,
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: r.h(12)),
          child,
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

class _InterviewCard extends StatelessWidget {
  final CareerPalette c;
  final List<String> questions;

  const _InterviewCard({required this.c, required this.questions});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return _ResultCard(
      c: c,
      icon: Icons.record_voice_over_outlined,
      title: 'Interview Questions',
      child: Column(
        children: [
          for (var i = 0; i < questions.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: r.h(10)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Q${i + 1}',
                    style: TextStyle(
                      color: AppColors.primaryBlue,
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: r.w(10)),
                  Expanded(
                    child: Text(
                      questions[i],
                      style: TextStyle(color: c.text, fontSize: r.sp(13)),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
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
                  label: const Text('Download PDF'),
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
