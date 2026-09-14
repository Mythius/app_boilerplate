import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/friend.dart';
import '../models/friend_request.dart';
import '../state/app_state.dart';
import '../widgets/friend_avatar.dart';
import 'add_friend_sheet.dart';

class FriendsTab extends StatelessWidget {
  const FriendsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Friends')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddFriendSheet(context),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add friend'),
      ),
      body: RefreshIndicator(
        onRefresh: state.refreshAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            if (state.incomingRequests.isNotEmpty) ...[
              Text(
                'Friend requests',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...state.incomingRequests.map((r) => _IncomingRequestTile(request: r)),
              const SizedBox(height: 24),
            ],
            if (state.outgoingRequests.isNotEmpty) ...[
              Text(
                'Pending',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...state.outgoingRequests.map((r) => _OutgoingRequestTile(request: r)),
              const SizedBox(height: 24),
            ],
            Text(
              'Your friends',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (state.friends.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    Icon(Icons.group_outlined, size: 40, color: theme.colorScheme.outline),
                    const SizedBox(height: 12),
                    Text(
                      'No friends yet — add one by phone number',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              )
            else
              ...state.friends.map((f) => _FriendTile(friend: f)),
          ],
        ),
      ),
    );
  }
}

class _IncomingRequestTile extends StatelessWidget {
  final FriendRequest request;
  const _IncomingRequestTile({required this.request});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: FriendAvatar(name: request.displayName, avatarUrl: request.avatarUrl),
        title: Text(request.displayName),
        subtitle: const Text('Wants to be friends'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.check_circle, color: Colors.green),
              tooltip: 'Accept',
              onPressed: () => context.read<AppState>().acceptRequest(request.friendshipId),
            ),
            IconButton(
              icon: Icon(Icons.cancel, color: Theme.of(context).colorScheme.error),
              tooltip: 'Decline',
              onPressed: () => context.read<AppState>().declineRequest(request.friendshipId),
            ),
          ],
        ),
      ),
    );
  }
}

class _OutgoingRequestTile extends StatelessWidget {
  final FriendRequest request;
  const _OutgoingRequestTile({required this.request});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: FriendAvatar(name: request.displayName, avatarUrl: request.avatarUrl),
        title: Text(request.displayName),
        trailing: Chip(
          label: const Text('Pending'),
          onDeleted: () => context.read<AppState>().declineRequest(request.friendshipId),
          deleteIcon: const Icon(Icons.close, size: 16),
        ),
      ),
    );
  }
}

class _FriendTile extends StatelessWidget {
  final Friend friend;
  const _FriendTile({required this.friend});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: FriendAvatar(
          name: friend.displayName,
          avatarUrl: friend.avatarUrl,
          available: friend.availableForHangout,
        ),
        title: Text(friend.displayName),
        subtitle: Text(friend.availableForHangout ? 'Available now' : 'Not available'),
        trailing: IconButton(
          icon: Icon(friend.notify ? Icons.notifications_active : Icons.notifications_off_outlined),
          tooltip: friend.notify ? 'Notifications on' : 'Notifications off',
          onPressed: () =>
              context.read<AppState>().setNotify(friend.friendshipId, !friend.notify),
        ),
        onLongPress: () => _confirmRemove(context, friend),
      ),
    );
  }

  Future<void> _confirmRemove(BuildContext context, Friend friend) async {
    final appState = context.read<AppState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove friend?'),
        content: Text('Remove ${friend.displayName} from your friends?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Remove')),
        ],
      ),
    );
    if (confirmed == true) {
      await appState.removeFriend(friend.friendshipId);
    }
  }
}
