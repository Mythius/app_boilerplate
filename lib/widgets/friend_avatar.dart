import 'package:flutter/material.dart';

String friendInitial(String name) => name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

/// A circle avatar with the friend's initial, and a green dot badge in the
/// corner when they're available to hang out.
class FriendAvatar extends StatelessWidget {
  final String name;
  final bool available;

  const FriendAvatar({super.key, required this.name, this.available = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          backgroundColor: theme.colorScheme.secondaryContainer,
          foregroundColor: theme.colorScheme.onSecondaryContainer,
          child: Text(friendInitial(name)),
        ),
        if (available)
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
                border: Border.all(color: theme.colorScheme.surface, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}
