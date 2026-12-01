import 'exchange_request_toy_model.dart';
import 'user_model.dart';

/// status: 'pending' | 'declined' | 'completed' | 'active_loan' | 'returned'
/// exchangeType: 'permanent' | 'temporary'
class ExchangeRequestModel {
  final int requestId;
  final int initiatorUserId;
  final int? receiverUserId;
  final String status;
  final String exchangeType;
  final DateTime createdAt;
  final String? message;

  /// Why the receiver declined (or why the request was closed automatically).
  final String? declineReason;
  final DateTime? returnDueAt;
  final DateTime? loanStartedAt;
  final DateTime? returnedAt;
  final bool returnConfirmedByInitiator;
  final bool returnConfirmedByReceiver;
  final bool isOverdue;

  // Nested data
  final UserModel? initiator;
  final UserModel? receiver;
  final List<ExchangeRequestToyModel> toys;
  final double requestedTotalValue;
  final double offeredTotalValue;

  const ExchangeRequestModel({
    required this.requestId,
    required this.initiatorUserId,
    required this.status,
    required this.createdAt,
    this.receiverUserId,
    this.exchangeType = 'permanent',
    this.message,
    this.declineReason,
    this.returnDueAt,
    this.loanStartedAt,
    this.returnedAt,
    this.returnConfirmedByInitiator = false,
    this.returnConfirmedByReceiver = false,
    this.isOverdue = false,
    this.initiator,
    this.receiver,
    this.toys = const [],
    this.requestedTotalValue = 0,
    this.offeredTotalValue = 0,
  });

  static DateTime? _date(dynamic v) => v != null ? DateTime.parse(v as String) : null;

  factory ExchangeRequestModel.fromJson(Map<String, dynamic> json) {
    final toys = json['toys'] != null
        ? (json['toys'] as List)
            .map((e) => ExchangeRequestToyModel.fromJson(e as Map<String, dynamic>))
            .toList()
        : <ExchangeRequestToyModel>[];

    return ExchangeRequestModel(
      requestId: json['request_id'] as int,
      initiatorUserId: json['initiator_user_id'] as int,
      receiverUserId: json['receiver_user_id'] as int?,
      status: json['status'] as String,
      exchangeType: json['exchange_type'] as String? ?? 'permanent',
      createdAt: DateTime.parse(json['created_at'] as String),
      message: json['message'] as String?,
      declineReason: json['decline_reason'] as String?,
      returnDueAt: _date(json['return_due_at']),
      loanStartedAt: _date(json['loan_started_at']),
      returnedAt: _date(json['returned_at']),
      returnConfirmedByInitiator: json['return_confirmed_by_initiator'] as bool? ?? false,
      returnConfirmedByReceiver: json['return_confirmed_by_receiver'] as bool? ?? false,
      isOverdue: json['is_overdue'] as bool? ?? false,
      initiator: json['initiator'] != null
          ? UserModel.fromJson(json['initiator'] as Map<String, dynamic>)
          : null,
      receiver: json['receiver'] != null
          ? UserModel.fromJson(json['receiver'] as Map<String, dynamic>)
          : null,
      toys: toys,
      requestedTotalValue: json['requested_total_value'] != null
          ? (json['requested_total_value'] as num).toDouble()
          : toys.where((t) => t.isRequested).fold(0.0, (s, t) => s + t.effectiveValue),
      offeredTotalValue: json['offered_total_value'] != null
          ? (json['offered_total_value'] as num).toDouble()
          : toys.where((t) => t.isOffered).fold(0.0, (s, t) => s + t.effectiveValue),
    );
  }

  Map<String, dynamic> toJson() => {
        'request_id': requestId,
        'initiator_user_id': initiatorUserId,
        'status': status,
        'created_at': createdAt.toIso8601String(),
        'message': message,
      };

  bool get isPending => status == 'pending';
  bool get isCompleted => status == 'completed';
  bool get isDeclined => status == 'declined';
  bool get isActiveLoan => status == 'active_loan';
  bool get isReturned => status == 'returned';
  bool get isTemporary => exchangeType == 'temporary';

  List<ExchangeRequestToyModel> get requestedToys =>
      toys.where((t) => t.isRequested).toList();

  List<ExchangeRequestToyModel> get offeredToys =>
      toys.where((t) => t.isOffered).toList();

  bool isInitiator(int? userId) => userId != null && userId == initiatorUserId;

  /// The other party from [userId]'s point of view.
  UserModel? partnerFor(int? userId) => isInitiator(userId) ? receiver : initiator;

  bool returnConfirmedBy(int? userId) =>
      isInitiator(userId) ? returnConfirmedByInitiator : returnConfirmedByReceiver;
}
