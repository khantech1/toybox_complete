import 'toy_model.dart';
import 'user_model.dart';

/// status: 'pending' | 'accepted' | 'declined' | 'cancelled'
class GiftModel {
  final int giftId;
  final int toyId;
  final int fromUserId;
  final int toUserId;
  final String status;
  final String? message;

  /// Why the recipient declined.
  final String? declineReason;

  /// Set for birthday gifts to one of the recipient's children.
  final int? childId;
  final String? childName;
  final DateTime createdAt;
  final DateTime? respondedAt;
  final ToyModel? toy;
  final UserModel? fromUser;
  final UserModel? toUser;

  const GiftModel({
    required this.giftId,
    required this.toyId,
    required this.fromUserId,
    required this.toUserId,
    required this.status,
    required this.createdAt,
    this.message,
    this.declineReason,
    this.childId,
    this.childName,
    this.respondedAt,
    this.toy,
    this.fromUser,
    this.toUser,
  });

  factory GiftModel.fromJson(Map<String, dynamic> json) {
    return GiftModel(
      giftId: json['gift_id'] as int,
      toyId: json['toy_id'] as int,
      fromUserId: json['from_user_id'] as int,
      toUserId: json['to_user_id'] as int,
      status: json['status'] as String,
      message: json['message'] as String?,
      declineReason: json['decline_reason'] as String?,
      childId: json['child_id'] as int?,
      childName: json['child_name'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      respondedAt: json['responded_at'] != null
          ? DateTime.parse(json['responded_at'] as String)
          : null,
      toy: json['toy'] != null
          ? ToyModel.fromJson(json['toy'] as Map<String, dynamic>)
          : null,
      fromUser: json['from_user'] != null
          ? UserModel.fromJson(json['from_user'] as Map<String, dynamic>)
          : null,
      toUser: json['to_user'] != null
          ? UserModel.fromJson(json['to_user'] as Map<String, dynamic>)
          : null,
    );
  }

  bool get isPending => status == 'pending';
}
