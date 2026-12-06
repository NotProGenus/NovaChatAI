import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/chat_model.dart';
import '../models/job_model.dart';
import '../services/job_service.dart';
import '../utils/constants.dart';
import '../utils/job_format.dart';
import '../utils/responsive.dart';
import '../widgets/job_card.dart';

class JobDetailScreen extends StatefulWidget {
  final Job job;
  final bool hasResume;

  const JobDetailScreen({
    super.key,
    required this.job,
    required this.hasResume,
  });

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  final JobService _jobService = JobService();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<ChatMessage> _messages = [];
  bool _isAnswering = false;

  List<String> get _suggestions => widget.hasResume
      ? const [
          'Am I a good fit for this job?',
          'What should I highlight in my application?',
          'What interview questions might they ask?',
          'Write a short cover letter for this job',
        ]
      : const [
          'What skills does this job need?',
          'What interview questions might they ask?',
          'Explain this role in simple words',
        ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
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

  Future<void> _ask(String text) async {
    final question = text.trim();

    if (question.isEmpty || _isAnswering) return;

    // Earlier messages, captured before the new one is added.
    final history = List<ChatMessage>.of(_messages);

    setState(() {
      _controller.clear();
      _messages.add(ChatMessage(text: question, isUser: true));
      _isAnswering = true;
    });

    _scrollToBottom();

    try {
      final answer = await _jobService.askAboutJob(
        job: widget.job,
        question: question,
        history: history,
      );

      if (!mounted) return;

      setState(() {
        _messages.add(ChatMessage(text: answer, isUser: false));
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _messages.add(
          ChatMessage(text: JobService.errorMessage(e), isUser: false),
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _isAnswering = false;
        });
        _scrollToBottom();
      }
    }
  }

  Future<void> _openListing() async {
    final uri = Uri.tryParse(widget.job.url);

    final opened =
        uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication);

    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn\'t open the job listing.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final r = Responsive.of(context);

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: isDark
            ? AppColors.darkSurface
            : AppColors.lightSurface,
        elevation: 0.5,
        title: Text(
          'Job details',
          style: TextStyle(
            fontSize: r.sp(18),
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.darkText : AppColors.lightText,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scrollController,
              padding: r.symmetricPadding(vertical: 12),
              children: [
                _buildDetails(isDark, r),
                _buildChatHeader(isDark, r),
                if (_messages.isEmpty) _buildSuggestions(isDark, r),
                ..._messages.map((m) => _buildMessage(m, isDark, r)),
                if (_isAnswering) _buildThinking(isDark, r),
              ],
            ),
          ),
          _buildInput(isDark, r),
        ],
      ),
    );
  }

  Widget _buildDetails(bool isDark, Responsive r) {
    final job = widget.job;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final secondaryColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    final facts = [
      JobFormat.salary(job),
      JobFormat.contract(job),
      JobFormat.posted(job),
    ].whereType<String>().toList();

    return Container(
      margin: r.symmetricPadding(horizontal: 16, vertical: 4),
      padding: r.symmetricPadding(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(r.r(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            job.title,
            style: TextStyle(
              fontSize: r.sp(19),
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          SizedBox(height: r.h(6)),
          Text(
            [
              job.company,
              job.location,
            ].whereType<String>().where((s) => s.isNotEmpty).join(' • '),
            style: TextStyle(fontSize: r.sp(14), color: secondaryColor),
          ),
          if (facts.isNotEmpty) ...[
            SizedBox(height: r.h(4)),
            Text(
              facts.join('  ·  '),
              style: TextStyle(fontSize: r.sp(13), color: secondaryColor),
            ),
          ],

          // Match summary
          if (job.matchScore != null) ...[
            SizedBox(height: r.h(14)),
            Row(
              children: [
                MatchBadge(score: job.matchScore!),
                SizedBox(width: r.w(8)),
                Text(
                  JobFormat.scoreLabel(job.matchScore!),
                  style: TextStyle(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w600,
                    color: JobFormat.scoreColor(job.matchScore!),
                  ),
                ),
              ],
            ),
            if (job.matchReason != null) ...[
              SizedBox(height: r.h(6)),
              Text(
                job.matchReason!,
                style: TextStyle(
                  fontSize: r.sp(13),
                  color: textColor,
                  height: 1.3,
                ),
              ),
            ],
            if (job.matchedSkills.isNotEmpty)
              _skillRow('You have', job.matchedSkills, JobFormat.scoreColor(80), r),
            if (job.missingSkills.isNotEmpty)
              _skillRow('Missing', job.missingSkills, JobFormat.scoreColor(50), r),
          ],

          // Description preview
          if (job.description.isNotEmpty) ...[
            SizedBox(height: r.h(14)),
            Text(
              'About the job',
              style: TextStyle(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
            SizedBox(height: r.h(4)),
            Text(
              job.description,
              style: TextStyle(
                fontSize: r.sp(13),
                color: textColor,
                height: 1.4,
              ),
            ),
            SizedBox(height: r.h(4)),
            Text(
              'This is a preview. See the full listing for all details.',
              style: TextStyle(
                fontSize: r.sp(12),
                fontStyle: FontStyle.italic,
                color: secondaryColor,
              ),
            ),
          ],

          SizedBox(height: r.h(14)),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _openListing,
              icon: const Icon(Icons.open_in_new),
              label: const Text('View full listing & apply'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                padding: r.symmetricPadding(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.r(12)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _skillRow(
    String label,
    List<String> skills,
    Color color,
    Responsive r,
  ) {
    return Padding(
      padding: r.padding(top: 8),
      child: Wrap(
        spacing: r.w(6),
        runSpacing: r.h(6),
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            '$label:',
            style: TextStyle(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          ...skills.map(
            (skill) => Container(
              padding: r.symmetricPadding(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(r.r(10)),
              ),
              child: Text(
                skill,
                style: TextStyle(fontSize: r.sp(12), color: color),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatHeader(bool isDark, Responsive r) {
    return Padding(
      padding: r.padding(left: 20, top: 20, right: 20, bottom: 8),
      child: Row(
        children: [
          Icon(
            Icons.smart_toy_outlined,
            color: AppColors.primaryBlue,
            size: r.icon(20),
          ),
          SizedBox(width: r.w(8)),
          Text(
            'Ask NovaChat about this job',
            style: TextStyle(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.darkText : AppColors.lightText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions(bool isDark, Responsive r) {
    return Padding(
      padding: r.symmetricPadding(horizontal: 16),
      child: Wrap(
        spacing: r.w(8),
        runSpacing: r.h(8),
        children: _suggestions
            .map(
              (text) => ActionChip(
                label: Text(text, style: TextStyle(fontSize: r.sp(13))),
                onPressed: () => _ask(text),
                backgroundColor: isDark
                    ? AppColors.darkCard
                    : AppColors.lightSurface,
                side: BorderSide(
                  color: AppColors.primaryBlue.withValues(alpha: 0.4),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildMessage(ChatMessage message, bool isDark, Responsive r) {
    final isUser = message.isUser;
    final textColor = isUser
        ? AppColors.userBubbleText
        : (isDark ? AppColors.aiBubbleTextDark : AppColors.aiBubbleTextLight);

    return Padding(
      padding: r.symmetricPadding(horizontal: 16, vertical: 6),
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: r.screenWidth * 0.85),
          child: Container(
            padding: r.symmetricPadding(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isUser
                  ? AppColors.userBubble
                  : (isDark ? AppColors.darkCard : AppColors.aiBubbleLight),
              borderRadius: BorderRadius.circular(r.r(16)),
            ),
            child: isUser
                ? Text(
                    message.text,
                    style: TextStyle(fontSize: r.sp(14), color: textColor),
                  )
                : MarkdownBody(
                    data: message.text,
                    selectable: true,
                    styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context))
                        .copyWith(
                          p: TextStyle(
                            fontSize: r.sp(14),
                            color: textColor,
                            height: 1.4,
                          ),
                          listBullet: TextStyle(
                            fontSize: r.sp(14),
                            color: textColor,
                          ),
                        ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildThinking(bool isDark, Responsive r) {
    return Padding(
      padding: r.symmetricPadding(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: r.w(16),
            height: r.w(16),
            child: const CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: r.w(10)),
          Text(
            'Thinking...',
            style: TextStyle(
              fontSize: r.sp(13),
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInput(bool isDark, Responsive r) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: r.symmetricPadding(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: _ask,
                decoration: InputDecoration(
                  hintText: 'Ask about this job...',
                  isDense: true,
                  filled: true,
                  fillColor: isDark ? AppColors.darkCard : Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(r.r(24)),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: r.symmetricPadding(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            SizedBox(width: r.w(8)),
            IconButton.filled(
              onPressed: _isAnswering ? null : () => _ask(_controller.text),
              icon: const Icon(Icons.send),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
