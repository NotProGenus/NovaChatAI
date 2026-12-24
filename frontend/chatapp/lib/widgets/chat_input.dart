import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';

class ChatInput extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback? onFileTap;

  final String? attachmentName;
  final VoidCallback? onRemoveAttachment;

  final bool isUploading;

  /// When false the whole input is locked (e.g. while chats are loading).
  final bool enabled;

  /// True while a sent message is waiting for its reply.
  final bool isSending;

  const ChatInput({
    super.key,
    required this.controller,
    required this.onSend,
    this.onFileTap,
    this.attachmentName,
    this.onRemoveAttachment,
    this.isUploading = false,
    this.enabled = true,
    this.isSending = false,
  });

  bool get _locked => isUploading || !enabled;
  bool get _sendLocked => _locked || isSending;

  void _handleSend() {
    if (_sendLocked) return;

    if (controller.text.trim().isNotEmpty) {
      onSend();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final r = Responsive.of(context);

    return Container(
      padding: r.symmetricPadding(horizontal: 12, vertical: 10),
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : Colors.grey[100],
            borderRadius: BorderRadius.circular(r.r(24)),
            border: Border.all(
              color: isDark ? AppColors.darkDivider : Colors.grey[300]!,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (attachmentName != null)
                Padding(
                  padding: r.symmetricPadding(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.picture_as_pdf_rounded,
                        color: AppColors.primaryBlue,
                        size: r.icon(25),
                      ),

                      SizedBox(width: r.w(8)),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              attachmentName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkText
                                    : AppColors.lightText,
                                fontSize: r.sp(13),
                              ),
                            ),

                            if (isUploading)
                              Text(
                                'Uploading document...',
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                  fontSize: r.sp(11),
                                ),
                              ),
                          ],
                        ),
                      ),

                      if (isUploading)
                        Padding(
                          padding: r.symmetricPadding(horizontal: 8),
                          child: SizedBox(
                            width: r.w(18),
                            height: r.w(18),
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          ),
                        )
                      else
                        IconButton(
                          onPressed: onRemoveAttachment,
                          icon: Icon(
                            Icons.close_rounded,
                            size: r.icon(19),
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                    ],
                  ),
                ),

              // INPUT ROW
              Row(
                children: [
                  IconButton(
                    onPressed: _locked ? null : onFileTap,
                    icon: Icon(
                      Icons.attach_file_rounded,
                      color: isDark ? AppColors.darkText : AppColors.lightText,
                      size: r.icon(23),
                    ),
                  ),

                  Expanded(
                    child: TextField(
                      controller: controller,
                      enabled: enabled,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: !enabled
                            ? 'Loading your chats...'
                            : isUploading
                            ? 'Uploading document...'
                            : 'Type a message...',
                        hintStyle: TextStyle(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                          fontSize: r.sp(15),
                        ),
                        border: InputBorder.none,
                        contentPadding: r.symmetricPadding(
                          horizontal: 4,
                          vertical: 12,
                        ),
                      ),
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkText
                            : AppColors.lightText,
                        fontSize: r.sp(15),
                      ),
                      onSubmitted: (_) => _handleSend(),
                    ),
                  ),

                  GestureDetector(
                    onTap: _sendLocked ? null : _handleSend,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: r.w(40),
                      height: r.w(40),
                      margin: r.symmetricPadding(horizontal: 6),
                      decoration: BoxDecoration(
                        color: _locked
                            ? Colors.grey
                            : isSending
                            ? AppColors.primaryBlue.withValues(alpha: 0.75)
                            : AppColors.primaryBlue,
                        shape: BoxShape.circle,
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(
                              scale: animation,
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            ),
                        child: isSending
                            ? SizedBox(
                                key: const ValueKey('sending'),
                                width: r.icon(18),
                                height: r.icon(18),
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                Icons.send_rounded,
                                key: const ValueKey('send'),
                                color: Colors.white,
                                size: r.icon(20),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
