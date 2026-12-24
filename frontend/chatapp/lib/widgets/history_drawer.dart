import 'package:flutter/material.dart';
import '../models/chat_model.dart';
import '../screens/career_hub_screen.dart';
import '../services/chat_service.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';

class HistoryDrawer extends StatelessWidget {
  final ChatService chatService;
  final VoidCallback onNewChat;
  final void Function(String sessionId) onSessionTap;
  final void Function(String sessionId) onDeleteSession;
  final void Function(String sessionId, String newTitle) onRenameSession;
  final VoidCallback onLogout;
  final bool isDarkMode;
  final void Function(bool value) onDarkModeToggle;
  final String? currentSessionId;

  /// Session currently being deleted; its tile shows a spinner.
  final String? deletingSessionId;

  /// True while a chat action runs; drawer actions are locked.
  final bool isBusy;

  const HistoryDrawer({
    super.key,
    required this.chatService,
    required this.onNewChat,
    required this.onSessionTap,
    required this.onDeleteSession,
    required this.onRenameSession,
    required this.onLogout,
    required this.isDarkMode,
    required this.onDarkModeToggle,
    this.currentSessionId,
    this.deletingSessionId,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sessions = chatService.sessions;
    final r = Responsive.of(context);

    return Drawer(
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      width: r.w(300),
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: r.padding(left: 20, top: 4, right: 8, bottom: 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShaderMask(
                    shaderCallback: (bounds) {
                      return AppGradients.novaChatGradient.createShader(bounds);
                    },
                    child: Text(
                      'NovaChat',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: r.sp(24),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: isDark ? AppColors.darkText : AppColors.lightText,
                      size: r.icon(24),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            Padding(
              padding: r.padding(left: 16, top: 4, right: 16, bottom: 24),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ActionBox(
                      icon: Icons.add_rounded,
                      label: 'New',
                      highlighted: true,
                      isDark: isDark,
                      enabled: !isBusy,
                      onTap: () {
                        Navigator.pop(context);
                        onNewChat();
                      },
                    ),
                    SizedBox(height: r.h(12)),
                    _ActionBox(
                      icon: Icons.work_outline_rounded,
                      label: 'Career Hub',
                      isDark: isDark,
                      onTap: () {
                        final navigator = Navigator.of(context);
                        navigator.pop();
                        navigator.push(
                          MaterialPageRoute(
                            builder: (_) => const CareerHubScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Previous Chats header
            Padding(
              padding: r.symmetricPadding(horizontal: 20, vertical: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Previous Chats',
                  style: TextStyle(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ),
            ),

            // Chat history list
            Expanded(
              child: sessions.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: r.icon(48),
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                          SizedBox(height: r.h(12)),
                          Text(
                            'No chats yet',
                            style: TextStyle(
                              fontSize: r.sp(14),
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: r.symmetricPadding(horizontal: 8),
                      itemCount: sessions.length,
                      itemBuilder: (context, index) {
                        final session = sessions[index];
                        final isActive = session.id == currentSessionId;
                        return _ChatHistoryTile(
                          session: session,
                          isActive: isActive,
                          isDark: isDark,
                          isDeleting: session.id == deletingSessionId,
                          enabled: !isBusy,
                          onTap: () {
                            Navigator.pop(context);
                            onSessionTap(session.id);
                          },
                          onDelete: () => onDeleteSession(session.id),
                          onRename: (newTitle) =>
                              onRenameSession(session.id, newTitle),
                        );
                      },
                    ),
            ),

            // Bottom section
            Divider(
              color: isDark ? AppColors.darkDivider : AppColors.lightDivider,
            ),

            // Dark Mode toggle
            ListTile(
              leading: Icon(
                Icons.dark_mode_outlined,
                color: isDark ? AppColors.darkText : AppColors.lightText,
                size: r.icon(22),
              ),
              title: Text(
                'Dark Mode',
                style: TextStyle(
                  color: isDark ? AppColors.darkText : AppColors.lightText,
                  fontSize: r.sp(15),
                ),
              ),
              dense: true,
              trailing: Switch(
                value: isDarkMode,
                onChanged: onDarkModeToggle,
                activeThumbColor: AppColors.primaryBlue,
              ),
            ),

            // Logout
            ListTile(
              leading: Icon(
                Icons.logout_outlined,
                color: isDark ? AppColors.darkText : AppColors.lightText,
                size: r.icon(22),
              ),
              title: Text(
                'Logout',
                style: TextStyle(
                  color: isDark ? AppColors.darkText : AppColors.lightText,
                  fontSize: r.sp(15),
                ),
              ),
              dense: true,
              onTap: () {
                Navigator.pop(context);
                onLogout();
              },
            ),
            SizedBox(height: r.h(8)),
          ],
        ),
      ),
    );
  }
}

class _ActionBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlighted;
  final bool isDark;
  final VoidCallback onTap;
  final bool enabled;

  const _ActionBox({
    required this.icon,
    required this.label,
    required this.isDark,
    required this.onTap,
    this.highlighted = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final radius = BorderRadius.circular(r.r(10));
    final fg = highlighted
        ? Colors.white
        : (isDark ? AppColors.darkText : AppColors.lightText);

    return AnimatedOpacity(
      opacity: enabled ? 1 : 0.5,
      duration: const Duration(milliseconds: 200),
      child: Container(
        width: r.w(150),
        height: r.h(40),
        decoration: BoxDecoration(
          gradient: highlighted
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primaryBlue, AppColors.gradientPurple],
                )
              : null,
          color: highlighted
              ? null
              : (isDark ? AppColors.darkCard : AppColors.lightSurface),
          borderRadius: radius,
          border: highlighted
              ? null
              : Border.all(
                  color: isDark
                      ? AppColors.darkDivider
                      : const Color(0xFFE3E3E3),
                ),
          boxShadow: highlighted
              ? [
                  BoxShadow(
                    color: AppColors.gradientPurple.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: radius,
            onTap: enabled ? onTap : null,
            child: Padding(
              padding: r.symmetricPadding(horizontal: 12),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: r.icon(20),
                    color: highlighted ? Colors.white : AppColors.primaryBlue,
                  ),
                  SizedBox(width: r.w(10)),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fg,
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatHistoryTile extends StatelessWidget {
  final ChatSession session;
  final bool isActive;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final void Function(String newTitle) onRename;
  final bool isDeleting;
  final bool enabled;

  const _ChatHistoryTile({
    required this.session,
    required this.isActive,
    required this.isDark,
    required this.onTap,
    required this.onDelete,
    required this.onRename,
    this.isDeleting = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return AnimatedOpacity(
      opacity: isDeleting ? 0.5 : 1,
      duration: const Duration(milliseconds: 200),
      child: Container(
        margin: r.symmetricPadding(vertical: 2),
        decoration: BoxDecoration(
          color: isActive
              ? (isDark
                    ? AppColors.primaryBlueDark.withValues(alpha: 0.2)
                    : AppColors.primaryBlue.withValues(alpha: 0.08))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(r.r(10)),
        ),
        child: ListTile(
          dense: true,
          leading: Icon(
            Icons.chat_bubble_outline,
            size: r.icon(20),
            color: isActive
                ? AppColors.primaryBlue
                : (isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary),
          ),
          title: Text(
            session.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: r.sp(14),
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
              color: isDark ? AppColors.darkText : AppColors.lightText,
            ),
          ),
          subtitle: Text(
            ChatService.formatDate(session.lastMessageAt),
            style: TextStyle(
              fontSize: r.sp(11),
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
          trailing: isDeleting
              ? Padding(
                  padding: r.symmetricPadding(horizontal: 12),
                  child: SizedBox(
                    width: r.w(18),
                    height: r.w(18),
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : PopupMenuButton<String>(
                  enabled: enabled,
                  icon: Icon(
                    Icons.more_vert,
                    size: r.icon(18),
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                  onSelected: (value) {
                    if (value == 'delete') {
                      onDelete();
                    } else if (value == 'rename') {
                      _showRenameDialog(context);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'rename',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Rename'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Colors.red,
                          ),
                          SizedBox(width: 8),
                          Text('Delete', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
          onTap: enabled ? onTap : null,
        ),
      ),
    );
  }

  void _showRenameDialog(BuildContext context) {
    final controller = TextEditingController(text: session.title);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename Chat'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Enter new name',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final newTitle = controller.text.trim();
              if (newTitle.isNotEmpty) {
                onRename(newTitle);
                Navigator.pop(context);
              }
            },
            child: const Text('Rename'),
          ),
        ],
      ),
    );
  }
}
