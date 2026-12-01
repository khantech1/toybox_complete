import '../models/exchange_request_model.dart';
import '../utils/constants.dart';
import 'api_client.dart';

class ExchangeRequestsApi {
  ExchangeRequestsApi._();

  /// [status] may be a single status or comma-separated list.
  /// [direction]: 'incoming' | 'outgoing' | 'all' (backend defaults to incoming for pending).
  static Future<List<ExchangeRequestModel>> getAll({String? status, String? direction}) async {
    final params = <String, String>{};
    if (status != null) params['status'] = status;
    if (direction != null) params['direction'] = direction;
    final data = await ApiClient.get(AppConstants.exchangeRequests, params: params);
    return (data as List)
        .map((e) => ExchangeRequestModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<ExchangeRequestModel> getById(int requestId) async {
    final data = await ApiClient.get('${AppConstants.exchangeRequests}/$requestId');
    return ExchangeRequestModel.fromJson(data as Map<String, dynamic>);
  }

  /// Create an exchange request. For a temporary exchange pass [returnDueAt];
  /// it is sent as UTC.
  static Future<ExchangeRequestModel> create({
    required List<int> requestedToyIds,
    required List<int> offeredToyIds,
    String? message,
    bool temporary = false,
    DateTime? returnDueAt,
  }) async {
    final data = await ApiClient.post(
      AppConstants.exchangeRequests,
      {
        'requested_toy_ids': requestedToyIds,
        'offered_toy_ids': offeredToyIds,
        if (message != null && message.isNotEmpty) 'message': message,
        'exchange_type': temporary ? 'temporary' : 'permanent',
        if (temporary && returnDueAt != null)
          'return_due_at': returnDueAt.toUtc().toIso8601String(),
      },
    );
    return ExchangeRequestModel.fromJson(
      data['exchange_request'] as Map<String, dynamic>,
    );
  }

  static Future<ExchangeRequestModel> accept(int requestId) =>
      _put('$requestId/accept');

  /// Declines (receiver, [reason] required) or cancels (initiator) a pending request.
  static Future<ExchangeRequestModel> decline(int requestId, {String? reason}) =>
      _put('$requestId/decline', {'reason': ?reason});

  /// Confirms the toys of a temporary exchange were returned.
  static Future<ExchangeRequestModel> confirmReturn(int requestId) =>
      _put('$requestId/confirm-return');

  static Future<ExchangeRequestModel> _put(String path, [Map<String, dynamic> body = const {}]) async {
    final data = await ApiClient.put('${AppConstants.exchangeRequests}/$path', body);
    return ExchangeRequestModel.fromJson(
      data['exchange_request'] as Map<String, dynamic>,
    );
  }
}
