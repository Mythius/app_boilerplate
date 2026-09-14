import 'dart:async';

import 'package:flutter/widgets.dart';

import '../models/app_user.dart';
import '../models/friend.dart';
import '../models/friend_request.dart';
import '../services/api_client.dart';
import '../services/notification_service.dart';

enum AuthStatus { unknown, signedOut, needsPhoneNumber, signedIn }

/// Central app state: current user, friends, pending requests. Polls
/// GET /friends every 20s while the app is in the foreground to keep the
/// friends list fresh. "Friend became available" alerts themselves are
/// pushed by the backend via FCM (see NotificationService) so they arrive
/// even when the app isn't open — this just registers the device for them.
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  final ApiClient _api = ApiClient.instance;

  AuthStatus status = AuthStatus.unknown;
  AppUser? currentUser;
  List<Friend> friends = [];
  List<FriendRequest> incomingRequests = [];
  List<FriendRequest> outgoingRequests = [];
  String? error;

  Timer? _pollTimer;
  bool _watchingTokenRefresh = false;

  AppState() {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startPolling();
      refreshFriends();
    } else {
      _stopPolling();
    }
  }

  Future<void> bootstrap() async {
    try {
      await _api.loadToken();
      if (!_api.isSignedIn) {
        status = AuthStatus.signedOut;
        notifyListeners();
        return;
      }
      final user = await _api.fetchMe();
      currentUser = user;
      status = (user.phoneNumber == null) ? AuthStatus.needsPhoneNumber : AuthStatus.signedIn;
      if (status == AuthStatus.signedIn) {
        await refreshAll();
        _startPolling();
        unawaited(_registerPushTokenFromDevice());
      }
    } catch (_) {
      try {
        await _api.clearToken();
      } catch (_) {
        // best-effort
      }
      status = AuthStatus.signedOut;
    }
    notifyListeners();
  }

  void onSignedIn(AppUser user) {
    currentUser = user;
    status = (user.phoneNumber == null) ? AuthStatus.needsPhoneNumber : AuthStatus.signedIn;
    if (status == AuthStatus.signedIn) {
      refreshAll();
      _startPolling();
      unawaited(_registerPushTokenFromDevice());
    }
    notifyListeners();
  }

  Future<void> submitPhoneNumber(String phoneNumber) async {
    final user = await _api.setPhoneNumber(phoneNumber);
    currentUser = user;
    status = AuthStatus.signedIn;
    await refreshAll();
    _startPolling();
    unawaited(_registerPushTokenFromDevice());
    notifyListeners();
  }

  Future<void> _registerPushTokenFromDevice() async {
    // Ensure Firebase is actually initialized before touching anything that
    // depends on it — NotificationService.init() also runs from main(), but
    // that's fire-and-forget so it may not have finished yet; init() is an
    // idempotent no-op if it already has.
    await NotificationService.instance.init();

    if (!_watchingTokenRefresh) {
      _watchingTokenRefresh = true;
      NotificationService.instance.onTokenRefresh.listen((token) {
        if (status == AuthStatus.signedIn) _registerPushToken(token);
      });
    }

    final token = await NotificationService.instance.getToken();
    if (token != null) await _registerPushToken(token);
  }

  Future<void> _registerPushToken(String token) async {
    try {
      await _api.registerFcmToken(token);
    } catch (_) {
      // best-effort — push registration failures shouldn't block the app
    }
  }

  Future<void> setName(String name) async {
    final user = await _api.setName(name);
    currentUser = user;
    notifyListeners();
  }

  Future<void> updateAvatar(String filePath) async {
    final user = await _api.uploadAvatar(filePath);
    currentUser = user;
    notifyListeners();
  }

  Future<void> setAvailability(bool available) async {
    final user = await _api.setAvailability(available);
    currentUser = user;
    notifyListeners();
  }

  Future<void> setAvailabilityMessage(String? message) async {
    final user = await _api.setAvailabilityMessage(message);
    currentUser = user;
    notifyListeners();
  }

  Future<void> refreshAll() async {
    await Future.wait([refreshFriends(), refreshRequests()]);
  }

  Future<void> refreshFriends() async {
    try {
      friends = await _api.fetchFriends();
      error = null;
    } catch (e) {
      error = e.toString();
    }
    notifyListeners();
  }

  Future<void> refreshRequests() async {
    try {
      final reqs = await _api.fetchFriendRequests();
      incomingRequests = reqs.incoming;
      outgoingRequests = reqs.outgoing;
    } catch (_) {
      // non-fatal — friends list is the primary view
    }
    notifyListeners();
  }

  Future<void> sendFriendRequest(String phoneNumber) async {
    await _api.sendFriendRequest(phoneNumber);
    await refreshRequests();
  }

  Future<void> acceptRequest(int friendshipId) async {
    await _api.acceptFriendRequest(friendshipId);
    await refreshAll();
  }

  Future<void> declineRequest(int friendshipId) async {
    await _api.declineFriendRequest(friendshipId);
    await refreshRequests();
  }

  Future<void> removeFriend(int friendshipId) async {
    await _api.removeFriend(friendshipId);
    await refreshFriends();
  }

  Future<void> setNotify(int friendshipId, bool notify) async {
    final index = friends.indexWhere((f) => f.friendshipId == friendshipId);
    if (index != -1) {
      friends[index] = friends[index].copyWith(notify: notify);
      notifyListeners();
    }
    await _api.setNotify(friendshipId, notify);
  }

  Future<void> signOut() async {
    _stopPolling();
    await _api.logout();
    currentUser = null;
    friends = [];
    incomingRequests = [];
    outgoingRequests = [];
    status = AuthStatus.signedOut;
    notifyListeners();
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 20), (_) => refreshFriends());
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  void dispose() {
    _stopPolling();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
