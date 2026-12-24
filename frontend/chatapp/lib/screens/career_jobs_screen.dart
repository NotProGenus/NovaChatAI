import 'dart:math';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/career_model.dart';
import '../services/career_service.dart';
import '../utils/app_toast.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';
import 'career_results_screen.dart';

class CareerJobsScreen extends StatefulWidget {
  final String query;
  final String location;

  const CareerJobsScreen({super.key, required this.query, this.location = ''});

  @override
  State<CareerJobsScreen> createState() => _CareerJobsScreenState();
}

class _CareerJobsScreenState extends State<CareerJobsScreen> {
  final _careerService = CareerService();
  final _random = Random();

  final List<JobListing> _jobs = [];
  List<JobSearchLink> _links = [];
  bool _liveResults = true;
  bool _loading = true;
  bool _refreshing = false;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _nextCursor;
  Object? _error;

  // Bumped on every new set so the list animates in again.
  int _setNumber = 0;

  // Jobs already shown on this screen, so a refresh shows new ones first.
  // The same posting can come back under another id, so title + company
  // is used as well.
  final Set<String> _seen = {};

  static String _key(JobListing job) =>
      '${job.title.trim().toLowerCase()}|${(job.company ?? '').trim().toLowerCase()}';

  bool get _busy => _loading || _refreshing || _loadingMore;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// First page of results.
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await _careerService.searchJobs(
        query: widget.query,
        location: widget.location,
      );
      if (!mounted) return;
      _apply(result, replace: true);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// A different set of openings: the next page of results, or the first
  /// page again (in a new order) once every page has been shown.
  Future<void> _refresh() async {
    if (_busy) return;

    if (_error != null || _jobs.isEmpty) return _load();

    setState(() => _refreshing = true);

    try {
      var result = await _careerService.searchJobs(
        query: widget.query,
        location: widget.location,
        cursor: _nextCursor,
      );

      if (_nextCursor != null && result.jobs.isEmpty) {
        result = await _careerService.searchJobs(
          query: widget.query,
          location: widget.location,
        );
      }

      if (!mounted) return;
      _apply(result, replace: true);
    } catch (e) {
      if (mounted) AppToast.error(context, e, title: 'Could not refresh jobs');
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _loadMore() async {
    if (_busy || _nextCursor == null) return;

    setState(() => _loadingMore = true);

    try {
      final result = await _careerService.searchJobs(
        query: widget.query,
        location: widget.location,
        cursor: _nextCursor,
      );
      if (!mounted) return;
      _apply(result, replace: false);
    } catch (e) {
      if (mounted) {
        AppToast.error(context, e, title: 'Could not load more jobs');
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _apply(JobSearchResult result, {required bool replace}) {
    // Drop duplicates inside the batch itself.
    final batchKeys = <String>{};
    final batch = result.jobs.where((j) => batchKeys.add(_key(j))).toList();

    setState(() {
      if (replace) {
        // Prefer openings not shown yet; fall back to the whole batch.
        final unseen = batch.where((j) => !_seen.contains(_key(j))).toList();
        _jobs
          ..clear()
          ..addAll((unseen.isNotEmpty ? unseen : batch)..shuffle(_random));
        _setNumber++;
      } else {
        final onScreen = _jobs.map(_key).toSet();
        _jobs.addAll(batch.where((j) => onScreen.add(_key(j))));
      }
      _seen.addAll(_jobs.map(_key));
      _links = result.searchLinks;
      _liveResults = result.liveResults;
      _nextCursor = result.nextCursor;
      _hasMore = result.liveResults && _nextCursor != null;
    });
  }

  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    final opened =
        uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      AppToast.show(
        context,
        'Could not open the link.',
        type: ToastType.error,
        title: 'Link failed',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final r = Responsive.of(context);
    final c = CareerPalette(isDark);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(
          'Job Matches',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: r.sp(18)),
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: r.w(4)),
            child: IconButton(
              tooltip: 'Show new jobs',
              onPressed: _busy ? null : _refresh,
              icon: _loading || _refreshing
                  ? SizedBox(
                      width: r.icon(20),
                      height: r.icon(20),
                      child: const CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Icons.refresh_rounded,
                      color: AppColors.primaryBlue,
                      size: r.icon(24),
                    ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: r.padding(left: 16, top: 8, right: 16, bottom: 32),
          children: [
            _JobsHeader(
              query: widget.query,
              location: widget.location,
              count: _loading ? null : _jobs.length,
              live: _liveResults,
            ),
            SizedBox(height: r.h(12)),
            if (_links.isNotEmpty) ...[
              _BoardsCard(c: c, links: _links, onOpen: _open),
              SizedBox(height: r.h(16)),
            ],
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: KeyedSubtree(
                key: ValueKey(
                  _loading || _refreshing ? 'loading' : 'set-$_setNumber',
                ),
                child: _buildResults(c, r),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(CareerPalette c, Responsive r) {
    if (_loading || _refreshing) {
      return Column(
        children: [
          for (var i = 0; i < 4; i++)
            Padding(
              padding: EdgeInsets.only(bottom: r.h(10)),
              child: _JobSkeleton(c: c),
            ),
        ],
      );
    }

    if (_error != null) {
      return _Message(
        c: c,
        icon: Icons.wifi_off_rounded,
        text: 'Could not load jobs. Tap refresh or pull down to try again.',
      );
    }

    if (!_liveResults) {
      return _Message(
        c: c,
        icon: Icons.info_outline_rounded,
        text:
            'Live job listings are not set up yet. Use the job board links above.',
      );
    }

    if (_jobs.isEmpty) {
      return _Message(
        c: c,
        icon: Icons.search_off_rounded,
        text: 'No openings found right now. Try the job boards above.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final job in _jobs)
          Padding(
            padding: EdgeInsets.only(bottom: r.h(10)),
            child: JobCard(c: c, job: job, onTap: () => _open(job.applyLink)),
          ),
        if (_hasMore)
          Center(
            child: _loadingMore
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  )
                : OutlinedButton.icon(
                    onPressed: _loadMore,
                    icon: Icon(Icons.expand_more_rounded, size: r.icon(18)),
                    label: const Text('Load more'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: c.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(r.r(12)),
                      ),
                    ),
                  ),
          ),
      ],
    );
  }
}

/// Gradient header in the same style as the Career Hub screen.
class _JobsHeader extends StatelessWidget {
  final String query;
  final String location;
  final int? count;
  final bool live;

  const _JobsHeader({
    required this.query,
    required this.location,
    required this.count,
    required this.live,
  });

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final details = [
      location.isEmpty ? 'Anywhere' : location,
      if (count != null && live) '$count openings',
    ].join(' · ');

    return Container(
      padding: r.padding(left: 18, top: 18, right: 18, bottom: 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryBlue, AppColors.gradientPurple],
        ),
        borderRadius: BorderRadius.circular(r.r(20)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  query,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: r.sp(19),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: r.h(6)),
                Text(
                  details,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: r.sp(13),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: r.w(12)),
          Container(
            padding: EdgeInsets.all(r.w(12)),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.travel_explore_rounded,
              color: Colors.white,
              size: r.icon(28),
            ),
          ),
        ],
      ),
    );
  }
}

class _BoardsCard extends StatelessWidget {
  final CareerPalette c;
  final List<JobSearchLink> links;
  final void Function(String url) onOpen;

  const _BoardsCard({
    required this.c,
    required this.links,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    return Container(
      padding: r.symmetricPadding(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(r.r(16)),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(r.w(6)),
                decoration: BoxDecoration(
                  color: c.iconBg,
                  borderRadius: BorderRadius.circular(r.r(8)),
                ),
                child: Icon(
                  Icons.open_in_new_rounded,
                  color: AppColors.primaryBlue,
                  size: r.icon(18),
                ),
              ),
              SizedBox(width: r.w(10)),
              Text(
                'Search on job boards',
                style: TextStyle(
                  color: c.text,
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: r.h(12)),
          Wrap(
            spacing: r.w(8),
            runSpacing: r.h(8),
            children: [
              for (final link in links)
                ActionChip(
                  label: Text(link.site),
                  backgroundColor: c.fieldFill,
                  side: BorderSide(color: c.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(r.r(10)),
                  ),
                  labelStyle: TextStyle(
                    color: c.text,
                    fontWeight: FontWeight.w600,
                    fontSize: r.sp(13),
                  ),
                  onPressed: () => onOpen(link.url),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _JobSkeleton extends StatelessWidget {
  final CareerPalette c;

  const _JobSkeleton({required this.c});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);

    Widget bar(double widthFactor, double height) => FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: c.fieldFill,
          borderRadius: BorderRadius.circular(r.r(6)),
        ),
      ),
    );

    return Container(
      padding: r.symmetricPadding(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(r.r(16)),
        border: Border.all(color: c.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: r.w(42),
            height: r.w(42),
            decoration: BoxDecoration(
              color: c.fieldFill,
              borderRadius: BorderRadius.circular(r.r(10)),
            ),
          ),
          SizedBox(width: r.w(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(0.85, r.h(14)),
                SizedBox(height: r.h(8)),
                bar(0.6, r.h(11)),
                SizedBox(height: r.h(8)),
                bar(0.45, r.h(11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final CareerPalette c;
  final IconData icon;
  final String text;

  const _Message({required this.c, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    return Container(
      padding: r.symmetricPadding(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(r.r(16)),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: c.subText, size: r.icon(22)),
          SizedBox(width: r.w(12)),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: c.subText, fontSize: r.sp(13)),
            ),
          ),
        ],
      ),
    );
  }
}

class JobCard extends StatelessWidget {
  final CareerPalette c;
  final JobListing job;
  final VoidCallback onTap;

  const JobCard({
    super.key,
    required this.c,
    required this.job,
    required this.onTap,
  });

  String? get _posted {
    final date = job.postedAt;
    if (date == null) return null;
    final days = DateTime.now().toUtc().difference(date).inDays;
    if (days <= 0) return 'Today';
    if (days == 1) return '1 day ago';
    return '$days days ago';
  }

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final radius = BorderRadius.circular(r.r(16));
    final meta = [
      if (job.isRemote) 'Remote',
      if (job.employmentType != null) _titleCase(job.employmentType!),
      ?job.salary,
      ?_posted,
    ];

    return Material(
      color: c.card,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: r.symmetricPadding(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: c.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              JobLogo(c: c, url: job.companyLogo),
              SizedBox(width: r.w(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: c.text,
                        fontSize: r.sp(14.5),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: r.h(2)),
                    Text(
                      [
                        job.company,
                        job.location,
                      ].whereType<String>().join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: c.subText, fontSize: r.sp(12.5)),
                    ),
                    if (meta.isNotEmpty) ...[
                      SizedBox(height: r.h(6)),
                      Text(
                        meta.join(' · '),
                        style: TextStyle(
                          color: AppColors.primaryBlue,
                          fontSize: r.sp(11.5),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    if (job.publisher != null) ...[
                      SizedBox(height: r.h(4)),
                      Text(
                        'via ${job.publisher}',
                        style: TextStyle(color: c.subText, fontSize: r.sp(11)),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.open_in_new_rounded,
                color: c.subText,
                size: r.icon(18),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _titleCase(String value) => value
      .toLowerCase()
      .split(RegExp(r'[_\s]+'))
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');
}

class JobLogo extends StatelessWidget {
  final CareerPalette c;
  final String? url;

  const JobLogo({super.key, required this.c, required this.url});

  @override
  Widget build(BuildContext context) {
    final r = Responsive.of(context);
    final size = r.w(42);
    final fallback = Icon(
      Icons.business_rounded,
      color: AppColors.primaryBlue,
      size: r.icon(22),
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.iconBg,
        borderRadius: BorderRadius.circular(r.r(10)),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null
          ? fallback
          : Image.network(
              url!,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}
