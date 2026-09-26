import 'user_model.dart';

class PriorityEntryModel {
  final int position;
  final UserModel user;
  final DateTime createdAt;

  /// The toy owner has this user in contacts, so they can gift to them.
  final bool isContact;

  const PriorityEntryModel({
    required this.position,
    required this.user,
    required this.createdAt,
    required this.isContact,
  });

  factory PriorityEntryModel.fromJson(Map<String, dynamic> json) {
    return PriorityEntryModel(
      position: json['position'] as int,
      user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
      createdAt: DateTime.parse(json['created_at'] as String),
      isContact: json['is_contact'] as bool? ?? false,
    );
  }
}
