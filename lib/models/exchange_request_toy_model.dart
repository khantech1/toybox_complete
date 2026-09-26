import 'toy_model.dart';

/// exchange_role: 'offered' | 'requested'
class ExchangeRequestToyModel {
  final int requestId;
  final int toyId;
  final String exchangeRole;
  final double? valueAtRequest;
  final ToyModel? toy;

  const ExchangeRequestToyModel({
    required this.requestId,
    required this.toyId,
    required this.exchangeRole,
    this.valueAtRequest,
    this.toy,
  });

  factory ExchangeRequestToyModel.fromJson(Map<String, dynamic> json) {
    return ExchangeRequestToyModel(
      requestId: json['request_id'] as int,
      toyId: json['toy_id'] as int,
      exchangeRole: json['exchange_role'] as String,
      valueAtRequest: json['value_at_request'] != null
          ? (json['value_at_request'] as num).toDouble()
          : null,
      toy: json['toy'] != null
          ? ToyModel.fromJson(json['toy'] as Map<String, dynamic>)
          : null,
    );
  }

  /// Value snapshot taken when the request was created, falling back to
  /// the toy's current value if the snapshot isn't available.
  double get effectiveValue => valueAtRequest ?? toy?.value ?? 0;

  Map<String, dynamic> toJson() => {
        'request_id': requestId,
        'toy_id': toyId,
        'exchange_role': exchangeRole,
      };

  bool get isOffered => exchangeRole == 'offered';
  bool get isRequested => exchangeRole == 'requested';
}
