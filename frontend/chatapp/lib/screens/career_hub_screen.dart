import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';
import 'career_results_screen.dart';

class CareerHubScreen extends StatelessWidget {
  const CareerHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final r = Responsive.of(context);
    final c = CareerPalette(isDark);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(
          'Career Hub',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: r.sp(18)),
        ),
      ),
      body: ListView(
        padding: r.padding(left: 16, top: 8, right: 16, bottom: 32),
        children: [
          const _HeroHeader(),
          SizedBox(height: r.h(16)),

          Container(
            padding: r.padding(left: 16, top: 18, right: 16, bottom: 18),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(r.r(20)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FieldLabel(text: 'Resume', c: c),
                SizedBox(height: r.h(8)),
                _UploadBox(c: c),
                SizedBox(height: r.h(18)),
                _FieldLabel(text: 'Aspiring or current job title', c: c),
                SizedBox(height: r.h(8)),
                _InputField(
                  c: c,
                  hint: 'e.g. Flutter Developer',
                  icon: Icons.work_outline_rounded,
                ),
                SizedBox(height: r.h(18)),
                _FieldLabel(text: 'Preferred location', c: c),
                SizedBox(height: r.h(8)),
                _InputField(
                  c: c,
                  hint: 'e.g. Bengaluru',
                  icon: Icons.location_on_outlined,
                ),
                SizedBox(height: r.h(22)),
                const _AnalyzeButton(),
              ],
            ),
          ),

          SizedBox(height: r.h(24)),
          Text(
            "What you'll get",
            style: TextStyle(
              color: c.text,
              fontSize: r.sp(16),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: r.h(12)),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _FeatureTile(
                    c: c,
                    icon: Icons.analytics_outlined,
                    color: Colors.orange,
                    title: 'ATS Score',
                    subtitle: 'See how recruiters\' systems rate you',
                  ),
                ),
                SizedBox(width: r.w(12)),
                Expanded(
                  child: _FeatureTile(
                    c: c,
                    icon: Icons.description_outlined,
                    color: AppColors.primaryBlue,
                    title: 'Better Resume',
                    subtitle: 'Rewritten for your target role',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: r.h(12)),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _FeatureTile(
                    c: c,
                    icon: Icons.record_voice_over_outlined,
                    color: Colors.teal,
                    title: 'Interview Prep',
                    subtitle: 'Questions you are likely to face',
                  ),
                ),
                SizedBox(width: r.w(12)),
                Expanded(
                  child: _FeatureTile(
                    c: c,
                    icon: Icons.travel_explore_rounded,
                    color: AppColors.gradientPurple,
                    title: 'Job Matches',
                    subtitle: 'Openings on LinkedIn, Naukri & more',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: r.h(20)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: r.icon(14),
                color: c.subText,
              ),
              SizedBox(width: r.w(6)),
              Text(
                'Your resume stays private to you',
                style: TextStyle(color: c.subText, fontSize: r.sp(12)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final CareerPalette c;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _FeatureTile({
    required this.c,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    return Container(
      padding: r.symmetricPadding(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(r.r(16)),
        border: Border.all(color: c.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(r.w(7)),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(r.r(10)),
            ),
            child: Icon(icon, color: color, size: r.icon(20)),
          ),
          SizedBox(height: r.h(10)),
          Text(
            title,
            style: TextStyle(
              color: c.text,
              fontSize: r.sp(14),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: r.h(2)),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: c.subText, fontSize: r.sp(11.5)),
          ),
        ],
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader();

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    return Container(
      padding: r.padding(left: 18, top: 18, right: 18, bottom: 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryBlue, AppColors.gradientPurple],
        ),
        borderRadius: BorderRadius.circular(r.r(20)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Land your next role',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: r.sp(19),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: r.h(6)),
                Text(
                  'Upload your resume and tell us what you are aiming for.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: r.sp(13),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: r.w(12)),
          Container(
            padding: EdgeInsets.all(r.w(12)),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.rocket_launch_rounded,
              color: Colors.white,
              size: r.icon(28),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  final CareerPalette c;

  const _FieldLabel({required this.text, required this.c});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    return Text(
      text,
      style: TextStyle(
        color: c.text,
        fontSize: r.sp(13.5),
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _UploadBox extends StatelessWidget {
  final CareerPalette c;

  const _UploadBox({required this.c});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final radius = r.r(14);
    return CustomPaint(
      painter: _DashedBorderPainter(
        color: AppColors.primaryBlue.withValues(alpha: 0.55),
        radius: radius,
      ),
      child: Material(
        color: AppColors.primaryBlue.withValues(alpha: c.isDark ? 0.08 : 0.04),
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: () {},
          child: Padding(
            padding: r.symmetricPadding(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(r.w(10)),
                  decoration: BoxDecoration(
                    color: c.iconBg,
                    borderRadius: BorderRadius.circular(r.r(12)),
                  ),
                  child: Icon(
                    Icons.cloud_upload_outlined,
                    color: AppColors.primaryBlue,
                    size: r.icon(24),
                  ),
                ),
                SizedBox(width: r.w(14)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Upload your resume',
                        style: TextStyle(
                          color: c.text,
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: r.h(2)),
                      Text(
                        'PDF only',
                        style: TextStyle(color: c.subText, fontSize: r.sp(12)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: r.symmetricPadding(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue,
                    borderRadius: BorderRadius.circular(r.r(20)),
                  ),
                  child: Text(
                    'Browse',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: r.sp(12),
                      fontWeight: FontWeight.w600,
                    ),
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

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 6.0;
    const gap = 4.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}

class _InputField extends StatelessWidget {
  final CareerPalette c;
  final String hint;
  final IconData icon;

  const _InputField({required this.c, required this.hint, required this.icon});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final radius = BorderRadius.circular(r.r(14));
    return TextField(
      textInputAction: TextInputAction.next,
      textCapitalization: TextCapitalization.words,
      style: TextStyle(color: c.text, fontSize: r.sp(14)),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: c.subText.withValues(alpha: 0.8),
          fontSize: r.sp(14),
        ),
        prefixIcon: Icon(icon, color: c.subText, size: r.icon(20)),
        filled: true,
        fillColor: c.fieldFill,
        contentPadding: r.symmetricPadding(horizontal: 14, vertical: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(
            color: AppColors.primaryBlue,
            width: 1.4,
          ),
        ),
      ),
    );
  }
}

class _AnalyzeButton extends StatelessWidget {
  const _AnalyzeButton();

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final radius = BorderRadius.circular(r.r(14));
    return Container(
      height: r.h(50),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryBlue, AppColors.gradientPurple],
        ),
        borderRadius: radius,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CareerResultsScreen()),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: r.icon(20),
              ),
              SizedBox(width: r.w(8)),
              Text(
                'Analyze',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
