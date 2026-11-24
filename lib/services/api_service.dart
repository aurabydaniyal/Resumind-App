import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/analysis_model.dart';
import '../models/resume_model.dart';
import '../models/user_model.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;
  final String? code;
  final String? limitType;
  final WeeklyQuota? quota;

  const ApiException({
    required this.message,
    required this.statusCode,
    this.code,
    this.limitType,
    this.quota,
  });

  bool get isWeeklyLimitReached =>
      statusCode == 429 || code == 'WEEKLY_LIMIT_REACHED';

  bool get isNetworkError => statusCode == 0 || statusCode == 408;

  @override
  String toString() => message;
}

class ApiService {
  static const String baseUrl = 'https://resumind-iota-eight.vercel.app/api/v1';
  static const String tokenStorageKey = 'resumind_token';
  static const Duration _timeout = Duration(seconds: 60);

  final http.Client _client;
  String? _token;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<String?> getToken() async {
    if (_token != null && _token!.isNotEmpty) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(tokenStorageKey);
    return _token;
  }

  Future<void> setToken(String? token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    if (token == null || token.isEmpty) {
      await prefs.remove(tokenStorageKey);
    } else {
      await prefs.setString(tokenStorageKey, token);
    }
  }

  Future<Map<String, String>> _headers({bool includeAuth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (includeAuth) {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<http.Response> _sendHttp(
    String method,
    Uri uri,
    Map<String, String> headers,
    Map<String, dynamic>? body,
  ) {
    final encodedBody = body != null ? jsonEncode(body) : null;
    switch (method) {
      case 'GET':
        return _client.get(uri, headers: headers).timeout(_timeout);
      case 'POST':
        return _client
            .post(uri, headers: headers, body: encodedBody)
            .timeout(_timeout);
      case 'PATCH':
        return _client
            .patch(uri, headers: headers, body: encodedBody)
            .timeout(_timeout);
      case 'DELETE':
        return _client.delete(uri, headers: headers).timeout(_timeout);
      default:
        throw const ApiException(
          message: 'Unsupported request method.',
          statusCode: 400,
        );
    }
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool includeAuth = true,
    bool allowTransientRetry = false,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = await _headers(includeAuth: includeAuth);

    final maxAttempts = allowTransientRetry ? 2 : 1;
    http.Response? response;

    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final res = await _sendHttp(method, uri, headers, body);
        // Retry once on transient gateway errors (e.g. cold start 502/503/504)
        if (attempt < maxAttempts &&
            (res.statusCode == 502 ||
                res.statusCode == 503 ||
                res.statusCode == 504)) {
          await Future<void>.delayed(const Duration(milliseconds: 700));
          continue;
        }
        response = res;
        break;
      } on TimeoutException {
        if (attempt < maxAttempts) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          continue;
        }
        throw const ApiException(
          message: 'The request timed out. Please try again in a moment.',
          statusCode: 408,
        );
      } on http.ClientException {
        if (!kIsWeb && attempt < maxAttempts) {
          await Future<void>.delayed(const Duration(milliseconds: 700));
          continue;
        }
        if (kIsWeb) {
          throw const ApiException(
            message:
                'Browser security blocked this localhost request. Please run Resumind AI on an Android emulator/device or Windows desktop to connect directly.',
            statusCode: 0,
            code: 'WEB_CORS_BLOCKED',
          );
        }
        throw const ApiException(
          message:
              'Unable to reach Resumind servers. Please check your internet connection and try again.',
          statusCode: 0,
          code: 'NETWORK_UNREACHABLE',
        );
      } catch (e) {
        if (e is ApiException) rethrow;
        if (!kIsWeb && attempt < maxAttempts) {
          await Future<void>.delayed(const Duration(milliseconds: 700));
          continue;
        }
        throw ApiException(
          message: kIsWeb
              ? 'Browser security blocked this localhost request. Please run Resumind AI on an Android device or Windows desktop.'
              : 'Unable to reach Resumind servers. Please check your internet connection and try again.',
          statusCode: 0,
        );
      }
    }

    if (response == null) {
      throw const ApiException(
        message: 'Unable to reach Resumind servers. Please try again.',
        statusCode: 0,
      );
    }

    Map<String, dynamic> decoded = {};
    if (response.body.isNotEmpty) {
      try {
        final parsed = jsonDecode(response.body);
        if (parsed is Map<String, dynamic>) {
          decoded = parsed;
        }
      } catch (_) {
        decoded = {};
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final rawError = (decoded['error'] ?? decoded['message'] ?? '').toString();
    final safeMessage = _sanitizeMessage(rawError, response.statusCode);
    final rawQuota = decoded['quota'] is Map<String, dynamic>
        ? WeeklyQuota.fromJson(decoded['quota'] as Map<String, dynamic>)
        : null;

    throw ApiException(
      message: safeMessage,
      statusCode: response.statusCode,
      code: decoded['code']?.toString(),
      limitType: decoded['limitType']?.toString(),
      quota: rawQuota,
    );
  }

  /// Ensures internal backend diagnostics (DB/provider strings) are never shown to users.
  String _sanitizeMessage(String message, int statusCode) {
    final lower = message.toLowerCase();
    final hasSensitive = lower.contains('mongodb') ||
        lower.contains('mongoose') ||
        lower.contains('groq') ||
        lower.contains('atlas') ||
        lower.contains('econnrefused') ||
        lower.contains('cors policy') ||
        lower.contains('stack');

    if (message.trim().isEmpty || hasSensitive) {
      if (statusCode == 401) {
        return 'Your session has expired. Please sign in again.';
      }
      if (statusCode == 429) {
        return 'You have reached your weekly usage limit. Please check your reset timer.';
      }
      if (statusCode >= 500) {
        return 'Service is temporarily busy. Please try again shortly.';
      }
      return 'Unable to complete your request. Please try again.';
    }
    return message;
  }

  // 3.1 Health Check
  Future<bool> checkHealth() async {
    try {
      final res = await _request(
        'GET',
        '/health',
        includeAuth: false,
        allowTransientRetry: true,
      );
      return res['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }

  // 3.2 Authentication
  Future<({UserModel user, String token})> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final res = await _request(
      'POST',
      '/auth/register',
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
      },
      includeAuth: false,
      allowTransientRetry: true,
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final token = (data['token'] ?? '').toString();
    final userJson = (data['user'] as Map<String, dynamic>?) ?? {};
    if (token.isEmpty) {
      throw const ApiException(
        message: 'Account could not be verified. Please try again.',
        statusCode: 500,
      );
    }
    await setToken(token);
    return (user: UserModel.fromJson(userJson), token: token);
  }

  Future<({UserModel user, String token})> login({
    required String email,
    required String password,
  }) async {
    final res = await _request(
      'POST',
      '/auth/login',
      body: {
        'email': email.trim(),
        'password': password,
      },
      includeAuth: false,
      allowTransientRetry: true,
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final token = (data['token'] ?? '').toString();
    final userJson = (data['user'] as Map<String, dynamic>?) ?? {};
    if (token.isEmpty) {
      throw const ApiException(
        message: 'Sign in could not be completed. Please try again.',
        statusCode: 500,
      );
    }
    await setToken(token);
    return (user: UserModel.fromJson(userJson), token: token);
  }

  Future<UserModel> getMe() async {
    final res = await _request('GET', '/auth/me', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final userJson = (data['user'] as Map<String, dynamic>?) ?? {};
    final quotaJson = data['quota'] as Map<String, dynamic>?;
    return UserModel.fromJson(userJson, quotaOverride: quotaJson);
  }

  // 3.3 Resumes CRUD
  Future<List<ResumeModel>> getResumes() async {
    final res = await _request('GET', '/resumes', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final list = data['resumes'];
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(ResumeModel.fromJson)
        .toList();
  }

  Future<ResumeModel> getResumeById(String id) async {
    final res = await _request('GET', '/resumes/$id', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final resumeJson = (data['resume'] as Map<String, dynamic>?) ?? {};
    return ResumeModel.fromJson(resumeJson);
  }

  Future<({ResumeModel resume, WeeklyQuota? quota})> createResume(
    ResumeModel resume,
  ) async {
    final res = await _request('POST', '/resumes', body: resume.toJson());
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final created = ResumeModel.fromJson(
      (data['resume'] as Map<String, dynamic>?) ?? {},
    );
    final quota = data['quota'] is Map<String, dynamic>
        ? WeeklyQuota.fromJson(data['quota'] as Map<String, dynamic>)
        : null;
    return (resume: created, quota: quota);
  }

  Future<ResumeModel> updateResume(String id, ResumeModel resume) async {
    final res = await _request('PATCH', '/resumes/$id', body: resume.toJson());
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    return ResumeModel.fromJson(
      (data['resume'] as Map<String, dynamic>?) ?? {},
    );
  }

  Future<void> deleteResume(String id) async {
    await _request('DELETE', '/resumes/$id');
  }

  // 3.4 AI Resume Analyzer & Coach
  Future<({AnalysisResult analysis, WeeklyQuota? quota})> analyzeResume({
    required String resumeText,
    required String targetRole,
    String jobDescription = '',
    String resumeTitle = '',
  }) async {
    final res = await _request(
      'POST',
      '/ai/analyze-resume',
      body: {
        'resumeText': resumeText,
        'targetRole': targetRole.trim(),
        'jobDescription': jobDescription.trim(),
        'resumeTitle': resumeTitle.trim().isEmpty
            ? 'Resume Analysis'
            : resumeTitle.trim(),
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final quota = data['quota'] is Map<String, dynamic>
        ? WeeklyQuota.fromJson(data['quota'] as Map<String, dynamic>)
        : null;
    final result = AnalysisResult.fromJson(
      data,
      fallbackId: data['analysisId']?.toString(),
      fallbackTitle: resumeTitle.trim().isEmpty
          ? 'Resume Evaluation'
          : resumeTitle.trim(),
      fallbackRole: targetRole.trim(),
    );
    return (analysis: result, quota: quota);
  }

  Future<AiImprovementProposal> improveResume({
    required ResumeModel resumeData,
    String targetJobDescription = '',
    String targetRole = '',
  }) async {
    final res = await _request(
      'POST',
      '/ai/improve-resume',
      body: {
        'resumeData': resumeData.toJson(),
        'targetJobDescription': targetJobDescription.trim(),
        'targetRole': targetRole.trim().isEmpty
            ? resumeData.targetRole
            : targetRole.trim(),
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final improvements =
        (data['improvements'] as Map<String, dynamic>?) ?? {};
    return AiImprovementProposal.fromJson(improvements);
  }

  // 3.5 Analyses History CRUD
  Future<List<AnalysisResult>> getAnalyses() async {
    final res = await _request('GET', '/analyses', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final list = data['analyses'];
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(AnalysisResult.fromJson)
        .toList();
  }

  Future<AnalysisResult> getAnalysisById(String id) async {
    final res =
        await _request('GET', '/analyses/$id', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final raw = (data['analysis'] as Map<String, dynamic>?) ?? data;
    return AnalysisResult.fromJson(raw, fallbackId: id);
  }

  Future<void> deleteAnalysis(String id) async {
    await _request('DELETE', '/analyses/$id');
  }
}
