import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/analysis_model.dart';
import '../models/cover_letter_model.dart';
import '../models/job_model.dart';
import '../models/resume_model.dart';
import '../models/resume_version_model.dart';
import '../models/saas_models.dart';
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
  static const String _defaultBaseUrl =
      'https://resumind-iota-eight.vercel.app/api/v1';
  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: _defaultBaseUrl,
  );
  static const String tokenStorageKey = 'resumind_token';
  static const Duration _timeout = Duration(seconds: 60);

  static String get baseUrl => normalizeBaseUrl(_configuredBaseUrl);

  /// Strips trailing slashes and guarantees the URL always ends in `/api/v1`.
  static String normalizeBaseUrl(String raw) {
    var clean = raw.trim();
    if (clean.isEmpty) clean = _defaultBaseUrl;
    clean = clean.replaceAll(RegExp(r'/+$'), '');
    if (!clean.endsWith('/api/v1')) {
      clean = '$clean/api/v1';
    }
    return clean;
  }

  final http.Client _client;
  final FlutterSecureStorage _secureStorage;
  String? _token;

  ApiService({
    http.Client? client,
    FlutterSecureStorage? secureStorage,
  })  : _client = client ?? http.Client(),
        _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  Future<String?> getToken() async {
    if (_token != null && _token!.isNotEmpty) return _token;
    try {
      final secure = await _secureStorage.read(key: tokenStorageKey);
      if (secure != null && secure.isNotEmpty) {
        _token = secure;
        return _token;
      }
    } catch (_) {
      // Fallback safely to SharedPreferences if Keystore/channel unavailable (e.g., tests or OEM quirk).
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final legacy = prefs.getString(tokenStorageKey);
      if (legacy != null && legacy.isNotEmpty) {
        _token = legacy;
        try {
          await _secureStorage.write(key: tokenStorageKey, value: legacy);
          await prefs.remove(tokenStorageKey);
        } catch (_) {}
      }
    } catch (_) {}
    return _token;
  }

  Future<void> setToken(String? token) async {
    _token = token;
    try {
      if (token == null || token.isEmpty) {
        await _secureStorage.delete(key: tokenStorageKey);
      } else {
        await _secureStorage.write(key: tokenStorageKey, value: token);
      }
    } catch (_) {}

    try {
      final prefs = await SharedPreferences.getInstance();
      if (token == null || token.isEmpty) {
        await prefs.remove(tokenStorageKey);
      } else {
        await prefs.setString(tokenStorageKey, token);
      }
    } catch (_) {}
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
        return _client
            .delete(uri, headers: headers, body: encodedBody)
            .timeout(_timeout);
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
                'Browser security blocked this request. Please run Resumind AI on an Android device or desktop.',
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
              ? 'Browser security blocked this request. Please run Resumind AI on an Android device or desktop.'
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
        lower.contains('stack') ||
        lower.contains('jwt malformed') ||
        lower.contains('cast to objectid');

    if (message.trim().isEmpty || hasSensitive) {
      if (statusCode == 401) {
        return 'Your session has expired. Please sign in again.';
      }
      if (statusCode == 403) {
        return 'You do not have permission to perform this action.';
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

  // ===========================================================================
  // A. Health & Authentication
  // ===========================================================================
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
    final quotaJson = data['quota'] as Map<String, dynamic>?;
    if (token.isEmpty) {
      throw const ApiException(
        message: 'Account could not be verified. Please try again.',
        statusCode: 500,
      );
    }
    await setToken(token);
    return (
      user: UserModel.fromJson(userJson, quotaOverride: quotaJson),
      token: token,
    );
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
    final quotaJson = data['quota'] as Map<String, dynamic>?;
    if (token.isEmpty) {
      throw const ApiException(
        message: 'Sign in could not be completed. Please try again.',
        statusCode: 500,
      );
    }
    await setToken(token);
    return (
      user: UserModel.fromJson(userJson, quotaOverride: quotaJson),
      token: token,
    );
  }

  Future<void> logout() async {
    try {
      await _request('POST', '/auth/logout', includeAuth: false);
    } catch (_) {
      // Local token clearance still proceeds cleanly.
    }
    await setToken(null);
  }

  Future<UserModel> getMe() async {
    final res = await _request('GET', '/auth/me', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final userJson = (data['user'] as Map<String, dynamic>?) ?? {};
    final quotaJson = data['quota'] as Map<String, dynamic>?;
    return UserModel.fromJson(userJson, quotaOverride: quotaJson);
  }

  Future<String> forgotPassword(String email) async {
    final res = await _request(
      'POST',
      '/auth/forgot-password',
      body: {'email': email.trim()},
      includeAuth: false,
    );
    return (res['message'] ??
            'If an account exists for this email, reset instructions have been sent.')
        .toString();
  }

  Future<String> resetPassword({
    required String token,
    required String password,
  }) async {
    final res = await _request(
      'POST',
      '/auth/reset-password',
      body: {'token': token.trim(), 'password': password},
      includeAuth: false,
    );
    return (res['message'] ?? 'Your password has been updated. Please sign in.')
        .toString();
  }

  Future<String> verifyEmail(String token) async {
    final res = await _request(
      'POST',
      '/auth/verify-email',
      body: {'token': token.trim()},
      includeAuth: false,
    );
    return (res['message'] ?? 'Email verified successfully.').toString();
  }

  // ===========================================================================
  // B. Resumes & Tailored Resume Versions
  // ===========================================================================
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
    final res =
        await _request('GET', '/resumes/$id', allowTransientRetry: true);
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

  Future<List<ResumeVersionModel>> getResumeVersions() async {
    final res =
        await _request('GET', '/resume-versions', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final list = data['versions'] ?? data['resumeVersions'];
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(ResumeVersionModel.fromJson)
        .toList();
  }

  Future<ResumeVersionModel> getResumeVersionById(String id) async {
    final res = await _request(
      'GET',
      '/resume-versions/$id',
      allowTransientRetry: true,
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final raw = (data['version'] as Map<String, dynamic>?) ?? data;
    return ResumeVersionModel.fromJson(raw);
  }

  Future<ResumeVersionModel> updateResumeVersion(
    String id, {
    String? approvalStatus,
    String? title,
    ResumeModel? tailoredData,
  }) async {
    final res = await _request(
      'PATCH',
      '/resume-versions/$id',
      body: {
        'approvalStatus': ?approvalStatus,
        'title': ?title,
        if (tailoredData != null) 'tailoredData': tailoredData.toJson(),
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final raw = (data['version'] as Map<String, dynamic>?) ?? data;
    return ResumeVersionModel.fromJson(raw);
  }

  Future<void> deleteResumeVersion(String id) async {
    await _request('DELETE', '/resume-versions/$id');
  }

  // ===========================================================================
  // C. AI Suite Endpoints
  // ===========================================================================
  Future<({AnalysisResult analysis, WeeklyQuota? quota})> analyzeResume({
    required String resumeText,
    required String targetRole,
    String jobDescription = '',
    String resumeTitle = '',
    String? resumeId,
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
        if (resumeId != null && resumeId.isNotEmpty) 'resumeId': resumeId,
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
    String focusSection = 'all',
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
        'focusSection': focusSection,
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final improvements =
        (data['improvements'] as Map<String, dynamic>?) ?? {};
    return AiImprovementProposal.fromJson(improvements);
  }

  Future<ResumeModel> parseResume(String resumeText) async {
    final res = await _request(
      'POST',
      '/ai/parse-resume',
      body: {'resumeText': resumeText.trim()},
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final parsed =
        (data['parsedResume'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return ResumeModel.fromJson(parsed);
  }

  Future<({CoverLetterModel coverLetter, WeeklyQuota? quota})>
      generateCoverLetter({
    String? resumeText,
    String? resumeId,
    ResumeModel? resumeData,
    required String targetRole,
    required String companyName,
    String hiringManager = 'Hiring Manager',
    String jobDescription = '',
    String tone = 'professional',
    String selectedTemplate = 'modern',
    String accentColor = '#2563eb',
    String? jobId,
  }) async {
    final res = await _request(
      'POST',
      '/ai/generate-cover-letter',
      body: {
        if (resumeText != null && resumeText.trim().isNotEmpty)
          'resumeText': resumeText.trim(),
        if (resumeId != null && resumeId.isNotEmpty) 'resumeId': resumeId,
        if (resumeData != null) 'resumeData': resumeData.toJson(),
        'targetRole': targetRole.trim(),
        'companyName': companyName.trim(),
        'hiringManager': hiringManager.trim().isEmpty
            ? 'Hiring Manager'
            : hiringManager.trim(),
        if (jobDescription.trim().isNotEmpty)
          'jobDescription': jobDescription.trim(),
        'tone': tone,
        'selectedTemplate': selectedTemplate,
        'accentColor': accentColor,
        if (jobId != null && jobId.isNotEmpty) 'jobId': jobId,
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final quota = data['quota'] is Map<String, dynamic>
        ? WeeklyQuota.fromJson(data['quota'] as Map<String, dynamic>)
        : null;
    final letterMap =
        (data['coverLetter'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return (
      coverLetter: CoverLetterModel.fromJson(letterMap),
      quota: quota,
    );
  }

  Future<JobMatchResult> matchJob({
    String? jobId,
    JobModel? jobData,
    String? resumeId,
    String? resumeText,
    ResumeModel? resumeData,
  }) async {
    final res = await _request(
      'POST',
      '/ai/match-job',
      body: {
        if (jobId != null && jobId.isNotEmpty) 'jobId': jobId,
        if (jobData != null) 'jobData': jobData.toJson(),
        if (resumeId != null && resumeId.isNotEmpty) 'resumeId': resumeId,
        if (resumeText != null && resumeText.trim().isNotEmpty)
          'resumeText': resumeText.trim(),
        if (resumeData != null) 'resumeData': resumeData.toJson(),
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final raw = (data['matchResult'] as Map<String, dynamic>?) ?? data;
    return JobMatchResult.fromJson(raw);
  }

  Future<ResumeVersionModel> tailorResumeForJob({
    required String resumeId,
    String? jobId,
    JobModel? jobData,
  }) async {
    final res = await _request(
      'POST',
      '/ai/tailor-resume',
      body: {
        'resumeId': resumeId,
        if (jobId != null && jobId.isNotEmpty) 'jobId': jobId,
        if (jobData != null) 'jobData': jobData.toJson(),
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final raw = (data['version'] as Map<String, dynamic>?) ?? data;
    return ResumeVersionModel.fromJson(raw);
  }

  // ===========================================================================
  // D. Analyses History CRUD
  // ===========================================================================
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

  // ===========================================================================
  // E. Cover Letters CRUD
  // ===========================================================================
  Future<List<CoverLetterModel>> getCoverLetters() async {
    final res =
        await _request('GET', '/cover-letters', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final list = data['coverLetters'];
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(CoverLetterModel.fromJson)
        .toList();
  }

  Future<CoverLetterModel> getCoverLetterById(String id) async {
    final res =
        await _request('GET', '/cover-letters/$id', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final raw = (data['coverLetter'] as Map<String, dynamic>?) ?? data;
    return CoverLetterModel.fromJson(raw);
  }

  Future<CoverLetterModel> createCoverLetter(CoverLetterModel letter) async {
    final res =
        await _request('POST', '/cover-letters', body: letter.toJson());
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final raw = (data['coverLetter'] as Map<String, dynamic>?) ?? data;
    return CoverLetterModel.fromJson(raw);
  }

  Future<CoverLetterModel> updateCoverLetter(
    String id,
    CoverLetterModel letter,
  ) async {
    final res = await _request(
      'PATCH',
      '/cover-letters/$id',
      body: letter.toJson(),
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final raw = (data['coverLetter'] as Map<String, dynamic>?) ?? data;
    return CoverLetterModel.fromJson(raw);
  }

  Future<void> deleteCoverLetter(String id) async {
    await _request('DELETE', '/cover-letters/$id');
  }

  // ===========================================================================
  // F. Live Job Discovery & Aggregation
  // ===========================================================================
  Future<
      ({
        List<JobModel> jobs,
        List<ProviderStatus> providerStatuses,
        int total,
        WeeklyQuota? quota,
      })> searchJobs({
    String query = '',
    String location = '',
    String workplaceType = 'all',
    String provider = 'all',
    int limit = 20,
  }) async {
    final res = await _request(
      'POST',
      '/jobs/search',
      body: {
        'query': query.trim(),
        'location': location.trim(),
        'workplaceType': workplaceType,
        'provider': provider,
        'limit': limit.clamp(1, 40),
      },
      allowTransientRetry: true,
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final jobsRaw = data['jobs'];
    final jobs = jobsRaw is List
        ? jobsRaw
            .whereType<Map<String, dynamic>>()
            .map(JobModel.fromJson)
            .toList()
        : <JobModel>[];

    final statusesRaw = data['providerStatuses'];
    final statuses = statusesRaw is List
        ? statusesRaw
            .whereType<Map<String, dynamic>>()
            .map(ProviderStatus.fromJson)
            .toList()
        : <ProviderStatus>[];

    final total = data['total'] is num
        ? (data['total'] as num).toInt()
        : jobs.length;

    final quota = data['quota'] is Map<String, dynamic>
        ? WeeklyQuota.fromJson(data['quota'] as Map<String, dynamic>)
        : null;

    return (
      jobs: jobs,
      providerStatuses: statuses,
      total: total,
      quota: quota,
    );
  }

  Future<List<JobModel>> getSavedJobs() async {
    final res = await _request('GET', '/jobs', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final list = data['jobs'];
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((j) => JobModel.fromJson(j).copyWith(isSaved: true))
        .toList();
  }

  Future<JobModel> getJobById(String jobId) async {
    final res =
        await _request('GET', '/jobs/$jobId', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final raw = (data['job'] as Map<String, dynamic>?) ?? data;
    return JobModel.fromJson(raw);
  }

  Future<void> saveJob(String jobId) async {
    await _request('POST', '/jobs/$jobId/save');
  }

  Future<void> unsaveJob(String jobId) async {
    await _request('DELETE', '/jobs/$jobId/save');
  }

  Future<void> dismissJob(String jobId) async {
    await _request('POST', '/jobs/$jobId/dismiss');
  }

  Future<JobModel> importJobUrl({
    required String url,
    String? title,
    String? company,
    String? location,
    String? workplaceType,
    String? descriptionText,
  }) async {
    final res = await _request(
      'POST',
      '/jobs/import-url',
      body: {
        'url': url.trim(),
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        if (company != null && company.trim().isNotEmpty)
          'company': company.trim(),
        if (location != null && location.trim().isNotEmpty)
          'location': location.trim(),
        if (workplaceType != null && workplaceType.isNotEmpty)
          'workplaceType': workplaceType,
        if (descriptionText != null && descriptionText.trim().isNotEmpty)
          'descriptionText': descriptionText.trim(),
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final raw = (data['job'] as Map<String, dynamic>?) ?? data;
    return JobModel.fromJson(raw);
  }

  Future<List<JobModel>> importJobsCsv(List<Map<String, dynamic>> items) async {
    final res = await _request(
      'POST',
      '/jobs/import-csv',
      body: {'items': items},
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final list = data['jobs'];
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(JobModel.fromJson)
        .toList();
  }

  Future<List<ProviderStatus>> getJobProvidersStatus() async {
    final res = await _request(
      'GET',
      '/jobs/providers/status',
      allowTransientRetry: true,
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final list = data['providers'] ?? data['providerStatuses'];
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(ProviderStatus.fromJson)
        .toList();
  }

  Future<List<JobBoardModel>> getJobBoards() async {
    final res =
        await _request('GET', '/jobs/boards', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final list = data['boards'];
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(JobBoardModel.fromJson)
        .toList();
  }

  Future<JobBoardModel> addJobBoard({
    required String companyName,
    required String provider,
    required String boardIdentifier,
    String? careersPageUrl,
    String? region,
  }) async {
    final res = await _request(
      'POST',
      '/jobs/boards',
      body: {
        'companyName': companyName.trim(),
        'provider': provider.trim().toLowerCase(),
        'boardIdentifier': boardIdentifier.trim(),
        if (careersPageUrl != null && careersPageUrl.trim().isNotEmpty)
          'careersPageUrl': careersPageUrl.trim(),
        if (region != null && region.trim().isNotEmpty) 'region': region.trim(),
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final raw = (data['board'] as Map<String, dynamic>?) ?? data;
    return JobBoardModel.fromJson(raw);
  }

  // ===========================================================================
  // G. Profile, Preferences, Usage & SaaS Billing
  // ===========================================================================
  Future<UserModel> getProfile() async {
    final res = await _request('GET', '/profile', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final userJson = (data['user'] as Map<String, dynamic>?) ?? {};
    final quotaJson = data['quota'] as Map<String, dynamic>?;
    return UserModel.fromJson(userJson, quotaOverride: quotaJson);
  }

  Future<UserModel> updateProfile({
    String? name,
    UserProfile? profile,
  }) async {
    final res = await _request(
      'PATCH',
      '/profile',
      body: {
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
        if (profile != null) 'profile': profile.toJson(),
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final userJson = (data['user'] as Map<String, dynamic>?) ?? {};
    return UserModel.fromJson(userJson);
  }

  Future<UserModel> updatePreferences(JobPreferences preferences) async {
    final res = await _request(
      'PATCH',
      '/profile/preferences',
      body: preferences.toJson(),
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final userJson = (data['user'] as Map<String, dynamic>?) ?? {};
    return UserModel.fromJson(userJson);
  }

  Future<Map<String, dynamic>> exportMyData() async {
    final res = await _request('GET', '/profile/export');
    return (res['data'] as Map<String, dynamic>?) ?? res;
  }

  Future<void> deleteAccount(String password) async {
    await _request(
      'DELETE',
      '/profile',
      body: {'password': password},
    );
    await setToken(null);
  }

  Future<({List<PlanModel> plans, bool billingEnabled})> getPlans() async {
    final res = await _request(
      'GET',
      '/plans',
      includeAuth: false,
      allowTransientRetry: true,
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final rawPlans = data['plans'];
    final plans = rawPlans is List
        ? rawPlans
            .whereType<Map<String, dynamic>>()
            .map(PlanModel.fromJson)
            .toList()
        : <PlanModel>[];
    return (
      plans: plans,
      billingEnabled: data['billingEnabled'] == true,
    );
  }

  Future<WeeklyQuota> getUsage() async {
    final res = await _request('GET', '/usage', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final raw = (data['quota'] as Map<String, dynamic>?) ?? data;
    return WeeklyQuota.fromJson(raw);
  }

  Future<SubscriptionInfo> getSubscription() async {
    final res = await _request(
      'GET',
      '/billing/subscription',
      allowTransientRetry: true,
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    return SubscriptionInfo.fromJson(data);
  }

  Future<({String message, String? checkoutUrl, bool billingEnabled})>
      startCheckout(String planSlug) async {
    final res = await _request(
      'POST',
      '/billing/checkout',
      body: {'planSlug': planSlug},
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    return (
      message: (res['message'] ??
              data['message'] ??
              'Online checkout will activate once billing is configured.')
          .toString(),
      checkoutUrl: data['checkoutUrl']?.toString(),
      billingEnabled: data['billingEnabled'] == true,
    );
  }

  // ===========================================================================
  // H. Role-Gated Admin Console
  // ===========================================================================
  Future<AdminOverview> getAdminOverview() async {
    final res =
        await _request('GET', '/admin/overview', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    return AdminOverview.fromJson(data);
  }

  Future<List<AdminUserItem>> getAdminUsers() async {
    final res =
        await _request('GET', '/admin/users', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final list = data['users'];
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(AdminUserItem.fromJson)
        .toList();
  }

  Future<AdminUserItem> updateAdminUserStatus(
    String userId, {
    String? accountStatus,
    String? planSlug,
    String? role,
  }) async {
    final res = await _request(
      'PATCH',
      '/admin/users/$userId/status',
      body: {
        'accountStatus': ?accountStatus,
        'planSlug': ?planSlug,
        'role': ?role,
      },
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final raw = (data['user'] as Map<String, dynamic>?) ?? data;
    return AdminUserItem.fromJson(raw);
  }

  Future<List<AdminProviderItem>> getAdminProviders() async {
    final res =
        await _request('GET', '/admin/providers', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final list = data['providers'];
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(AdminProviderItem.fromJson)
        .toList();
  }

  Future<AdminProviderItem> updateAdminProvider(
    String providerId, {
    required bool enabled,
  }) async {
    final res = await _request(
      'PATCH',
      '/admin/providers/$providerId',
      body: {'enabled': enabled},
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final raw = (data['provider'] as Map<String, dynamic>?) ?? data;
    return AdminProviderItem.fromJson(raw);
  }

  Future<List<ProviderStatus>> getAdminProviderHealth() async {
    final res = await _request(
      'GET',
      '/admin/provider-health',
      allowTransientRetry: true,
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final list = data['providers'] ?? data['health'];
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(ProviderStatus.fromJson)
        .toList();
  }

  Future<List<PlanModel>> getAdminPlans() async {
    final res =
        await _request('GET', '/admin/plans', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final list = data['plans'];
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(PlanModel.fromJson)
        .toList();
  }

  Future<void> updateAdminBoard(
    String boardId, {
    required bool enabled,
  }) async {
    await _request(
      'PATCH',
      '/admin/boards/$boardId',
      body: {'enabled': enabled},
    );
  }

  Future<List<AdminAuditEvent>> getAdminAuditEvents() async {
    final res =
        await _request('GET', '/admin/audit-events', allowTransientRetry: true);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final list = data['events'] ?? data['auditEvents'];
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(AdminAuditEvent.fromJson)
        .toList();
  }
}
