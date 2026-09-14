class Friend {
  final int friendshipId;
  final int id;
  final String email;
  final String? name;
  final String? phoneNumber;
  final bool availableForHangout;
  final String? avatarUrl;
  final bool notify;

  const Friend({
    required this.friendshipId,
    required this.id,
    required this.email,
    required this.name,
    required this.phoneNumber,
    required this.availableForHangout,
    required this.avatarUrl,
    required this.notify,
  });

  factory Friend.fromJson(Map<String, dynamic> json) {
    return Friend(
      friendshipId: json['friendshipId'] as int,
      id: json['id'] as int,
      email: json['email'] as String,
      name: json['name'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      availableForHangout: json['availableForHangout'] as bool? ?? false,
      avatarUrl: json['avatarUrl'] as String?,
      notify: json['notify'] as bool? ?? true,
    );
  }

  String get displayName => (name == null || name!.trim().isEmpty) ? email : name!;

  Friend copyWith({bool? availableForHangout, bool? notify}) {
    return Friend(
      friendshipId: friendshipId,
      id: id,
      email: email,
      name: name,
      phoneNumber: phoneNumber,
      availableForHangout: availableForHangout ?? this.availableForHangout,
      avatarUrl: avatarUrl,
      notify: notify ?? this.notify,
    );
  }
}
