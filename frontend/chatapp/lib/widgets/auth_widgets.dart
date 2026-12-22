import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const List<Color> novaGradientColors = [
  Colors.cyan,
  Colors.deepPurple,
  Colors.pinkAccent,
];

const Color authAccent = Colors.deepPurple;

class BotLogo extends StatelessWidget {
  final double size;

  const BotLogo({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.25,
      height: size * 1.25,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * 1.25,
            height: size * 1.25,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFFB388FF).withValues(alpha: 0.45),
                  Colors.pinkAccent.withValues(alpha: 0.12),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
          ),
          Container(
            width: size * 1.05,
            height: size * 1.05,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.deepPurple.withValues(alpha: 0.12),
                width: 1.2,
              ),
            ),
          ),
          Transform.rotate(
            angle: math.pi / 8,
            child: Container(
              width: size * 1.2,
              height: size * 1.2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.cyan.withValues(alpha: 0.25),
                  width: 1,
                ),
              ),
            ),
          ),
          Image.asset(
            "utils/AI BOT.png",
            width: size,
            height: size,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }
}

class GradientText extends StatelessWidget {
  final String text;
  final TextStyle style;

  const GradientText(this.text, {super.key, required this.style});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) {
        return const LinearGradient(
          colors: novaGradientColors,
        ).createShader(bounds);
      },
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: style.copyWith(color: Colors.white),
      ),
    );
  }
}

class AuthHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final double logoSize;

  const AuthHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.logoSize = 90,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        BotLogo(size: logoSize),
        const SizedBox(height: 14),
        GradientText(
          title,
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 15,
            height: 1.45,
            color: Colors.black54,
          ),
        ),
      ],
    );
  }
}

PreferredSizeWidget authAppBar(BuildContext context) {
  return AppBar(
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    systemOverlayStyle: SystemUiOverlayStyle.dark,
    leading: IconButton(
      icon: const Icon(
        Icons.arrow_back_ios_new,
        color: Colors.black87,
        size: 20,
      ),
      onPressed: () => Navigator.pop(context),
    ),
  );
}

InputDecoration authInputDecoration({
  required String hint,
  required IconData icon,
  Widget? suffixIcon,
  double fontSize = 15,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(30),
    borderSide: BorderSide(color: Colors.grey[300]!),
  );

  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: Colors.grey[500], fontSize: fontSize),
    prefixIcon: Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Icon(icon, color: authAccent, size: 20),
    ),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: Colors.white,
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: authAccent, width: 1.5),
    ),
  );
}

class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key});

  Widget _line(List<Color> colors) {
    return Expanded(
      child: Container(
        height: 1.2,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(1),
          gradient: LinearGradient(colors: colors),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final purple = Colors.deepPurple.withValues(alpha: 0.35);
    final pink = Colors.pinkAccent.withValues(alpha: 0.35);

    return Row(
      children: [
        _line([Colors.transparent, purple]),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            "or",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.deepPurple.withValues(alpha: 0.7),
            ),
          ),
        ),
        _line([pink, Colors.transparent]),
      ],
    );
  }
}

class AuthSwitchLink extends StatelessWidget {
  final String prompt;
  final String action;
  final VoidCallback onTap;

  const AuthSwitchLink({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "$prompt ",
          style: const TextStyle(fontSize: 14, color: Colors.black54),
        ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            action,
            style: const TextStyle(
              fontSize: 14,
              color: authAccent,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
