import "package:dio/dio.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../core/constants/api_constants.dart";
import "../core/navigation/app_navigation.dart";
import "../models/announcement.dart";
import "../models/event.dart";
import "../models/schedule.dart";

class _AuthInterceptor extends Interceptor {
  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("auth_token");
    if (token != null && token.isNotEmpty) {
      options.headers["Authorization"] = "Bearer $token";
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401 &&
        !err.requestOptions.path.endsWith("/auth/login")) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove("auth_token");
      redirectToLogin();
    }
    handler.next(err);
  }
}

class ApiService {
  static String get baseUrl => ApiConstants.baseUrl;

  static String extractErrorMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map) {
      final errors = data["errors"];
      if (errors is Map && errors.isNotEmpty) {
        final parts = <String>[];
        for (final entry in errors.entries) {
          final v = entry.value;
          if (v is List && v.isNotEmpty) {
            parts.add(v.first.toString());
          } else if (v != null) {
            parts.add(v.toString());
          }
        }
        if (parts.isNotEmpty) return parts.join("\n");
      }
      if (data["message"] is String) {
        final msg = (data["message"] as String).trim();
        if (msg.isNotEmpty) return msg;
      }
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return "Cannot reach CampusConnect API. Check your connection.";
    }
    return fallback;
  }

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal() {
    _init();
  }

  late final Dio _dio;

  void _init() {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
      ),
    );
    _dio.interceptors.add(_AuthInterceptor());
  }

  Future<void> login({required String email, required String password}) async {
    final response = await _dio.post(
      "/auth/login",
      data: {"email": email, "password": password},
    );
    final responseData = response.data;
    final data = responseData is Map<String, dynamic>
        ? responseData["data"] as Map<String, dynamic>?
        : null;
    final token = data?["token"] as String?;
    if (token == null || token.isEmpty) {
      throw const FormatException(
        "The API did not return an authentication token.",
      );
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("auth_token", token);
  }

  Future<bool> hasAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("auth_token");
    return token != null && token.isNotEmpty;
  }

  // --- ANNOUNCEMENTS ---
  Future<List<Announcement>> getAnnouncements({
    String? category,
    bool? pinned,
  }) async {
    final params = <String, dynamic>{};
    if (category != null) params["category"] = category;
    if (pinned == true) params["pinned"] = "true";

    final response = await _dio.get("/announcements", queryParameters: params);
    return (response.data["data"] as List)
        .map((j) => Announcement.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<Announcement> createAnnouncement({
    required String title,
    required String body,
    required String category,
    String priority = "medium",
    bool isPinned = false,
    String? expiresAt,
  }) async {
    final response = await _dio.post(
      "/announcements",
      data: {
        "title": title,
        "body": body,
        "category": category,
        "priority": priority,
        "is_pinned": isPinned,
        if (expiresAt != null && expiresAt.isNotEmpty) "expires_at": expiresAt,
      },
    );
    return Announcement.fromJson(
      response.data["data"] as Map<String, dynamic>,
    );
  }

  Future<Announcement> updateAnnouncement(
    int id,
    Map<String, dynamic> data,
  ) async {
    final response = await _dio.put("/announcements/$id", data: data);
    return Announcement.fromJson(
      response.data["data"] as Map<String, dynamic>,
    );
  }

  Future<void> deleteAnnouncement(int id) async {
    await _dio.delete("/announcements/$id");
  }

  // --- EVENTS ---
  Future<List<Event>> getEvents({String? category, String? status}) async {
    final params = <String, dynamic>{};
    if (category != null) params["category"] = category;
    if (status != null) params["status"] = status;

    final response = await _dio.get("/events", queryParameters: params);
    return (response.data["data"] as List)
        .map((j) => Event.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<Event> createEvent(Map<String, dynamic> data) async {
    final response = await _dio.post("/events", data: data);
    return Event.fromJson(response.data["data"] as Map<String, dynamic>);
  }

  Future<Event> updateEvent(int id, Map<String, dynamic> data) async {
    final response = await _dio.put("/events/$id", data: data);
    return Event.fromJson(response.data["data"] as Map<String, dynamic>);
  }

  Future<void> deleteEvent(int id) async {
    await _dio.delete("/events/$id");
  }

  Future<Map<String, dynamic>> rsvpToEvent(int eventId) async {
    final response = await _dio.post("/events/$eventId/rsvp");
    return response.data["data"] as Map<String, dynamic>;
  }

  // --- SCHEDULE ---
  Future<ScheduleData> getSchedule() async {
    final response = await _dio.get("/schedules");
    return ScheduleData.fromJson(response.data["data"] as Map<String, dynamic>);
  }

  Future<List<Map<String, dynamic>>> getAdminSchedules({
    int? userId,
    String? day,
  }) async {
    final params = <String, dynamic>{};
    if (userId != null) params["user_id"] = userId;
    if (day != null && day.isNotEmpty) params["day"] = day;

    final response = await _dio.get(
      "/admin/schedules",
      queryParameters: params,
    );
    return (response.data["data"] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getScheduleUsers() async {
    final response = await _dio.get("/schedules/users");
    return (response.data["data"] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<Map<String, dynamic>> createSchedule(Map<String, dynamic> data) async {
    final response = await _dio.post("/schedules", data: data);
    return Map<String, dynamic>.from(response.data["data"] as Map);
  }

  Future<Map<String, dynamic>> updateSchedule(
    int id,
    Map<String, dynamic> data,
  ) async {
    final response = await _dio.put("/schedules/$id", data: data);
    return Map<String, dynamic>.from(response.data["data"] as Map);
  }

  Future<void> deleteSchedule(int id) async {
    await _dio.delete("/schedules/$id");
  }

  // --- ADMIN USERS ---
  Future<List<Map<String, dynamic>>> getUsers({
    String? role,
    String? search,
  }) async {
    final params = <String, dynamic>{};
    if (role != null && role.isNotEmpty) params["role"] = role;
    if (search != null && search.isNotEmpty) params["search"] = search;

    final response = await _dio.get("/users", queryParameters: params);
    return (response.data["data"] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<Map<String, dynamic>> createUser({
    required String name,
    required String email,
    required String password,
    required String role,
    String? studentId,
  }) async {
    final response = await _dio.post(
      "/users",
      data: {
        "name": name,
        "email": email,
        "password": password,
        "password_confirmation": password,
        "role": role,
        if (studentId != null && studentId.isNotEmpty) "student_id": studentId,
      },
    );
    return Map<String, dynamic>.from(response.data["data"] as Map);
  }

  Future<Map<String, dynamic>> updateUser(
    int id,
    Map<String, dynamic> data,
  ) async {
    final response = await _dio.put("/users/$id", data: data);
    return Map<String, dynamic>.from(response.data["data"] as Map);
  }

  Future<void> deleteUser(int id) async {
    await _dio.delete("/users/$id");
  }

  // --- NOTIFICATIONS ---
  Future<Map<String, dynamic>> getNotifications({
    bool unreadOnly = false,
    String? type,
  }) async {
    final params = <String, dynamic>{};
    if (unreadOnly) params["unread"] = "true";
    if (type != null) params["type"] = type;

    final response = await _dio.get("/notifications", queryParameters: params);
    return response.data["data"] as Map<String, dynamic>;
  }

  Future<void> markNotificationRead(int notificationId) async {
    await _dio.patch("/notifications/$notificationId/read");
  }

  Future<void> deleteNotification(int notificationId) async {
    await _dio.delete("/notifications/$notificationId");
  }
}
