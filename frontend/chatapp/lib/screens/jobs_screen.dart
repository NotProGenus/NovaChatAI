import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/job_model.dart';
import '../services/job_service.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';
import '../widgets/job_card.dart';
import 'job_detail_screen.dart';

class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key});

  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  final JobService _jobService = JobService();

  final TextEditingController _whatController = TextEditingController();
  final TextEditingController _whereController = TextEditingController();

  ResumeInfo? _resume;
  bool _isLoadingResume = true;
  bool _isUploadingResume = false;

  final List<Job> _jobs = [];
  bool _isSearching = false;
  bool _isLoadingMore = false;
  bool _hasSearched = false;
  bool _matched = false;
  String? _error;
  String _query = '';
  int _page = 1;
  int _total = 0;

  bool get _hasMore => _jobs.length < _total && _page < 20;

  @override
  void initState() {
    super.initState();
    _loadResume();
  }

  @override
  void dispose() {
    _whatController.dispose();
    _whereController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // LOAD SAVED RESUME, THEN SHOW MATCHED JOBS
  Future<void> _loadResume() async {
    try {
      final resume = await _jobService.getResume();

      if (!mounted) return;

      setState(() {
        _resume = resume;
        _isLoadingResume = false;
      });

      if (resume != null) {
        _search();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingResume = false;
      });

      _showMessage(JobService.errorMessage(e));
    }
  }

  // UPLOAD OR REPLACE RESUME
  Future<void> _pickResume() async {
    if (_isUploadingResume) return;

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
        _isUploadingResume = true;
      });

      final resume = await _jobService.uploadResume(
        filename: file.name,
        bytes: bytes,
      );

      if (!mounted) return;

      setState(() {
        _resume = resume;
      });

      _whatController.clear();
      _search();
    } catch (e) {
      _showMessage(JobService.errorMessage(e));
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingResume = false;
        });
      }
    }
  }

  // REMOVE RESUME
  Future<void> _removeResume() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove resume?'),
        content: const Text(
          'Jobs will no longer be matched to your profile.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _jobService.deleteResume();

      if (!mounted) return;

      setState(() {
        _resume = null;
        _jobs.clear();
        _hasSearched = false;
        _matched = false;
        _error = null;
      });
    } catch (e) {
      _showMessage(JobService.errorMessage(e));
    }
  }

  // SEARCH JOBS (first page)
  Future<void> _search() async {
    FocusScope.of(context).unfocus();

    if (_whatController.text.trim().isEmpty && _resume == null) {
      _showMessage('Enter a job title, or upload your resume.');
      return;
    }

    setState(() {
      _isSearching = true;
      _hasSearched = true;
      _error = null;
      _jobs.clear();
      _page = 1;
      _total = 0;
    });

    try {
      final result = await _jobService.searchJobs(
        what: _whatController.text.trim(),
        where: _whereController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _jobs.addAll(result.jobs);
        _total = result.total;
        _query = result.query;
        _matched = result.matched;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = JobService.errorMessage(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  // LOAD NEXT PAGE
  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final result = await _jobService.searchJobs(
        what: _whatController.text.trim(),
        where: _whereController.text.trim(),
        page: _page + 1,
      );

      if (!mounted) return;

      final seen = _jobs.map((j) => j.id).toSet();

      setState(() {
        _page = result.page;
        _jobs.addAll(result.jobs.where((j) => !seen.contains(j.id)));

        // Stop paging if the service returns nothing new
        if (result.jobs.isEmpty) _total = _jobs.length;
      });
    } catch (e) {
      _showMessage(JobService.errorMessage(e));
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  void _openJob(Job job) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            JobDetailScreen(job: job, hasResume: _resume != null),
      ),
    );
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
          'Jobs',
          style: TextStyle(
            fontSize: r.sp(20),
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.darkText : AppColors.lightText,
          ),
        ),
      ),
      body: _isLoadingResume
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _search,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: r.padding(bottom: 24),
                children: [
                  _buildResumeCard(isDark, r),
                  _buildSearchBar(isDark, r),
                  ..._buildResults(isDark, r),
                ],
              ),
            ),
    );
  }

  Widget _buildResumeCard(bool isDark, Responsive r) {
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final secondaryColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    final resume = _resume;

    return Container(
      margin: r.padding(left: 16, top: 16, right: 16, bottom: 8),
      padding: r.symmetricPadding(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(r.r(16)),
        border: Border.all(
          color: AppColors.primaryBlue.withValues(alpha: 0.3),
        ),
      ),
      child: _isUploadingResume
          ? Row(
              children: [
                SizedBox(
                  width: r.w(20),
                  height: r.w(20),
                  child: const CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: r.w(12)),
                Expanded(
                  child: Text(
                    'Reading your resume...',
                    style: TextStyle(fontSize: r.sp(14), color: textColor),
                  ),
                ),
              ],
            )
          : resume == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      color: AppColors.primaryBlue,
                      size: r.icon(22),
                    ),
                    SizedBox(width: r.w(8)),
                    Text(
                      'Get jobs matched to you',
                      style: TextStyle(
                        fontSize: r.sp(16),
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: r.h(6)),
                Text(
                  'Upload your resume (PDF or TXT) and NovaChat will find '
                  'jobs that fit your skills and show your match score.',
                  style: TextStyle(
                    fontSize: r.sp(13),
                    color: secondaryColor,
                    height: 1.3,
                  ),
                ),
                SizedBox(height: r.h(12)),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _pickResume,
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Upload resume'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(r.r(12)),
                      ),
                    ),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      color: AppColors.primaryBlue,
                      size: r.icon(22),
                    ),
                    SizedBox(width: r.w(8)),
                    Expanded(
                      child: Text(
                        resume.filename,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: r.sp(15),
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_vert,
                        color: secondaryColor,
                        size: r.icon(20),
                      ),
                      onSelected: (value) {
                        if (value == 'replace') _pickResume();
                        if (value == 'remove') _removeResume();
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'replace',
                          child: Text('Replace resume'),
                        ),
                        PopupMenuItem(
                          value: 'remove',
                          child: Text('Remove resume'),
                        ),
                      ],
                    ),
                  ],
                ),
                if (resume.profile.headline.isNotEmpty)
                  Text(
                    resume.profile.headline,
                    style: TextStyle(
                      fontSize: r.sp(13),
                      color: secondaryColor,
                      height: 1.3,
                    ),
                  ),
                if (resume.profile.skills.isNotEmpty) ...[
                  SizedBox(height: r.h(10)),
                  Wrap(
                    spacing: r.w(6),
                    runSpacing: r.h(6),
                    children: resume.profile.skills
                        .take(8)
                        .map((skill) => _chip(skill, isDark, r))
                        .toList(),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _chip(String label, bool isDark, Responsive r) {
    return Container(
      padding: r.symmetricPadding(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.suggestionIconBgDark
            : AppColors.suggestionIconBg,
        borderRadius: BorderRadius.circular(r.r(12)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: r.sp(12),
          color: isDark ? AppColors.darkText : AppColors.primaryBlueDark,
        ),
      ),
    );
  }

  Widget _buildSearchBar(bool isDark, Responsive r) {
    InputDecoration decoration(String hint, IconData icon) {
      return InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, size: r.icon(20)),
        isDense: true,
        filled: true,
        fillColor: isDark ? AppColors.darkCard : AppColors.lightSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r.r(12)),
          borderSide: BorderSide.none,
        ),
      );
    }

    return Padding(
      padding: r.symmetricPadding(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          TextField(
            controller: _whatController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: decoration(
              _resume != null
                  ? 'Job title (leave empty to use your resume)'
                  : 'Job title, e.g. Python developer',
              Icons.work_outline,
            ),
          ),
          SizedBox(height: r.h(8)),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _whereController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: decoration(
                    'Location (optional)',
                    Icons.location_on_outlined,
                  ),
                ),
              ),
              SizedBox(width: r.w(8)),
              SizedBox(
                height: r.h(46),
                child: ElevatedButton(
                  onPressed: _isSearching ? null : _search,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(r.r(12)),
                    ),
                  ),
                  child: const Text('Search'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildResults(bool isDark, Responsive r) {
    final secondaryColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    Widget message(IconData icon, String text) {
      return Padding(
        padding: r.symmetricPadding(horizontal: 32, vertical: 40),
        child: Column(
          children: [
            Icon(icon, size: r.icon(44), color: secondaryColor),
            SizedBox(height: r.h(12)),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: r.sp(14), color: secondaryColor),
            ),
          ],
        ),
      );
    }

    if (_isSearching) {
      return [
        Padding(
          padding: r.symmetricPadding(vertical: 40),
          child: Column(
            children: [
              const CircularProgressIndicator(),
              SizedBox(height: r.h(12)),
              Text(
                _resume != null
                    ? 'Finding jobs and matching them to your resume...'
                    : 'Finding jobs...',
                style: TextStyle(fontSize: r.sp(14), color: secondaryColor),
              ),
            ],
          ),
        ),
      ];
    }

    if (_error != null) {
      return [message(Icons.error_outline, _error!)];
    }

    if (!_hasSearched) {
      return [
        message(
          Icons.travel_explore,
          'Search for jobs by title and location, or upload your resume '
          'to see jobs that match you.',
        ),
      ];
    }

    if (_jobs.isEmpty) {
      return [
        message(
          Icons.search_off,
          'No jobs found. Try a different title or location.',
        ),
      ];
    }

    return [
      Padding(
        padding: r.padding(left: 20, top: 8, right: 20, bottom: 4),
        child: Text(
          _matched
              ? '$_total jobs for "$_query" · sorted by match'
              : '$_total jobs for "$_query"',
          style: TextStyle(fontSize: r.sp(13), color: secondaryColor),
        ),
      ),
      ..._jobs.map((job) => JobCard(job: job, onTap: () => _openJob(job))),
      if (_hasMore)
        Padding(
          padding: r.symmetricPadding(horizontal: 16, vertical: 8),
          child: Center(
            child: _isLoadingMore
                ? const CircularProgressIndicator()
                : TextButton(
                    onPressed: _loadMore,
                    child: const Text('Load more jobs'),
                  ),
          ),
        ),
    ];
  }
}
