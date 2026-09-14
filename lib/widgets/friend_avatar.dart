import 'package:flutter/material.dart';

import '../services/api_client.dart';

String friendInitial(String name) => name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

/// A circle avatar showing the person's profile picture (falling back to their
/// initial), and a green dot badge in the corner when they're available to
/// hang out.
///
/// [avatarUrl] is the server-relative path the API returns; it's resolved
/// against the current backend here so callers can pass it through untouched.
class FriendAvatar extends StatelessWidget {
  final String name;
  final String? avatarUrl;
  final bool available;
  final double radius;

  const FriendAvatar({
    super.key,
    required this.name,
    this.avatarUrl,
    this.available = false,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final url = ApiClient.instance.absoluteUrl(avatarUrl);
    final dotSize = radius * 0.6;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: theme.colorScheme.secondaryContainer,
          foregroundColor: theme.colorScheme.onSecondaryContainer,
          // A foreground image covers the initial when it loads, and leaves it
          // visible when there's no picture or it fails to load.
          foregroundImage: url == null ? null : NetworkImage(url),
          onForegroundImageError: url == null ? null : (_, _) {},
          child: Text(friendInitial(name), style: TextStyle(fontSize: radius * 0.8)),
        ),
        if (available)
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: dotSize,
              height: dotSize,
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
