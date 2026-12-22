import 'package:chatapp/screens/login_screen.dart';
import 'package:chatapp/screens/signup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/responsive.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/gradient_button.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Scaffold(
      backgroundColor: Colors.grey[200],
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final titleSize = r.sp(42);
                final subtitleSize = r.sp(15);
                final buttonWidth = r.w(260);
                final buttonHeight = r.h(52);
                final buttonTextSize = r.sp(17);

                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                      minWidth: constraints.maxWidth,
                    ),
                    child: Padding(
                      padding: r.symmetricPadding(horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Column(
                            children: [
                              SizedBox(height: r.h(30)),
                              BotLogo(size: r.w(170)),
                              SizedBox(height: r.h(28)),

                              // Title
                              ShaderMask(
                                shaderCallback: (bounds) {
                                  return const LinearGradient(
                                    colors: [
                                      Colors.cyan,
                                      Colors.deepPurple,
                                      Colors.pinkAccent,
                                    ],
                                  ).createShader(bounds);
                                },
                                child: Text(
                                  "NovaChat",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: titleSize,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              SizedBox(height: r.h(12)),
                              Text(
                                "Ask anything. Understand everything.",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: r.sp(18),
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              SizedBox(height: r.h(8)),
                              Text(
                                "Drop in your notes or PDFs and get clear,\n"
                                "instant answers powered by AI.",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: subtitleSize,
                                  height: 1.45,
                                  color: Colors.black54,
                                ),
                              ),
                              SizedBox(height: r.h(22)),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: r.w(8),
                                runSpacing: r.h(8),
                                children: const [
                                  _FeatureChip(
                                    icon: Icons.picture_as_pdf_rounded,
                                    label: "Chat with PDFs",
                                  ),
                                  _FeatureChip(
                                    icon: Icons.bolt_rounded,
                                    label: "Instant answers",
                                  ),
                                  _FeatureChip(
                                    icon: Icons.work_outline_rounded,
                                    label: "Career help",
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Column(
                            children: [
                              SizedBox(height: r.h(36)),
                              GradientButton(
                                width: buttonWidth,
                                height: buttonHeight,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      "Get Started",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: buttonTextSize,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(Icons.arrow_forward_rounded),
                                  ],
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const GetstartedScreen(),
                                    ),
                                  );
                                },
                              ),
                              SizedBox(height: r.h(14)),
                              SizedBox(
                                width: buttonWidth,
                                height: buttonHeight,
                                child: OutlinedButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const SignupScreen(),
                                      ),
                                    );
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.blue,
                                    backgroundColor: Colors.white,
                                    side: BorderSide(color: Colors.grey[300]!),
                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(r.r(30)),
                                    ),
                                  ),
                                  child: Text(
                                    "Create an account",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: buttonTextSize,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(height: r.h(30)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Container(
      padding: r.symmetricPadding(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(r.r(20)),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: r.icon(15), color: Colors.deepPurple),
          SizedBox(width: r.w(6)),
          Text(
            label,
            style: TextStyle(
              fontSize: r.sp(12.5),
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
