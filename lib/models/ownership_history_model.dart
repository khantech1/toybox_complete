import 'user_model.dart';

/// type: 'created' | 'exchange' | 'gift' | 'loan'
class OwnershipHistoryModel {
  final int historyId;
  final String type;
  final UserModel? user;
  final int? requestId;
  final int? giftId;
  final DateTime startedAt;
  final DateTime? endedAt;

  const OwnershipHistoryModel({
    required this.historyId,
    required this.type,
    required this.startedAt,
    this.user,
    this.requestId,
    this.giftId,
    this.endedAt,
  });

  factory OwnershipHistoryModel.fromJson(Map<String, dynamic> json) {
    return OwnershipHistoryModel(
      historyId: json['history_id'] as int,
      type: json['type'] as String,
      user: json['user'] != null
          ? UserModel.fromJson(json['user'] as Map<String, dynamic>)
          : null,
      requestId: json['request_id'] as int?,
      giftId: json['gift_id'] as int?,
      startedAt: DateTime.parse(json['started_at'] as String),
      endedAt: json['ended_at'] != null
          ? DateTime.parse(json['ended_at'] as String)
          : null,
    );
  }

  bool get isLoan => type == 'loan';
  bool get isCurrent => endedAt == null;
}
