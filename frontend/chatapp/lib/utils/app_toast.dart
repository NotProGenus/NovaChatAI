import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

enum ToastType { error, success, info }

class AppToast {
  static OverlayEntry? _current;
  static Timer? _timer;

  static void show(
    BuildContext context,
    String message, {
    ToastType type = ToastType.info,
    String? title,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _dismiss();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _ToastView(
        message: message,
        title: title,
        type: type,
        onDismiss: () {
          if (_current == entry) _dismiss();
        },
      ),
    );

    _current = entry;
    overlay.insert(entry);
    _timer = Timer(duration, () {
      if (_current == entry) _dismiss();
    });
  }

  static void error(
    BuildContext context,
    Object error, {
    required String title,
  }) {
    final message = friendlyErrorMessage(error);
    if (message == null) return;
    show(context, message, type: ToastType.error, title: title);
  }

  static void _dismiss() {
    _timer?.cancel();
    _timer = null;
    _current?.remove();
    _current = null;
  }
}

String? friendlyErrorMessage(Object error) {
  if (error is GoogleSignInException) {
    switch (error.code) {
      case GoogleSignInExceptionCode.canceled:
      case GoogleSignInExceptionCode.interrupted:
        return null;
      default:
        return 'Google sign-in did not work. Please try again.';
    }
  }

  if (error is DioException) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.connectionError:
        return "Can't reach the server. Check your internet connection.";
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'The server is taking too long. Please try again.';
      case DioExceptionType.cancel:
        return null;
      default:
        break;
    }

    final status = error.response?.statusCode;
    final data = error.response?.data;
    final detail = data is Map ? data['detail'] : null;

    if (status == 401 && detail is! String) {
      return 'Your session has expired. Please log in again.';
    }
    if (detail is String && detail.isNotEmpty) {
      if (detail == 'Not authenticated') {
        return 'Your session has expired. Please log in again.';
      }
      return detail;
    }
    if (detail is List) return 'Please check your details and try again.';
    if (status != null && status >= 500) {
      return 'Something went wrong on our side. Please try again.';
    }
    return 'Something went wrong. Please try again.';
  }

  final text = error.toString();
  if (text.startsWith('Exception: ')) return text.substring(11);
  return 'Something went wrong. Please try again.';
}

class _ToastView extends StatefulWidget {
  final String message;
  final String? title;
  final ToastType type;
  final VoidCallback onDismiss;

  const _ToastView({
    required this.message,
    required this.title,
    required this.type,
    required this.onDismiss,
  });

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = switch (widget.type) {
      ToastType.error => (Icons.error_rounded, const Color(0xFFE53935)),
      ToastType.success => (Icons.check_circle_rounded, const Color(0xFF43A047)),
      ToastType.info => (Icons.info_rounded, Colors.deepPurple),
    };

    final animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -0.6),
                end: Offset.zero,
              ).animate(animation),
              child: Material(
                color: Colors.transparent,
                child: GestureDetector(
                  onTap: widget.onDismiss,
                  onVerticalDragEnd: (_) => widget.onDismiss(),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border(left: BorderSide(color: color, width: 4)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(icon, color: color, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (widget.title != null)
                                Text(
                                  widget.title!,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black87,
                                  ),
                                ),
                              Text(
                                widget.message,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  height: 1.35,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
