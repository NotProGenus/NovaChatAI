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

  final List<JobListing> _jobs = [];
  List<JobSearchLink> _links = [];
  bool _liveResults = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _nextCursor;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    setState(() {
      if (more) {
        _loadingMore = true;
      } else {
        _loading = true;
        _error = null;
      }
    });

    try {
      final result = await _careerService.searchJobs(
        query: widget.query,
        location: widget.location,
        cursor: more ? _nextCursor : null,
      );
      if (!mounted) return;

      setState(() {
        if (!more) _jobs.clear();
        final seen = _jobs.map((j) => j.id).toSet();
        _jobs.addAll(result.jobs.where((j) => seen.add(j.id)));
        _links = result.searchLinks;
        _liveResults = result.liveResults;
        _nextCursor = result.nextCursor;
        _hasMore = result.liveResults && _nextCursor != null;
      });
    } catch (e) {
      if (!mounted) return;
      if (more) {
        AppToast.error(context, e, title: 'Could not load more jobs');
      } else {
        setState(() => _error = e);
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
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
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: r.padding(left: 16, top: 8, right: 16, bottom: 32),
                children: [
                  Text(
                    widget.location.isEmpty
                        ? widget.query
                        : '${widget.query} · ${widget.location}',
                    style: TextStyle(
                      color: c.text,
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: r.h(12)),
                  if (_links.isNotEmpty) ...[
                    Text(
                      'Search on job boards',
                      style: TextStyle(color: c.subText, fontSize: r.sp(12.5)),
                    ),
                    SizedBox(height: r.h(8)),
                    Wrap(
                      spacing: r.w(8),
                      runSpacing: r.h(8),
                      children: [
                        for (final link in _links)
                          ActionChip(
                            avatar: Icon(
                              Icons.open_in_new_rounded,
                              size: r.icon(16),
                              color: AppColors.primaryBlue,
                            ),
                            label: Text(link.site),
                            backgroundColor: c.card,
                            side: BorderSide(color: c.border),
                            labelStyle: TextStyle(
                              color: c.text,
                              fontWeight: FontWeight.w600,
                              fontSize: r.sp(13),
                            ),
                            onPressed: () => _open(link.url),
                          ),
                      ],
                    ),
                    SizedBox(height: r.h(18)),
                  ],
                  if (_error != null)
                    _Message(
                      c: c,
                      icon: Icons.wifi_off_rounded,
                      text: 'Could not load jobs. Pull down to try again.',
                    )
                  else if (!_liveResults)
                    _Message(
                      c: c,
                      icon: Icons.info_outline_rounded,
                      text:
                          'Live job listings are not set up yet. Use the job board links above.',
                    )
                  else if (_jobs.isEmpty)
                    _Message(
                      c: c,
                      icon: Icons.search_off_rounded,
                      text:
                          'No openings found right now. Try the job boards above.',
                    )
                  else ...[
                    for (final job in _jobs)
                      Padding(
                        padding: EdgeInsets.only(bottom: r.h(10)),
                        child: _JobCard(
                          c: c,
                          job: job,
                          onTap: () => _open(job.applyLink),
                        ),
                      ),
                    if (_hasMore)
                      Center(
                        child: _loadingMore
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: CircularProgressIndicator(),
                              )
                            : TextButton(
                                onPressed: () => _load(more: true),
                                child: const Text('Load more'),
                              ),
                      ),
                  ],
                ],
              ),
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

class _JobCard extends StatelessWidget {
  final CareerPalette c;
  final JobListing job;
  final VoidCallback onTap;

  const _JobCard({required this.c, required this.job, required this.onTap});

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
              _Logo(c: c, url: job.companyLogo),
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

class _Logo extends StatelessWidget {
  final CareerPalette c;
  final String? url;

  const _Logo({required this.c, required this.url});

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
