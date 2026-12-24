List<String> _strings(dynamic value) =>
    (value as List? ?? []).map((e) => e.toString()).toList();

class CareerAnalysis {
  final int atsScore;
  final String atsSummary;
  final List<String> strengths;
  final List<String> tips;
  final List<String> missingKeywords;
  final List<String> interviewQuestions;
  final String improvedResume;
  final String jobSearchQuery;

  const CareerAnalysis({
    required this.atsScore,
    required this.atsSummary,
    required this.strengths,
    required this.tips,
    required this.missingKeywords,
    required this.interviewQuestions,
    required this.improvedResume,
    required this.jobSearchQuery,
  });

  factory CareerAnalysis.fromJson(Map<String, dynamic> json) {
    return CareerAnalysis(
      atsScore: ((json['ats_score'] as num?) ?? 0).round().clamp(0, 100),
      atsSummary: json['ats_summary']?.toString() ?? '',
      strengths: _strings(json['strengths']),
      tips: _strings(json['tips']),
      missingKeywords: _strings(json['missing_keywords']),
      interviewQuestions: _strings(json['interview_questions']),
      improvedResume: json['improved_resume']?.toString() ?? '',
      jobSearchQuery: json['job_search_query']?.toString() ?? '',
    );
  }
}

class JobListing {
  final String id;
  final String title;
  final String? company;
  final String? companyLogo;
  final String? location;
  final String? employmentType;
  final String? salary;
  final bool isRemote;
  final DateTime? postedAt;
  final String? publisher;
  final String applyLink;
  final String? description;

  const JobListing({
    required this.id,
    required this.title,
    required this.applyLink,
    this.company,
    this.companyLogo,
    this.location,
    this.employmentType,
    this.salary,
    this.isRemote = false,
    this.postedAt,
    this.publisher,
    this.description,
  });

  factory JobListing.fromJson(Map<String, dynamic> json) {
    return JobListing(
      id: json['id'].toString(),
      title: json['title'].toString(),
      applyLink: json['apply_link'].toString(),
      company: json['company'] as String?,
      companyLogo: json['company_logo'] as String?,
      location: json['location'] as String?,
      employmentType: json['employment_type'] as String?,
      salary: json['salary'] as String?,
      isRemote: json['is_remote'] == true,
      postedAt: DateTime.tryParse(json['posted_at']?.toString() ?? ''),
      publisher: json['publisher'] as String?,
      description: json['description'] as String?,
    );
  }
}

class JobSearchLink {
  final String site;
  final String url;

  const JobSearchLink({required this.site, required this.url});

  factory JobSearchLink.fromJson(Map<String, dynamic> json) =>
      JobSearchLink(site: json['site'].toString(), url: json['url'].toString());
}

class JobSearchResult {
  final List<JobListing> jobs;
  final List<JobSearchLink> searchLinks;
  final bool liveResults;
  final String? nextCursor;

  const JobSearchResult({
    required this.jobs,
    required this.searchLinks,
    required this.liveResults,
    this.nextCursor,
  });

  factory JobSearchResult.fromJson(Map<String, dynamic> json) {
    return JobSearchResult(
      jobs: (json['jobs'] as List? ?? [])
          .map((e) => JobListing.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      searchLinks: (json['search_links'] as List? ?? [])
          .map((e) => JobSearchLink.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      liveResults: json['live_results'] == true,
      nextCursor: json['next_cursor'] as String?,
    );
  }
}
