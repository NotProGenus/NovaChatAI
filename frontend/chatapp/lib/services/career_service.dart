import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../models/career_model.dart';
import 'api_service.dart';

class CareerService {
  final ApiService _apiService = ApiService();

  // ATS SCORE, TIPS, INTERVIEW QUESTIONS AND IMPROVED RESUME
  Future<CareerAnalysis> analyzeResume({
    required String filename,
    required Uint8List bytes,
    required String jobTitle,
    String? location,
  }) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: filename),
      'job_title': jobTitle,
      if (location != null && location.isNotEmpty) 'location': location,
    });

    final response = await _apiService.dio.post(
      '/career/analyze',
      data: formData,
      options: Options(
        contentType: 'multipart/form-data',
        receiveTimeout: const Duration(minutes: 3),
        sendTimeout: const Duration(minutes: 2),
      ),
    );

    return CareerAnalysis.fromJson(Map<String, dynamic>.from(response.data));
  }

  // IMPROVED RESUME AS A PDF OR WORD FILE
  Future<Uint8List> exportResume({
    required String markdown,
    required String format, // 'pdf' or 'docx'
    String title = 'Resume',
  }) async {
    final response = await _apiService.dio.post<List<int>>(
      '/career/resume/export',
      data: {'markdown': markdown, 'format': format, 'title': title},
      options: Options(responseType: ResponseType.bytes),
    );

    return Uint8List.fromList(response.data ?? const []);
  }

  // FRESH INTERVIEW QUESTIONS THAT SKIP THE ONES ALREADY SHOWN
  Future<List<String>> moreInterviewQuestions({
    required String jobTitle,
    required String resume,
    List<String> exclude = const [],
    int count = 5,
  }) async {
    final response = await _apiService.dio.post(
      '/career/interview-questions',
      data: {
        'job_title': jobTitle,
        'resume': resume,
        'exclude': exclude,
        'count': count,
      },
      options: Options(receiveTimeout: const Duration(minutes: 2)),
    );

    final data = Map<String, dynamic>.from(response.data);
    return (data['questions'] as List? ?? [])
        .map((e) => e.toString())
        .where((q) => q.trim().isNotEmpty)
        .toList();
  }

  // JOB MATCHES
  Future<JobSearchResult> searchJobs({
    required String query,
    String? location,
    String? cursor,
  }) async {
    final response = await _apiService.dio.post(
      '/career/jobs',
      data: {
        'query': query,
        if (location != null && location.isNotEmpty) 'location': location,
        'cursor': ?cursor,
      },
    );

    return JobSearchResult.fromJson(Map<String, dynamic>.from(response.data));
  }
}
