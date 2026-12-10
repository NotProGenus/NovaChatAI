import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';

class CareerResultsScreen extends StatelessWidget {
  const CareerResultsScreen({super.key});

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
          _AtsScoreCard(c: c, score: 72),
          SizedBox(height: r.h(12)),
          _InterviewCard(c: c),
          SizedBox(height: r.h(12)),
          _ResumeCard(c: c),
          SizedBox(height: r.h(12)),
          const _SearchJobsBox(),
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
  final int score;

  const _AtsScoreCard({required this.c, required this.score});

  Color get _scoreColor {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    const tips = [
      'Add more keywords from the job description',
      'Quantify results in your experience section',
      'Keep formatting simple: no tables or images',
    ];

    return _ResultCard(
      c: c,
      icon: Icons.analytics_outlined,
      title: 'ATS Score',
      child: Row(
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
    );
  }
}

class _InterviewCard extends StatelessWidget {
  final CareerPalette c;

  const _InterviewCard({required this.c});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final questions = [
      'Tell me about yourself and why you chose this field.',
      'Walk me through a project on your resume you are most proud of.',
      'What is a difficult problem you solved recently, and how?',
      'Where do you see yourself in three years?',
      'Why should we hire you for this role?',
    ];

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

class _ResumeCard extends StatelessWidget {
  final CareerPalette c;

  const _ResumeCard({required this.c});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(r.r(10)),
    );
    return _ResultCard(
      c: c,
      icon: Icons.description_outlined,
      title: 'Improved Resume',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                  onPressed: () {},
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
                  onPressed: () {},
                  icon: const Icon(Icons.download_rounded, size: 18),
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
        ],
      ),
    );
  }
}

class _SearchJobsBox extends StatelessWidget {
  const _SearchJobsBox();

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
          onTap: () {},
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
