class GroupModel {
  final String id;
  final String ownerId;
  final String name;
  final String description;
  final String privacyLevel;
  final String coverPhotoUrl;
  final String avatarUrl;
  final String category;
  final String location;
  final List<String> tags;
  final String rules;
  final bool inviteOnly;
  final bool allowPostApproval;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int membersCount;
  final bool isOwner;
  final bool isMember;
  final String myRole;
  final bool canJoin;
  final bool canLeave;

  bool get isUserOwner => isOwner || myRole.toLowerCase() == 'owner';

  GroupModel({
    this.id = '',
    this.ownerId = '',
    this.name = '',
    this.description = '',
    this.privacyLevel = 'PUBLIC',
    this.coverPhotoUrl = '',
    this.avatarUrl = '',
    this.category = '',
    this.location = '',
    this.tags = const [],
    this.rules = '',
    this.inviteOnly = false,
    this.allowPostApproval = false,
    this.createdAt,
    this.updatedAt,
    this.membersCount = 1,
    this.isOwner = false,
    this.isMember = false,
    this.myRole = '',
    this.canJoin = true,
    this.canLeave = false,
  });

  factory GroupModel.fromJson(Map<String, dynamic> json) {
    final String parsedRole = (json['my_role'] ?? json['myRole'] ?? '').toString();
    final bool parsedIsOwner =
        (json['is_owner'] ?? json['isOwner']) == true ||
        parsedRole.toLowerCase() == 'owner';
    final bool parsedIsMember =
        (json['is_member'] ?? json['isMember']) == true || parsedIsOwner;
    final dynamic rawCanJoin = json['can_join'] ?? json['canJoin'];
    final dynamic rawCanLeave = json['can_leave'] ?? json['canLeave'];
    final bool parsedCanJoin =
        rawCanJoin is bool ? rawCanJoin : (!parsedIsOwner && !parsedIsMember);
    final bool parsedCanLeave =
        rawCanLeave is bool ? rawCanLeave : (!parsedIsOwner && parsedIsMember);

    return GroupModel(
      id: json['id']?.toString() ?? '',
      ownerId: json['owner_id']?.toString() ?? json['ownerId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      privacyLevel: json['privacy_level']?.toString() ?? json['privacyLevel']?.toString() ?? 'PUBLIC',
      coverPhotoUrl: json['group_cover']?.toString() ??
          json['groupCover']?.toString() ??
          json['cover_photo_url']?.toString() ??
          json['coverPhotoUrl']?.toString() ??
          json['cover_photo']?.toString() ??
          json['coverPhoto']?.toString() ??
          json['cover_url']?.toString() ??
          '',
      avatarUrl: json['avatar_url']?.toString() ??
          json['avatarUrl']?.toString() ??
          json['avatar']?.toString() ??
          json['group_avatar']?.toString() ??
          json['groupAvatar']?.toString() ??
          '',
      category: json['category']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      tags: json['tags'] != null ? List<String>.from(json['tags'].map((x) => x.toString())) : const [],
      rules: json['rules']?.toString() ?? '',
      inviteOnly: json['invite_only'] ?? json['inviteOnly'] ?? false,
      allowPostApproval: json['allow_post_approval'] ?? json['allowPostApproval'] ?? false,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
      updatedAt: json['updated_at'] != null ? DateTime.tryParse(json['updated_at'].toString()) : null,
      membersCount: _parseMembersCount(json),
      isOwner: parsedIsOwner,
      isMember: parsedIsMember,
      myRole: parsedRole,
      canJoin: parsedCanJoin,
      canLeave: parsedCanLeave,
    );
  }

  static final Map<String, int> knownMemberCounts = {};

  static void updateKnownMemberCount(String groupId, int count) {
    if (groupId.isNotEmpty && count > 0) {
      knownMemberCounts[groupId] = count;
    }
  }

  static int getKnownMemberCount(String groupId, int fallback) {
    if (knownMemberCounts.containsKey(groupId)) {
      return knownMemberCounts[groupId]!;
    }
    return fallback > 0 ? fallback : 1;
  }

  static int _parseMembersCount(Map<String, dynamic> json) {
    final groupId = json['id']?.toString() ?? '';
    if (groupId.isNotEmpty && knownMemberCounts.containsKey(groupId)) {
      return knownMemberCounts[groupId]!;
    }

    final keys = [
      'members_count',
      'membersCount',
      'member_count',
      'memberCount',
      'total_members',
      'totalMembers',
      'group_members_count',
      'groupMembersCount'
    ];
    for (final key in keys) {
      if (json[key] is num) {
        final count = (json[key] as num).toInt();
        if (count > 0) return count;
      }
    }
    if (json['members'] is List && (json['members'] as List).isNotEmpty) {
      return (json['members'] as List).length;
    }
    // Every group by definition has at least 1 member (the owner/creator)
    return 1;
  }

  GroupModel copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? description,
    String? privacyLevel,
    String? coverPhotoUrl,
    String? avatarUrl,
    String? category,
    String? location,
    List<String>? tags,
    String? rules,
    bool? inviteOnly,
    bool? allowPostApproval,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? membersCount,
    bool? isOwner,
    bool? isMember,
    String? myRole,
    bool? canJoin,
    bool? canLeave,
  }) {
    return GroupModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      description: description ?? this.description,
      privacyLevel: privacyLevel ?? this.privacyLevel,
      coverPhotoUrl: coverPhotoUrl ?? this.coverPhotoUrl,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      category: category ?? this.category,
      location: location ?? this.location,
      tags: tags ?? this.tags,
      rules: rules ?? this.rules,
      inviteOnly: inviteOnly ?? this.inviteOnly,
      allowPostApproval: allowPostApproval ?? this.allowPostApproval,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      membersCount: membersCount ?? this.membersCount,
      isOwner: isOwner ?? this.isOwner,
      isMember: isMember ?? this.isMember,
      myRole: myRole ?? this.myRole,
      canJoin: canJoin ?? this.canJoin,
      canLeave: canLeave ?? this.canLeave,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'owner_id': ownerId,
      'name': name,
      'description': description,
      'privacy_level': privacyLevel,
      'cover_photo_url': coverPhotoUrl,
      'avatar_url': avatarUrl,
      'category': category,
      'location': location,
      'tags': tags,
      'rules': rules,
      'invite_only': inviteOnly,
      'allow_post_approval': allowPostApproval,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'members_count': membersCount,
      'is_owner': isOwner,
      'is_member': isMember,
      'my_role': myRole,
      'can_join': canJoin,
      'can_leave': canLeave,
    };
  }
}
