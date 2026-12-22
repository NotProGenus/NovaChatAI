import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:url_launcher/url_launcher.dart';
import '../models/chat_model.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';
import '../utils/app_toast.dart';

class ChatBubble extends StatelessWidget {
  final ChatMessage message;

  const ChatBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isUser = message.isUser;
    final r = Responsive.of(context);
    final maxBubbleWidth =
        MediaQuery.of(context).size.width * (isUser ? 0.78 : 1.0);

    return Padding(
      padding: r.symmetricPadding(horizontal: 12, vertical: 6),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            CircleAvatar(
              radius: r.w(15),
              backgroundColor: isDark
                  ? AppColors.suggestionIconBgDark
                  : AppColors.suggestionIconBg,
              child: Icon(
                Icons.smart_toy_outlined,
                size: r.icon(17),
                color: AppColors.primaryBlue,
              ),
            ),
            SizedBox(width: r.w(8)),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxBubbleWidth),
              child: Container(
                padding: isUser
                    ? r.symmetricPadding(horizontal: 14, vertical: 10)
                    : r.symmetricPadding(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isUser
                      ? AppColors.userBubble
                      : (isDark ? AppColors.darkCard : Colors.white),
                  border: isUser
                      ? null
                      : Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : Colors.black.withValues(alpha: 0.06),
                        ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(isUser ? r.r(18) : r.r(4)),
                    topRight: Radius.circular(isUser ? r.r(4) : r.r(18)),
                    bottomLeft: Radius.circular(r.r(18)),
                    bottomRight: Radius.circular(r.r(18)),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isUser)
                      SelectableText(
                        message.text,
                        style: TextStyle(
                          fontSize: r.sp(15),
                          color: AppColors.userBubbleText,
                          height: 1.4,
                        ),
                      )
                    else
                      _MarkdownContent(text: message.text, isDark: isDark),
                    SizedBox(height: r.h(6)),
                    _Footer(message: message, isDark: isDark),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MarkdownContent extends StatelessWidget {
  final String text;
  final bool isDark;

  const _MarkdownContent({required this.text, required this.isDark});

  static String _normalize(String input) {
    var s = input.replaceAll(r'\n', '\n').replaceAll('\r\n', '\n');
    s = s.replaceAllMapped(
      RegExp(r'^(\s*)[•●▪◦]\s+', multiLine: true),
      (m) => '${m[1]}- ',
    );
    return s.trim();
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final textColor =
        isDark ? AppColors.aiBubbleTextDark : AppColors.aiBubbleTextLight;
    final headingColor = isDark ? Colors.white : const Color(0xFF0D1B2A);
    final codeBg = isDark ? const Color(0xFF1B1B1F) : const Color(0xFFF1F3F6);
    final borderColor = isDark ? AppColors.darkDivider : AppColors.lightDivider;
    final base = TextStyle(fontSize: r.sp(15), height: 1.5, color: textColor);

    final sheet = MarkdownStyleSheet(
      p: base,
      pPadding: EdgeInsets.zero,
      blockSpacing: r.h(10),
      h1: base.copyWith(
        fontSize: r.sp(20),
        fontWeight: FontWeight.w700,
        color: headingColor,
        height: 1.3,
      ),
      h1Padding: EdgeInsets.only(top: r.h(4)),
      h2: base.copyWith(
        fontSize: r.sp(18),
        fontWeight: FontWeight.w700,
        color: headingColor,
        height: 1.3,
      ),
      h2Padding: EdgeInsets.only(top: r.h(4)),
      h3: base.copyWith(
        fontSize: r.sp(16),
        fontWeight: FontWeight.w700,
        color: headingColor,
      ),
      h3Padding: EdgeInsets.only(top: r.h(2)),
      h4: base.copyWith(fontWeight: FontWeight.w700, color: headingColor),
      h5: base.copyWith(fontWeight: FontWeight.w600, color: headingColor),
      h6: base.copyWith(fontWeight: FontWeight.w600, color: headingColor),
      strong: TextStyle(fontWeight: FontWeight.w700, color: headingColor),
      em: const TextStyle(fontStyle: FontStyle.italic),
      a: const TextStyle(
        color: AppColors.primaryBlue,
        decoration: TextDecoration.underline,
      ),
      listIndent: r.w(20),
      listBullet: base.copyWith(
        color: AppColors.primaryBlue,
        fontWeight: FontWeight.w700,
      ),
      listBulletPadding: EdgeInsets.only(right: r.w(6)),
      code: TextStyle(
        fontFamily: 'monospace',
        fontSize: r.sp(13.5),
        color: isDark ? const Color(0xFFFF8A80) : const Color(0xFFC62828),
        backgroundColor: codeBg,
      ),
      codeblockPadding: EdgeInsets.all(r.w(12)),
      codeblockDecoration: BoxDecoration(
        color: codeBg,
        borderRadius: BorderRadius.circular(r.r(10)),
        border: Border.all(color: borderColor.withValues(alpha: 0.5)),
      ),
      blockquote: base.copyWith(
        fontStyle: FontStyle.italic,
        color: isDark
            ? AppColors.darkTextSecondary
            : AppColors.lightTextSecondary,
      ),
      blockquotePadding: EdgeInsets.fromLTRB(r.w(12), r.h(6), r.w(8), r.h(6)),
      blockquoteDecoration: BoxDecoration(
        color: AppColors.primaryBlue.withValues(alpha: isDark ? 0.10 : 0.06),
        border: const Border(
          left: BorderSide(color: AppColors.primaryBlue, width: 3),
        ),
        borderRadius: BorderRadius.circular(r.r(4)),
      ),
      tableHead: base.copyWith(
        fontWeight: FontWeight.w700,
        color: headingColor,
      ),
      tableBody: base,
      tableBorder: TableBorder.all(
        color: borderColor.withValues(alpha: 0.6),
        width: 0.8,
      ),
      tableCellsPadding: EdgeInsets.symmetric(
        horizontal: r.w(10),
        vertical: r.h(6),
      ),
      tableColumnWidth: const IntrinsicColumnWidth(),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: borderColor, width: 1)),
      ),
    );

    return MarkdownBody(
      data: _normalize(text),
      selectable: true,
      softLineBreak: true,
      styleSheet: sheet,
      extensionSet: md.ExtensionSet.gitHubFlavored,
      onTapLink: (text, href, title) async {
        if (href == null) return;
        final uri = Uri.tryParse(href);
        if (uri != null) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
    );
  }
}

class _Footer extends StatelessWidget {
  final ChatMessage message;
  final bool isDark;

  const _Footer({required this.message, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final color = message.isUser
        ? Colors.white70
        : (isDark
            ? AppColors.darkTextSecondary
            : AppColors.lightTextSecondary);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _formatTime(message.timestamp),
          style: TextStyle(fontSize: r.sp(11), color: color),
        ),
        if (!message.isUser) ...[
          SizedBox(width: r.w(10)),
          InkWell(
            borderRadius: BorderRadius.circular(r.r(12)),
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: message.text));
              if (context.mounted) {
                AppToast.show(
                  context,
                  'Copied to clipboard',
                  type: ToastType.success,
                  duration: const Duration(seconds: 2),
                );
              }
            },
            child: Padding(
              padding: EdgeInsets.all(r.w(2)),
              child: Icon(Icons.copy_rounded, size: r.icon(15), color: color),
            ),
          ),
        ],
      ],
    );
  }

  static String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$hour12:$minute $period';
  }
}
