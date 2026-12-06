import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../models/chat_model.dart';
import '../models/job_model.dart';
import 'api_service.dart';

class JobService {
  final ApiService _apiService = ApiService();

  // Turn an API error into a message that can be shown to the user.
  static String errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map && data['detail'] is String) {
        return data['detail'] as String;
      }

      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return 'The server took too long to respond. Please try again.';
      }

      return 'Network error. Please check your connection.';
    }

    return 'Something went wrong. Please try again.';
  }

  // GET SAVED RESUME (null if none uploaded)
  Future<ResumeInfo?> getResume() async {
    try {
      final response = await _apiService.dio.get('/jobs/resume');
      return ResumeInfo.fromJson(Map<String, dynamic>.from(response.data));
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  // UPLOAD OR REPLACE RESUME
  Future<ResumeInfo> uploadResume({
    required String filename,
    required Uint8List bytes,
  }) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: filename),
    });

    final response = await _apiService.dio.post(
      '/jobs/resume',
      data: formData,
      options: Options(
        contentType: 'multipart/form-data',
        receiveTimeout: const Duration(minutes: 2),
        sendTimeout: const Duration(minutes: 1),
      ),
    );

    return ResumeInfo.fromJson(Map<String, dynamic>.from(response.data));
  }

  // DELETE RESUME
  Future<void> deleteResume() async {
    await _apiService.dio.delete('/jobs/resume');
  }

  // SEARCH JOBS (matched against the resume when one is uploaded)
  Future<JobSearchResult> searchJobs({
    String what = '',
    String where = '',
    int page = 1,
  }) async {
    final response = await _apiService.dio.get(
      '/jobs/search',
      queryParameters: {'what': what, 'where': where, 'page': page},
    );

    return JobSearchResult.fromJson(Map<String, dynamic>.from(response.data));
  }

  // ASK A QUESTION ABOUT A JOB
  Future<String> askAboutJob({
    required Job job,
    required String question,
    List<ChatMessage> history = const [],
  }) async {
    final recent = history.length > 6
        ? history.sublist(history.length - 6)
        : history;

    final response = await _apiService.dio.post(
      '/jobs/ask',
      data: {
        'job': job.toJson(),
        'question': question,
        'history': recent
            .map(
              (m) => {
                'role': m.isUser ? 'user' : 'assistant',
                'content': m.text.length > 2000
                    ? m.text.substring(0, 2000)
                    : m.text,
              },
            )
            .toList(),
      },
    );

    return response.data['answer']?.toString() ?? '';
  }
}
