import 'dart:async';

import 'package:flutter/widgets.dart';

import '../models/app_user.dart';
import '../models/friend.dart';
import '../models/friend_request.dart';
import '../services/api_client.dart';
import '../services/notification_service.dart';

enum AuthStatus { unknown, signedOut, needsPhoneNumber, signedIn }

/// Central app state: current user, friends, pending requests. Polls
/// GET /friends every 20s while the app is in the foreground and fires a
/// local notification whenever a friend flips to available and the user has
/// notifications enabled for them.
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  final ApiClient _api = ApiClient.instance;

  AuthStatus status = AuthStatus.unknown;
  AppUser? currentUser;
  List<Friend> friends = [];
  List<FriendRequest> incomingRequests = [];
  List<FriendRequest> outgoingRequests = [];
  String? error;

  Timer? _pollTimer;
  Map<int, bool> _lastAvailability = {};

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
    }
    notifyListeners();
  }

  Future<void> submitPhoneNumber(String phoneNumber) async {
    final user = await _api.setPhoneNumber(phoneNumber);
    currentUser = user;
    status = AuthStatus.signedIn;
    await refreshAll();
    _startPolling();
    notifyListeners();
  }

  Future<void> setAvailability(bool available) async {
    final user = await _api.setAvailability(available);
    currentUser = user;
    notifyListeners();
  }

  Future<void> refreshAll() async {
    await Future.wait([refreshFriends(), refreshRequests()]);
  }

  Future<void> refreshFriends() async {
    try {
      final updated = await _api.fetchFriends();
      _checkForNewlyAvailable(updated);
      friends = updated;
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

  void _checkForNewlyAvailable(List<Friend> updated) {
    for (final friend in updated) {
      final was = _lastAvailability[friend.id];
      if (was == false && friend.availableForHangout && friend.notify) {
        NotificationService.instance.notifyAvailable(friend.displayName);
      }
    }
    _lastAvailability = {for (final f in updated) f.id: f.availableForHangout};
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
    _lastAvailability = {};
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
