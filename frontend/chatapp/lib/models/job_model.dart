List<String> _stringList(dynamic value) {
  if (value is List) {
    return value.map((e) => e.toString()).toList();
  }
  return [];
}

double? _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return null;
}

class ResumeProfile {
  final String headline;
  final List<String> skills;
  final List<String> jobTitles;
  final double? experienceYears;
  final String? location;
  final String searchQuery;

  ResumeProfile({
    required this.headline,
    required this.skills,
    required this.jobTitles,
    required this.experienceYears,
    required this.location,
    required this.searchQuery,
  });

  factory ResumeProfile.fromJson(Map<String, dynamic> json) {
    return ResumeProfile(
      headline: json['headline']?.toString() ?? '',
      skills: _stringList(json['skills']),
      jobTitles: _stringList(json['job_titles']),
      experienceYears: _toDouble(json['experience_years']),
      location: json['location']?.toString(),
      searchQuery: json['search_query']?.toString() ?? '',
    );
  }
}

class ResumeInfo {
  final String filename;
  final ResumeProfile profile;

  ResumeInfo({required this.filename, required this.profile});

  factory ResumeInfo.fromJson(Map<String, dynamic> json) {
    return ResumeInfo(
      filename: json['filename']?.toString() ?? 'Resume',
      profile: ResumeProfile.fromJson(
        Map<String, dynamic>.from(json['profile'] ?? {}),
      ),
    );
  }
}

class Job {
  final String id;
  final String title;
  final String? company;
  final String? location;
  final String description;
  final String url;
  final double? salaryMin;
  final double? salaryMax;
  final DateTime? created;
  final String? contractTime;

  final int? matchScore;
  final String? matchReason;
  final List<String> matchedSkills;
  final List<String> missingSkills;

  Job({
    required this.id,
    required this.title,
    required this.company,
    required this.location,
    required this.description,
    required this.url,
    required this.salaryMin,
    required this.salaryMax,
    required this.created,
    required this.contractTime,
    required this.matchScore,
    required this.matchReason,
    required this.matchedSkills,
    required this.missingSkills,
  });

  factory Job.fromJson(Map<String, dynamic> json) {
    return Job(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled job',
      company: json['company']?.toString(),
      location: json['location']?.toString(),
      description: json['description']?.toString() ?? '',
      url: json['url']?.toString() ?? '',
      salaryMin: _toDouble(json['salary_min']),
      salaryMax: _toDouble(json['salary_max']),
      created: DateTime.tryParse(json['created']?.toString() ?? ''),
      contractTime: json['contract_time']?.toString(),
      matchScore: json['match_score'] is num
          ? (json['match_score'] as num).toInt()
          : null,
      matchReason: json['match_reason']?.toString(),
      matchedSkills: _stringList(json['matched_skills']),
      missingSkills: _stringList(json['missing_skills']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'company': company,
      'location': location,
      'description': description,
      'url': url,
      'salary_min': salaryMin,
      'salary_max': salaryMax,
      'created': created?.toIso8601String(),
      'contract_time': contractTime,
    };
  }
}

class JobSearchResult {
  final List<Job> jobs;
  final int total;
  final int page;
  final String query;
  final bool matched;

  JobSearchResult({
    required this.jobs,
    required this.total,
    required this.page,
    required this.query,
    required this.matched,
  });

  factory JobSearchResult.fromJson(Map<String, dynamic> json) {
    final List<dynamic> jobs = json['jobs'] ?? [];

    return JobSearchResult(
      jobs: jobs
          .map((e) => Job.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      total: (json['total'] as num?)?.toInt() ?? 0,
      page: (json['page'] as num?)?.toInt() ?? 1,
      query: json['query']?.toString() ?? '',
      matched: json['matched'] == true,
    );
  }
}
