import 'dart:math' as math;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../services/career_service.dart';
import '../utils/app_toast.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';
import 'career_results_screen.dart';

class CareerHubScreen extends StatefulWidget {
  const CareerHubScreen({super.key});

  @override
  State<CareerHubScreen> createState() => _CareerHubScreenState();
}

class _CareerHubScreenState extends State<CareerHubScreen> {
  final _careerService = CareerService();
  final _jobTitleController = TextEditingController();
  final _locationController = TextEditingController();

  String? _fileName;
  Uint8List? _fileBytes;
  bool _isAnalyzing = false;

  @override
  void dispose() {
    _jobTitleController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _pickResume() async {
    if (_isAnalyzing) return;
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result.isEmpty) return;

      final file = result.first;
      final bytes = await file.readAsBytes();
      if (!mounted) return;

      if (bytes.length > 10 * 1024 * 1024) {
        AppToast.show(
          context,
          'Pick a PDF of at most 10 MB.',
          type: ToastType.error,
          title: 'File too large',
        );
        return;
      }

      setState(() {
        _fileName = file.name;
        _fileBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      AppToast.error(context, e, title: 'Could not open the file');
    }
  }

  Future<void> _analyze() async {
    if (_isAnalyzing) return;
    FocusScope.of(context).unfocus();

    final jobTitle = _jobTitleController.text.trim();
    final location = _locationController.text.trim();

    if (_fileBytes == null || _fileName == null) {
      AppToast.show(
        context,
        'Upload your resume as a PDF first.',
        type: ToastType.info,
        title: 'Resume needed',
      );
      return;
    }
    if (jobTitle.length < 2) {
      AppToast.show(
        context,
        'Tell us the job title you are aiming for.',
        type: ToastType.info,
        title: 'Job title needed',
      );
      return;
    }

    setState(() => _isAnalyzing = true);

    try {
      final analysis = await _careerService.analyzeResume(
        filename: _fileName!,
        bytes: _fileBytes!,
        jobTitle: jobTitle,
        location: location,
      );
      if (!mounted) return;

      setState(() => _isAnalyzing = false);
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CareerResultsScreen(
            analysis: analysis,
            jobTitle: jobTitle,
            location: location,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      AppToast.error(context, e, title: 'Analysis failed');
    }
  }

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
                _UploadBox(c: c, fileName: _fileName, onTap: _pickResume),
                SizedBox(height: r.h(18)),
                _FieldLabel(text: 'Aspiring or current job title', c: c),
                SizedBox(height: r.h(8)),
                _InputField(
                  c: c,
                  controller: _jobTitleController,
                  enabled: !_isAnalyzing,
                  hint: 'e.g. Flutter Developer',
                  icon: Icons.work_outline_rounded,
                ),
                SizedBox(height: r.h(18)),
                _FieldLabel(text: 'Preferred location', c: c),
                SizedBox(height: r.h(8)),
                _InputField(
                  c: c,
                  controller: _locationController,
                  enabled: !_isAnalyzing,
                  hint: 'e.g. Bengaluru',
                  icon: Icons.location_on_outlined,
                  action: TextInputAction.done,
                  onSubmitted: (_) => _analyze(),
                ),
                SizedBox(height: r.h(22)),
                _AnalyzeButton(loading: _isAnalyzing, onTap: _analyze),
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
  final String? fileName;
  final VoidCallback onTap;

  const _UploadBox({
    required this.c,
    required this.fileName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final hasFile = fileName != null;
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
          onTap: onTap,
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
                    hasFile
                        ? Icons.picture_as_pdf_rounded
                        : Icons.cloud_upload_outlined,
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
                        fileName ?? 'Upload your resume',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.text,
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: r.h(2)),
                      Text(
                        hasFile ? 'Tap to choose another' : 'PDF only',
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
                    hasFile ? 'Change' : 'Browse',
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
  final TextEditingController controller;
  final bool enabled;
  final String hint;
  final IconData icon;
  final TextInputAction action;
  final ValueChanged<String>? onSubmitted;

  const _InputField({
    required this.c,
    required this.controller,
    required this.hint,
    required this.icon,
    this.enabled = true,
    this.action = TextInputAction.next,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final radius = BorderRadius.circular(r.r(14));
    return TextField(
      controller: controller,
      enabled: enabled,
      onSubmitted: onSubmitted,
      textInputAction: action,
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
        disabledBorder: OutlineInputBorder(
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

class _AnalyzeButton extends StatefulWidget {
  final bool loading;
  final VoidCallback onTap;

  const _AnalyzeButton({required this.loading, required this.onTap});

  @override
  State<_AnalyzeButton> createState() => _AnalyzeButtonState();
}

class _AnalyzeButtonState extends State<_AnalyzeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    if (widget.loading) _controller.repeat();
  }

  @override
  void didUpdateWidget(_AnalyzeButton old) {
    super.didUpdateWidget(old);
    if (widget.loading == old.loading) return;
    if (widget.loading) {
      _controller.repeat();
    } else {
      _controller
        ..stop()
        ..reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final radius = BorderRadius.circular(r.r(14));
    final loading = widget.loading;

    return AnimatedScale(
      scale: _pressed ? 0.97 : 1,
      duration: const Duration(milliseconds: 120),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final pulse = math.sin(t * math.pi * 4);

          return Container(
            height: r.h(50),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: const [
                  AppColors.primaryBlue,
                  AppColors.gradientPurple,
                  AppColors.primaryBlue,
                ],
                transform: GradientRotation(loading ? t * 2 * math.pi : 0),
              ),
              borderRadius: radius,
              boxShadow: [
                if (loading)
                  BoxShadow(
                    color: AppColors.gradientPurple.withValues(
                      alpha: 0.35 + 0.15 * pulse,
                    ),
                    blurRadius: 18,
                    offset: const Offset(0, 4),
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                children: [
                  if (loading)
                    Positioned.fill(
                      child: CustomPaint(painter: _SparklePainter(t)),
                    ),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: radius,
                      onTap: loading ? null : widget.onTap,
                      onTapDown: loading ? null : (_) => _setPressed(true),
                      onTapUp: (_) => _setPressed(false),
                      onTapCancel: () => _setPressed(false),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Transform.rotate(
                              angle: loading ? t * 2 * math.pi : 0,
                              child: Transform.scale(
                                scale: loading ? 1 + 0.18 * pulse : 1,
                                child: Icon(
                                  Icons.auto_awesome_rounded,
                                  color: Colors.white,
                                  size: r.icon(20),
                                ),
                              ),
                            ),
                            SizedBox(width: r.w(8)),
                            Text(
                              loading ? 'Analyzing your resume' : 'Analyze',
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
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Small four-point stars that float up through the button and twinkle.
class _SparklePainter extends CustomPainter {
  final double t;

  _SparklePainter(this.t);

  static final List<_Sparkle> _sparkles = () {
    final random = math.Random(7);
    return List.generate(14, (_) {
      return _Sparkle(
        x: random.nextDouble(),
        phase: random.nextDouble(),
        // Whole numbers so the loop has no visible jump when it restarts.
        speed: 1 + random.nextInt(2),
        size: 2.5 + random.nextDouble() * 3.5,
      );
    });
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    final glow = Paint()
      ..color = Colors.white
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    for (final s in _sparkles) {
      final progress = (t * s.speed + s.phase) % 1.0;
      final wave = math.sin(2 * math.pi * (t * s.speed + s.phase));
      final dx = (s.x + 0.03 * wave) * size.width;
      final dy = size.height * (1.1 - 1.2 * progress);

      // Fade in at the bottom, out at the top, and twinkle on the way.
      final twinkle = 0.6 + 0.4 * math.sin(2 * math.pi * (t * 3 + s.phase));
      final opacity = (math.sin(math.pi * progress) * twinkle).clamp(0.0, 1.0);
      final radius = s.size * (0.7 + 0.3 * twinkle);

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(2 * math.pi * t * s.speed);

      glow.color = Colors.white.withValues(alpha: opacity * 0.45);
      canvas.drawCircle(Offset.zero, radius * 0.9, glow);

      paint.color = Colors.white.withValues(alpha: opacity);
      canvas.drawPath(_star(radius), paint);
      canvas.restore();
    }
  }

  Path _star(double r) {
    final inner = r * 0.28;
    return Path()
      ..moveTo(0, -r)
      ..lineTo(inner, -inner)
      ..lineTo(r, 0)
      ..lineTo(inner, inner)
      ..lineTo(0, r)
      ..lineTo(-inner, inner)
      ..lineTo(-r, 0)
      ..lineTo(-inner, -inner)
      ..close();
  }

  @override
  bool shouldRepaint(_SparklePainter old) => old.t != t;
}

class _Sparkle {
  final double x;
  final double phase;
  final int speed;
  final double size;

  const _Sparkle({
    required this.x,
    required this.phase,
    required this.speed,
    required this.size,
  });
}
