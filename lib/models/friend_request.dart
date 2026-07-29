class FriendRequest {
  final int friendshipId;
  final int id;
  final String email;
  final String? name;
  final String? phoneNumber;

  const FriendRequest({
    required this.friendshipId,
    required this.id,
    required this.email,
    required this.name,
    required this.phoneNumber,
  });

  factory FriendRequest.fromJson(Map<String, dynamic> json) {
    return FriendRequest(
      friendshipId: json['friendshipId'] as int,
      id: json['id'] as int,
      email: json['email'] as String,
      name: json['name'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
    );
  }

  String get displayName => (name == null || name!.trim().isEmpty) ? email : name!;
}
