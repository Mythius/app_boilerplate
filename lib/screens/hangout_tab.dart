import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/friend.dart';
import '../state/app_state.dart';
import '../widgets/friend_avatar.dart';

class HangoutTab extends StatelessWidget {
  const HangoutTab({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<AppState>();
    final user = state.currentUser;
    final available = state.friends.where((f) => f.availableForHangout).toList();

    return RefreshIndicator(
      onRefresh: state.refreshAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: user?.availableForHangout == true
                ? theme.colorScheme.primaryContainer
                : null,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.availableForHangout == true
                              ? "You're available"
                              : "You're not available",
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user?.availableForHangout == true
                              ? 'Friends can see you\'re free to hang out'
                              : 'Flip the switch when you\'re free',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: user?.availableForHangout ?? false,
                    onChanged: (v) => context.read<AppState>().setAvailability(v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Available now',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (available.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  Icon(Icons.nightlight_round, size: 40, color: theme.colorScheme.outline),
                  const SizedBox(height: 12),
                  Text(
                    'No friends are free right now',
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            )
          else
            ...available.map((f) => _AvailableFriendTile(friend: f)),
        ],
      ),
    );
  }
}

class _AvailableFriendTile extends StatelessWidget {
  final Friend friend;
  const _AvailableFriendTile({required this.friend});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: FriendAvatar(
          name: friend.displayName,
          avatarUrl: friend.avatarUrl,
          available: true,
        ),
        title: Text(friend.displayName),
        subtitle: const Text('Available to hang out'),
      ),
    );
  }
}
