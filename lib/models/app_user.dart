class AppUser {
  final int id;
  final String email;
  final String? name;
  final String? phoneNumber;
  final bool availableForHangout;
  final String? availabilityMessage;

  const AppUser({
    required this.id,
    required this.email,
    required this.name,
    required this.phoneNumber,
    required this.availableForHangout,
    required this.availabilityMessage,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as int,
      email: json['email'] as String,
      name: json['name'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      availableForHangout: json['availableForHangout'] as bool? ?? false,
      availabilityMessage: json['availabilityMessage'] as String?,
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
    );
  }
}
