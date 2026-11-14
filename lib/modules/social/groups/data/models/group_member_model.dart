class GroupMemberModel {
  final String id;
  final String groupId;
  final String userId;
  final String invitedBy;
  final String role;
  final String groupStatus;
  final DateTime? joinedAt;
  final DateTime? leftAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final GroupMemberUser? user;

  GroupMemberModel({
    this.id = '',
    this.groupId = '',
    this.userId = '',
    this.invitedBy = '',
    this.role = 'member',
    this.groupStatus = 'active',
    this.joinedAt,
    this.leftAt,
    this.createdAt,
    this.updatedAt,
    this.user,
  });

  factory GroupMemberModel.fromJson(Map<String, dynamic> json) {
    return GroupMemberModel(
      id: json['ID']?.toString() ?? json['id']?.toString() ?? '',
      groupId: json['GroupID']?.toString() ?? json['group_id']?.toString() ?? '',
      userId: json['UserID']?.toString() ?? json['user_id']?.toString() ?? '',
      invitedBy: json['InvitedBy']?.toString() ?? json['invited_by']?.toString() ?? '',
      role: json['Role']?.toString() ?? json['role']?.toString() ?? 'member',
      groupStatus: json['GroupStatus']?.toString() ?? json['group_status']?.toString() ?? 'active',
      joinedAt: json['JoinedAt'] != null ? DateTime.tryParse(json['JoinedAt'].toString()) : (json['joined_at'] != null ? DateTime.tryParse(json['joined_at'].toString()) : null),
      leftAt: json['LeftedAt'] != null ? DateTime.tryParse(json['LeftedAt'].toString()) : (json['lefted_at'] != null ? DateTime.tryParse(json['lefted_at'].toString()) : null),
      createdAt: json['CreatedAt'] != null ? DateTime.tryParse(json['CreatedAt'].toString()) : (json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null),
      updatedAt: json['UpdatedAt'] != null ? DateTime.tryParse(json['UpdatedAt'].toString()) : (json['updated_at'] != null ? DateTime.tryParse(json['updated_at'].toString()) : null),
      user: json['User'] != null ? GroupMemberUser.fromJson(json['User']) : (json['user'] != null ? GroupMemberUser.fromJson(json['user']) : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ID': id,
      'GroupID': groupId,
      'UserID': userId,
      'InvitedBy': invitedBy,
      'Role': role,
      'GroupStatus': groupStatus,
      'JoinedAt': joinedAt?.toIso8601String(),
      'LeftedAt': leftAt?.toIso8601String(),
      'CreatedAt': createdAt?.toIso8601String(),
      'UpdatedAt': updatedAt?.toIso8601String(),
      'User': user?.toJson(),
    };
  }
}

class GroupMemberUser {
  final String id;
  final String fullName;
  final String username;
  final String avatar;

  GroupMemberUser({
    this.id = '',
    this.fullName = '',
    this.username = '',
    this.avatar = '',
  });

  factory GroupMemberUser.fromJson(Map<String, dynamic> json) {
    return GroupMemberUser(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? json['fullName']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      avatar: json['avatar']?.toString() ?? json['profile_picture']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'username': username,
      'avatar': avatar,
    };
  }
}
