class AppUser {
  final int id;
  final String email;
  final String? name;
  final String? phoneNumber;
  final bool availableForHangout;
  final String? availabilityMessage;

  /// Server-relative path to the profile picture (e.g. `/avatars/<id>.jpg`),
  /// resolved against the API base URL by `ApiClient.absoluteUrl`. Null until
  /// they upload one.
  final String? avatarUrl;

  const AppUser({
    required this.id,
    required this.email,
    required this.name,
    required this.phoneNumber,
    required this.availableForHangout,
    required this.availabilityMessage,
    required this.avatarUrl,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as int,
      email: json['email'] as String,
      name: json['name'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      availableForHangout: json['availableForHangout'] as bool? ?? false,
      availabilityMessage: json['availabilityMessage'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
    );
  }

  String get displayName => (name == null || name!.trim().isEmpty) ? email : name!;

  AppUser copyWith({
    String? phoneNumber,
    bool? availableForHangout,
    String? availabilityMessage,
  }) {
    return AppUser(
      id: id,
      email: email,
      name: name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      availableForHangout: availableForHangout ?? this.availableForHangout,
      availabilityMessage: availabilityMessage ?? this.availabilityMessage,
      avatarUrl: avatarUrl,
    );
  }
}
