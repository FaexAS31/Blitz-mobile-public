import 'user_model.dart';

enum MemberRole { member, admin }

class GroupMembershipModel {
  final int? id;
  final String? url;
  final String? user; // hyperlinked URL
  final String? group; // hyperlinked URL
  final MemberRole role;
  final DateTime? joinedAt;
  final UserModel? userDetail;

  const GroupMembershipModel({
    this.id,
    this.url,
    this.user,
    this.group,
    this.role = MemberRole.member,
    this.joinedAt,
    this.userDetail,
  });

  bool get isAdmin => role == MemberRole.admin;

  factory GroupMembershipModel.fromJson(Map<String, dynamic> json) {
    return GroupMembershipModel(
      id: json['id'] as int?,
      url: json['url'] as String?,
      user: json['user'] as String?,
      group: json['group'] as String?,
      role: json['role'] == 'admin' ? MemberRole.admin : MemberRole.member,
      joinedAt: json['joined_at'] != null
          ? DateTime.parse(json['joined_at'] as String)
          : null,
      userDetail: json['user_detail'] != null
          ? UserModel.fromJson(json['user_detail'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (user != null) 'user': user,
      if (group != null) 'group': group,
      'role': role.name,
    };
  }
}
