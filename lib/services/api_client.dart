import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../models/app_user.dart';
import '../models/friend.dart';
import '../models/friend_request.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  /// Populated when the server's error body carried an `inviteMessage`
  /// (currently just the `POST /friends/request` 404 for an unknown phone
  /// number — the `share_text` config value to offer inviting that person
  /// with). Null for every other error.
  final String? inviteMessage;

  ApiException(this.statusCode, this.message, {this.inviteMessage});

  @override
  String toString() => message;
}

class FriendRequests {
  final List<FriendRequest> incoming;
  final List<FriendRequest> outgoing;
  const FriendRequests({required this.incoming, required this.outgoing});
}

/// Talks to the hangout-server backend (see /Users/matthias/Github/hangout-server),
/// deployed at https://hangout.msouthwick.com.
///
/// Override with `--dart-define=API_BASE_URL=http://<host>` to point at a
/// local dev server instead (e.g. `http://10.0.2.2` on the Android emulator,
/// `http://localhost` on the iOS simulator — the backend runs on port 80).
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'hangout_auth_token';

  static const String _override = String.fromEnvironment('API_BASE_URL');
  static const String _productionUrl = 'https://hangout.msouthwick.com';

  String get baseUrl => _override.isNotEmpty ? _override : _productionUrl;

  String? _token;

  Future<void> loadToken() async {
    _token = await _storage.read(key: _tokenKey);
  }

  bool get isSignedIn => _token != null;

  Future<void> _saveToken(String token) async {
    _token = token;
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<void> clearToken() async {
    _token = null;
    await _storage.delete(key: _tokenKey);
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        ..._authHeaders,
      };

  Map<String, String> get _authHeaders => {
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  /// Resolves a server-relative path (e.g. the `/avatars/…` paths the API
  /// returns for profile pictures) against whichever backend this build
  /// talks to, so local dev and production both load the right images.
  String? absoluteUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '$baseUrl$path';
  }

  dynamic _decode(http.Response res) {
    final body = res.body.isEmpty ? {} : jsonDecode(res.body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final message = (body is Map && body['error'] is String)
          ? body['error'] as String
          : 'Request failed (${res.statusCode})';
      final inviteMessage =
          (body is Map && body['inviteMessage'] is String) ? body['inviteMessage'] as String : null;
      throw ApiException(res.statusCode, message, inviteMessage: inviteMessage);
    }
    return body;
  }

  Future<AppUser> loginWithGoogleIdToken(String idToken) async {
    final res = await http.post(
      _uri('/auth/mobile/google'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'idToken': idToken}),
    );
    final body = _decode(res) as Map<String, dynamic>;
    await _saveToken(body['token'] as String);
    return AppUser.fromJson(body['user'] as Map<String, dynamic>);
  }

  Future<void> logout() async {
    try {
      await http.delete(_uri('/auth'), headers: _headers);
    } catch (_) {
      // best-effort — always drop the local token regardless
    }
    await clearToken();
  }

  Future<AppUser> fetchMe() async {
    final res = await http.get(_uri('/me'), headers: _headers);
    return AppUser.fromJson(_decode(res) as Map<String, dynamic>);
  }

  Future<AppUser> setPhoneNumber(String phoneNumber) async {
    final res = await http.put(
      _uri('/me/phone'),
      headers: _headers,
      body: jsonEncode({'phoneNumber': phoneNumber}),
    );
    return AppUser.fromJson(_decode(res) as Map<String, dynamic>);
  }

  Future<AppUser> setName(String name) async {
    final res = await http.put(
      _uri('/me/name'),
      headers: _headers,
      body: jsonEncode({'name': name}),
    );
    return AppUser.fromJson(_decode(res) as Map<String, dynamic>);
  }

  Future<AppUser> setAvailability(bool available) async {
    final res = await http.put(
      _uri('/me/availability'),
      headers: _headers,
      body: jsonEncode({'available': available}),
    );
    return AppUser.fromJson(_decode(res) as Map<String, dynamic>);
  }

  Future<AppUser> setAvailabilityMessage(String? message) async {
    final res = await http.put(
      _uri('/me/availability-message'),
      headers: _headers,
      body: jsonEncode({'availabilityMessage': message}),
    );
    return AppUser.fromJson(_decode(res) as Map<String, dynamic>);
  }

  /// Uploads a new profile picture (already cropped and downscaled by the
  /// app) and returns the updated user. The server sniffs the real image
  /// format from the bytes, so no content type is sent alongside it.
  Future<AppUser> uploadAvatar(String filePath) async {
    final request = http.MultipartRequest('PUT', _uri('/me/avatar'))
      ..headers.addAll(_authHeaders)
      ..files.add(await http.MultipartFile.fromPath('file', filePath));
    final res = await http.Response.fromStream(await request.send());
    return AppUser.fromJson(_decode(res) as Map<String, dynamic>);
  }

  Future<void> registerFcmToken(String fcmToken) async {
    final res = await http.put(
      _uri('/me/fcm-token'),
      headers: _headers,
      body: jsonEncode({'fcmToken': fcmToken}),
    );
    _decode(res);
  }

  Future<List<Friend>> fetchFriends() async {
    final res = await http.get(_uri('/friends'), headers: _headers);
    final body = _decode(res) as List<dynamic>;
    return body.map((e) => Friend.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<FriendRequests> fetchFriendRequests() async {
    final res = await http.get(_uri('/friends/requests'), headers: _headers);
    final body = _decode(res) as Map<String, dynamic>;
    return FriendRequests(
      incoming: (body['incoming'] as List<dynamic>)
          .map((e) => FriendRequest.fromJson(e as Map<String, dynamic>))
          .toList(),
      outgoing: (body['outgoing'] as List<dynamic>)
          .map((e) => FriendRequest.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<void> sendFriendRequest(String phoneNumber) async {
    final res = await http.post(
      _uri('/friends/request'),
      headers: _headers,
      body: jsonEncode({'phoneNumber': phoneNumber}),
    );
    _decode(res);
  }

  Future<void> acceptFriendRequest(int friendshipId) async {
    final res = await http.post(_uri('/friends/$friendshipId/accept'), headers: _headers);
    _decode(res);
  }

  Future<void> declineFriendRequest(int friendshipId) async {
    final res = await http.post(_uri('/friends/$friendshipId/decline'), headers: _headers);
    _decode(res);
  }

  Future<void> removeFriend(int friendshipId) async {
    final res = await http.delete(_uri('/friends/$friendshipId'), headers: _headers);
    _decode(res);
  }

  Future<void> setNotify(int friendshipId, bool notify) async {
    final res = await http.put(
      _uri('/friends/$friendshipId/notify'),
      headers: _headers,
      body: jsonEncode({'notify': notify}),
    );
    _decode(res);
  }
}
