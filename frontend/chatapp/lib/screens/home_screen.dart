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
import 'welcome_screen.dart';
import '../services/auth_service.dart';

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

  PlatformFile? selectedFile;

  String? _documentId;

  List<ChatMessage> get _currentMessages =>
      _chatService.currentSession?.messages ?? [];

  bool get _hasMessages => _currentMessages.isNotEmpty;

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
      debugPrint('LOAD SESSIONS ERROR: $e');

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

      debugPrint('Selected File: ${file.name}');
      debugPrint('BEFORE DOCUMENT UPLOAD');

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

      debugPrint('AFTER DOCUMENT UPLOAD');
      debugPrint('DOCUMENT UPLOAD RESPONSE: $response');
      debugPrint('DOCUMENT ID: $_documentId');
    } catch (e) {
      debugPrint('FILE UPLOAD ERROR: $e');

      if (mounted) {
        setState(() {
          selectedFile = null;
          _documentId = null;
        });

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Document upload failed: $e')));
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
  Future<void> _sendMessage(String text) async {
    final message = text.trim();

    // Prevent sending while document is uploading.
    if (_isUploadingDocument) {
      debugPrint('DOCUMENT STILL UPLOADING - PLEASE WAIT');
      return;
    }

    if (message.isEmpty || _isTyping) return;

    setState(() {
      _messageController.clear();
      _isTyping = true;
    });

    try {
      // Create a backend session if none is active.
      if (_chatService.currentSession == null) {
        final title = message.length > 30
            ? '${message.substring(0, 30)}...'
            : message;

        debugPrint('BEFORE CREATE SESSION');

        await _chatService.createSession(title: title);

        debugPrint('AFTER CREATE SESSION');
      }

      final currentSession = _chatService.currentSession!;

      final isFirstUserMessage = currentSession.messages
          .where((m) => m.isUser)
          .isEmpty;

      // Save user message in backend database.
      debugPrint('BEFORE SAVING USER MESSAGE');

      await _chatService.sendMessage(message);

      debugPrint('AFTER SAVING USER MESSAGE');

      // Rename "New Chat" using the first message.
      if (isFirstUserMessage && currentSession.title == 'New Chat') {
        final title = message.length > 30
            ? '${message.substring(0, 30)}...'
            : message;

        debugPrint('BEFORE UPDATE SESSION');

        await _chatService.updateSession(
          sessionId: currentSession.id,
          title: title,
        );

        debugPrint('AFTER UPDATE SESSION');
      }

      if (!mounted) return;

      setState(() {});
      _scrollToBottom();

      // Check document ID and RAG condition.
      debugPrint('CURRENT DOCUMENT ID: $_documentId');

      debugPrint(
        'RAG CONDITION: '
        '${_documentId != null && _documentId!.isNotEmpty}',
      );

      if (_documentId != null && _documentId!.isNotEmpty) {
        // GET AI ANSWER FROM RAG BACKEND.
        debugPrint('BEFORE RAG QUERY');

        final response = await _chatService.askDocument(
          question: message,
          documentId: _documentId,
        );

        debugPrint('AFTER RAG QUERY');
        debugPrint('RAG QUERY RESPONSE: $response');

        final answer = response['answer']?.toString() ?? '';

        debugPrint('BEFORE SAVING AI RESPONSE');

        await _chatService.addMessage(
          sessionId: currentSession.id,
          content: answer,
          role: 'assistant',
        );

        debugPrint('AFTER SAVING AI RESPONSE');
      } else {
        // EXISTING DUMMY AI RESPONSE.
        debugPrint('DOCUMENT ID EMPTY - USING DUMMY RESPONSE');

        await Future.delayed(const Duration(milliseconds: 800));

        if (!mounted) return;

        final aiMessage = _chatService.generateAIResponse(
          message,
          addToSession: false,
        );

        debugPrint('BEFORE SAVING DUMMY AI RESPONSE');

        await _chatService.addMessage(
          sessionId: currentSession.id,
          content: aiMessage.text,
          role: 'assistant',
        );

        debugPrint('AFTER SAVING DUMMY AI RESPONSE');
      }

      if (!mounted) return;

      setState(() {
        _isTyping = false;
      });

      _scrollToBottom();
    } catch (e, stackTrace) {
      debugPrint('SEND MESSAGE ERROR: $e');
      debugPrint('SEND MESSAGE STACK TRACE: $stackTrace');

      if (!mounted) return;

      setState(() {
        _isTyping = false;
      });
    }
  }

  // CREATE NEW CHAT IN BACKEND
  Future<void> _startNewChat() async {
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
      debugPrint('CREATE SESSION ERROR: $e');
    }
  }

  // SWITCH SESSION USING BACKEND
  Future<void> _switchToSession(String sessionId) async {
    try {
      setState(() {
        _isTyping = false;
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
      debugPrint('SWITCH SESSION ERROR: $e');
    }
  }

  // DELETE SESSION FROM BACKEND
  Future<void> _deleteSession(String sessionId) async {
    try {
      await _chatService.deleteChatSession(sessionId: sessionId);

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
      debugPrint('DELETE SESSION ERROR: $e');
    }
  }

  // RENAME SESSION IN BACKEND
  Future<void> _renameSession(String sessionId, String newTitle) async {
    try {
      await _chatService.updateSession(sessionId: sessionId, title: newTitle);

      if (!mounted) return;

      setState(() {});
    } catch (e) {
      debugPrint('RENAME SESSION ERROR: $e');
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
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

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const WelcomeScreen()),
        (route) => false,
      );
    } catch (e) {
      debugPrint('LOGOUT ERROR: $e');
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
        onPressed: () => _scaffoldKey.currentState?.openDrawer(),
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
            SuggestionGrid(onSuggestionTap: (message) => _sendMessage(message)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final r = Responsive.of(context);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      appBar: _buildAppBar(isDark, r),
      drawer: HistoryDrawer(
        chatService: _chatService,
        currentSessionId: _chatService.currentSession?.id,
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
            child: _isLoadingSessions
                ? const Center(child: CircularProgressIndicator())
                : _hasMessages
                ? _buildChatView(r)
                : _buildWelcomeView(isDark, r),
          ),
          ChatInput(
            controller: _messageController,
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
  }

  Widget _buildChatView(Responsive r) {
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.only(top: r.h(16), bottom: r.h(8)),
      itemCount: _currentMessages.length + (_isTyping ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < _currentMessages.length) {
          return ChatBubble(message: _currentMessages[index]);
        }

        return _buildTypingIndicator(r);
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


