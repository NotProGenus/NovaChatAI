import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/chat_model.dart';
import '../services/chat_service.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/chat_input.dart';
import '../widgets/suggestion_card.dart';
import '../widgets/history_drawer.dart';
import '../widgets/splash_view.dart';
import 'welcome_screen.dart';
import '../services/auth_service.dart';
import '../utils/app_toast.dart';

class HomeScreen extends StatefulWidget {
  final String userName;
  final ThemeNotifier mythemeNotifier;

  const HomeScreen({
    super.key,
    required this.userName,
    required this.mythemeNotifier,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final ChatService _chatService = ChatService();
  final AuthService _authService = AuthService();

  final TextEditingController _messageController = TextEditingController();

  final ScrollController _scrollController = ScrollController();

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  bool _isTyping = false;
  bool _isLoadingSessions = true;
  bool _isUploadingDocument = false;

  // Message shown instantly while it is being saved to the backend.
  String? _pendingUserText;

  // Label for a chat-level action in progress (new / open / delete).
  // While set, the chat area shows a loading overlay and input is locked.
  String? _busyLabel;

  // Session being deleted, so its drawer tile can show a spinner.
  String? _deletingSessionId;

  bool get _isBusy => _busyLabel != null;

  // Last label shown, kept so the overlay text stays put while fading out.
  String _lastBusyLabel = '';

  PlatformFile? selectedFile;

  String? _documentId;

  List<ChatMessage> get _currentMessages =>
      _chatService.currentSession?.messages ?? [];

  bool get _hasMessages =>
      _currentMessages.isNotEmpty || _pendingUserText != null;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  // LOAD CHAT HISTORY
  Future<void> _loadSessions() async {
    try {
      await _chatService.getSessions();

      if (!mounted) return;

      setState(() {
        _isLoadingSessions = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingSessions = false;
      });
    }
  }

  // FILE PICKER AND DOCUMENT UPLOAD
  Future<void> _pickFile() async {
    if (_isUploadingDocument) return;

    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'txt'],
      );

      if (result.isEmpty) return;

      final file = result.first;
      final bytes = await file.readAsBytes();

      if (!mounted) return;

      setState(() {
        selectedFile = file;
        _documentId = null;
        _isUploadingDocument = true;
      });

      final response = await _chatService.uploadDocument(
        filename: file.name,
        bytes: bytes,
      );

      if (!mounted) return;

      final documentId = response['document_id']?.toString();

      if (documentId == null || documentId.isEmpty) {
        throw Exception('Document ID missing in upload response.');
      }

      setState(() {
        _documentId = documentId;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          selectedFile = null;
          _documentId = null;
        });

        AppToast.error(context, e, title: 'Document upload failed');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingDocument = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // SEND MESSAGE
  Future<void> _sendMessage(String text, {bool fromSuggestion = false}) async {
    final message = text.trim();

    // Prevent sending while sessions load, a chat action runs, or a
    // document is uploading.
    if (_isLoadingSessions || _isBusy || _isUploadingDocument) {
      return;
    }

    if (message.isEmpty || _isTyping) return;

    var saved = false;

    setState(() {
      _messageController.clear();
      _isTyping = true;
      // Show the message right away so the chat view opens immediately,
      // with the typing indicator as the loader.
      _pendingUserText = message;
    });

    _scrollToBottom();

    try {
      // Create a backend session if none is active.
      if (_chatService.currentSession == null) {
        final title = message.length > 30
            ? '${message.substring(0, 30)}...'
            : message;

        await _chatService.createSession(title: title);
      }

      final currentSession = _chatService.currentSession!;

      final isFirstUserMessage = currentSession.messages
          .where((m) => m.isUser)
          .isEmpty;

      final history = List<ChatMessage>.of(currentSession.messages);

      // Save user message in backend database.
      await _chatService.sendMessage(message);
      saved = true;

      if (mounted) {
        setState(() {
          _pendingUserText = null;
        });
        _scrollToBottom();
      }

      // Rename "New Chat" using the first message.
      if (isFirstUserMessage && currentSession.title == 'New Chat') {
        final title = message.length > 30
            ? '${message.substring(0, 30)}...'
            : message;

        await _chatService.updateSession(
          sessionId: currentSession.id,
          title: title,
        );
      }

      if (!mounted) return;

      setState(() {});
      _scrollToBottom();

      // Check document ID and RAG condition.
      if (_documentId != null && _documentId!.isNotEmpty) {
        // GET AI ANSWER FROM RAG BACKEND.
        final response = await _chatService.askDocument(
          question: message,
          documentId: _documentId,
          history: history,
        );

        final answer = response['answer']?.toString() ?? '';

        await _chatService.addMessage(
          sessionId: currentSession.id,
          content: answer,
          role: 'assistant',
        );
      } else {
        // EXISTING DUMMY AI RESPONSE.
        await Future.delayed(const Duration(milliseconds: 800));

        if (!mounted) return;

        final aiMessage = _chatService.generateAIResponse(
          message,
          addToSession: false,
        );

        await _chatService.addMessage(
          sessionId: currentSession.id,
          content: aiMessage.text,
          role: 'assistant',
        );
      }

      if (!mounted) return;

      setState(() {
        _isTyping = false;
      });

      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isTyping = false;
        _pendingUserText = null;

        // Give the text back so the user can retry.
        if (!saved && !fromSuggestion && _messageController.text.isEmpty) {
          _messageController.text = message;
        }
      });

      _showError(e, saved ? 'No reply received' : 'Message not sent');
    }
  }

  void _showError(Object error, String title) {
    if (!mounted) return;
    AppToast.error(context, error, title: title);
  }

  // CREATE NEW CHAT IN BACKEND
  Future<void> _startNewChat() async {
    if (_isBusy) return;

    setState(() => _busyLabel = 'Starting a new chat...');

    try {
      await _chatService.createSession(title: 'New Chat');

      if (!mounted) return;

      setState(() {
        _messageController.clear();
        _isTyping = false;
        selectedFile = null;
        _documentId = null;
      });
    } catch (e) {
      _showError(e, 'Could not start a new chat');
    } finally {
      if (mounted) setState(() => _busyLabel = null);
    }
  }

  // SWITCH SESSION USING BACKEND
  Future<void> _switchToSession(String sessionId) async {
    if (_isBusy || sessionId == _chatService.currentSession?.id) return;

    try {
      setState(() {
        _isTyping = false;
        _busyLabel = 'Opening chat...';
      });

      await _chatService.switchToSession(sessionId);

      if (!mounted) return;

      setState(() {
        _messageController.clear();
        selectedFile = null;
        _documentId = null;
      });

      _scrollToBottom();
    } catch (e) {
      _showError(e, 'Could not open this chat');
    } finally {
      if (mounted) setState(() => _busyLabel = null);
    }
  }

  // BACK BUTTON: leave the open chat and show the home screen grid.
  // The app only closes when the home screen is already showing.
  bool get _canExitApp => !_hasMessages;

  void _handleBack(bool didPop, Object? result) {
    if (didPop) return;

    // Wait for the reply or chat action to finish before leaving the chat.
    if (_isTyping || _isBusy) return;

    setState(() {
      _chatService.closeCurrentSession();
      _pendingUserText = null;
      _messageController.clear();
      selectedFile = null;
      _documentId = null;
    });
  }

  // DELETE SESSION FROM BACKEND
  Future<void> _deleteSession(String sessionId) async {
    if (_isBusy) return;

    final isCurrent = sessionId == _chatService.currentSession?.id;

    setState(() {
      _deletingSessionId = sessionId;
      _busyLabel = 'Deleting chat...';
    });

    try {
      await _chatService.deleteChatSession(sessionId: sessionId);

      if (isCurrent && mounted && _chatService.currentSession != null) {
        setState(() => _busyLabel = 'Loading chat...');
      }

      final currentSession = _chatService.currentSession;

      if (currentSession != null) {
        await _chatService.getMessages(sessionId: currentSession.id);
      }

      if (!mounted) return;

      setState(() {
        _isTyping = false;
        _messageController.clear();
        selectedFile = null;
        _documentId = null;
      });
    } catch (e) {
      _showError(e, 'Could not delete this chat');
    } finally {
      if (mounted) {
        setState(() {
          _deletingSessionId = null;
          _busyLabel = null;
        });
      }
    }
  }

  // RENAME SESSION IN BACKEND
  Future<void> _renameSession(String sessionId, String newTitle) async {
    try {
      await _chatService.updateSession(sessionId: sessionId, title: newTitle);

      if (!mounted) return;

      setState(() {});
    } catch (e) {
      _showError(e, 'Could not rename this chat');
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!mounted) return;
      // During the chat view's fade transition the old and new lists can
      // both be attached, so scroll each one instead of using `.position`.
      for (final position in _scrollController.positions.toList()) {
        position.animateTo(
          position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // LOGOUT
  Future<void> _logout() async {
    try {
      await _authService.logout();
    } catch (e) {
      debugPrint('Logout failed: $e');
    } finally {
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const WelcomeScreen()),
          (route) => false,
        );
      }
    }
  }

  PreferredSizeWidget _buildAppBar(bool isDark, Responsive r) {
    return AppBar(
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      elevation: 0.5,
      leading: IconButton(
        icon: Icon(
          Icons.menu,
          color: isDark ? AppColors.darkText : AppColors.lightText,
          size: r.icon(24),
        ),
        onPressed: _isLoadingSessions
            ? null
            : () => _scaffoldKey.currentState?.openDrawer(),
      ),
      centerTitle: true,
      title: ShaderMask(
        shaderCallback: (bounds) {
          return AppGradients.novaChatGradient.createShader(bounds);
        },
        child: Text(
          'NovaChat',
          style: TextStyle(
            color: Colors.white,
            fontSize: r.sp(22),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeView(bool isDark, Responsive r) {
    return SingleChildScrollView(
      child: Padding(
        padding: r.symmetricPadding(vertical: 40),
        child: Column(
          children: [
            Text(
              'Hello!',
              style: TextStyle(
                fontSize: r.sp(32),
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.darkText : AppColors.lightText,
              ),
            ),
            SizedBox(height: r.h(8)),
            Text(
              'How can I help you today?',
              style: TextStyle(
                fontSize: r.sp(17),
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
            SizedBox(height: r.h(36)),
            SuggestionGrid(
              disabled: _isTyping || _isUploadingDocument,
              onSuggestionTap: (_, message) =>
                  _sendMessage(message, fromSuggestion: true),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final r = Responsive.of(context);

    if (_busyLabel != null) _lastBusyLabel = _busyLabel!;

    final scaffold = Scaffold(
      key: _scaffoldKey,
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      appBar: _buildAppBar(isDark, r),
      drawerEnableOpenDragGesture: !_isLoadingSessions,
      drawer: HistoryDrawer(
        chatService: _chatService,
        currentSessionId: _chatService.currentSession?.id,
        deletingSessionId: _deletingSessionId,
        isBusy: _isBusy,
        onNewChat: _startNewChat,
        onSessionTap: _switchToSession,
        onDeleteSession: _deleteSession,
        onRenameSession: _renameSession,
        onLogout: _logout,
        isDarkMode: widget.mythemeNotifier.isDarkMode,
        onDarkModeToggle: (value) {
          widget.mythemeNotifier.setDarkMode(value);
        },
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(child: _buildMainContent(isDark, r)),
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: !_isBusy,
                    child: AnimatedOpacity(
                      opacity: _isBusy ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: _BusyOverlay(
                        label: _lastBusyLabel,
                        isDark: isDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          ChatInput(
            controller: _messageController,
            enabled: !_isLoadingSessions && !_isBusy,
            isSending: _isTyping,
            onSend: () => _sendMessage(_messageController.text),
            onFileTap: _isUploadingDocument ? null : _pickFile,
            attachmentName: selectedFile?.name,
            isUploading: _isUploadingDocument,
            onRemoveAttachment: _isUploadingDocument
                ? null
                : () {
                    setState(() {
                      selectedFile = null;
                      _documentId = null;
                    });
                  },
          ),
        ],
      ),
    );

    // Branded splash covers the screen until chat history is ready,
    // then fades out. It also blocks all taps while visible.
    return PopScope(
      canPop: _canExitApp,
      onPopInvokedWithResult: _handleBack,
      child: Stack(
        children: [
          scaffold,
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !_isLoadingSessions,
              child: AnimatedOpacity(
                opacity: _isLoadingSessions ? 1 : 0,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOut,
                child: const SplashView(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent(bool isDark, Responsive r) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: _isLoadingSessions
          ? const SizedBox.shrink()
          : _hasMessages
          ? KeyedSubtree(
              key: ValueKey('chat-${_chatService.currentSession?.id}'),
              child: _buildChatView(r),
            )
          : KeyedSubtree(
              key: const ValueKey('welcome'),
              child: _buildWelcomeView(isDark, r),
            ),
    );
  }

  Widget _buildChatView(Responsive r) {
    final messages = _currentMessages;
    final pending = _pendingUserText;
    final pendingCount = pending != null ? 1 : 0;

    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.only(top: r.h(16), bottom: r.h(8)),
      itemCount: messages.length + pendingCount + (_isTyping ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < messages.length) {
          return ChatBubble(message: messages[index]);
        }

        if (pending != null && index == messages.length) {
          return _AppearIn(
            key: const ValueKey('pending-message'),
            child: ChatBubble(
              message: ChatMessage(text: pending, isUser: true),
            ),
          );
        }

        return _AppearIn(
          key: const ValueKey('typing-indicator'),
          delay: const Duration(milliseconds: 150),
          child: _buildTypingIndicator(r),
        );
      },
    );
  }

  Widget _buildTypingIndicator(Responsive r) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: r.symmetricPadding(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: r.w(16),
            backgroundColor: isDark
                ? AppColors.suggestionIconBgDark
                : AppColors.suggestionIconBg,
            child: Icon(
              Icons.smart_toy_outlined,
              size: r.icon(18),
              color: AppColors.primaryBlue,
            ),
          ),
          SizedBox(width: r.w(8)),
          Container(
            padding: r.symmetricPadding(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.aiBubbleLight,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(r.r(18)),
                topRight: Radius.circular(r.r(18)),
                bottomLeft: Radius.circular(r.r(4)),
                bottomRight: Radius.circular(r.r(18)),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                return Padding(
                  padding: r.symmetricPadding(horizontal: 3),
                  child: _BouncingDot(delay: i * 200, dotSize: r.w(8)),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dims the chat area and shows a spinner with a label while a chat
/// action (new chat, opening or deleting a chat) is running.
class _BusyOverlay extends StatelessWidget {
  final String label;
  final bool isDark;

  const _BusyOverlay({required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final bg = isDark ? AppColors.darkBackground : AppColors.lightBackground;

    return ColoredBox(
      color: bg.withValues(alpha: 0.85),
      child: Center(
        child: Container(
          padding: r.symmetricPadding(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightSurface,
            borderRadius: BorderRadius.circular(r.r(16)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: r.w(20),
                height: r.w(20),
                child: const CircularProgressIndicator(strokeWidth: 2.4),
              ),
              SizedBox(width: r.w(14)),
              Text(
                label,
                style: TextStyle(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w500,
                  color: isDark ? AppColors.darkText : AppColors.lightText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fades and slides a widget up into place the first time it is built.
class _AppearIn extends StatefulWidget {
  final Widget child;
  final Duration delay;

  const _AppearIn({super.key, required this.child, this.delay = Duration.zero});

  @override
  State<_AppearIn> createState() => _AppearInState();
}

class _AppearInState extends State<_AppearIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );

  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.35),
          end: Offset.zero,
        ).animate(_curve),
        child: widget.child,
      ),
    );
  }
}

class _BouncingDot extends StatefulWidget {
  final int delay;
  final double dotSize;

  const _BouncingDot({required this.delay, this.dotSize = 8});

  @override
  State<_BouncingDot> createState() => _BouncingDotState();
}

class _BouncingDotState extends State<_BouncingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _animation = Tween<double>(
      begin: 0,
      end: -6,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) {
        _controller.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _animation.value),
          child: Container(
            width: widget.dotSize,
            height: widget.dotSize,
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.6),
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }
}
