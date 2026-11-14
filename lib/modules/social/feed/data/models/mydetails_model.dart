class MyDetailsResponse {
  final int status;
  final String message;
  final UserDetails data;

  MyDetailsResponse({
    required this.status,
    required this.message,
    required this.data,
  });

  factory MyDetailsResponse.fromJson(Map<String, dynamic> json) {
    return MyDetailsResponse(
      status: json['status'] ?? 0,
      message: json['message'] ?? '',
      data: UserDetails.fromJson(json['data'] ?? {}),
    );
  }
}

class UserDetails {
  final String id;
  final String username;
  final String fullName;
  final String profilePicture;
  final bool isVerified;

  UserDetails({
    required this.id,
    required this.username,
    required this.fullName,
    required this.profilePicture,
    required this.isVerified,
  });

  factory UserDetails.fromJson(Map<String, dynamic> json) {
    return UserDetails(
      id: json['id'] ?? '',
      username: json['username'] ?? '',
      fullName: json['full_name'] ?? '',
      profilePicture: json['profile_picture'] ?? '',
      isVerified: json['is_verified'] ?? false,
    );
  }
}
