import '../models/gift_model.dart';
import '../utils/constants.dart';
import 'api_client.dart';

class GiftsApi {
  GiftsApi._();

  static Future<GiftModel> create({
    required int toyId,
    required int toUserId,
    String? message,
    int? childId,
  }) async {
    final data = await ApiClient.post(AppConstants.gifts, {
      'toy_id': toyId,
      'to_user_id': toUserId,
      if (message != null && message.isNotEmpty) 'message': message,
      'child_id': ?childId,
    });
    return GiftModel.fromJson(data['gift'] as Map<String, dynamic>);
  }

  /// [direction]: 'incoming' | 'outgoing' | null (both).
  static Future<List<GiftModel>> getAll({String? direction, String? status}) async {
    final params = <String, String>{};
    if (direction != null) params['direction'] = direction;
    if (status != null) params['status'] = status;
    final data = await ApiClient.get(AppConstants.gifts, params: params);
    return (data as List)
        .map((e) => GiftModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<GiftModel> getById(int giftId) async {
    final data = await ApiClient.get('${AppConstants.gifts}/$giftId');
    return GiftModel.fromJson(data as Map<String, dynamic>);
  }

  static Future<GiftModel> accept(int giftId) => _put('$giftId/accept');
  static Future<GiftModel> decline(int giftId, {required String reason}) =>
      _put('$giftId/decline', {'reason': reason});
  static Future<GiftModel> cancel(int giftId) => _put('$giftId/cancel');

  static Future<GiftModel> _put(String path, [Map<String, dynamic> body = const {}]) async {
    final data = await ApiClient.put('${AppConstants.gifts}/$path', body);
    return GiftModel.fromJson(data['gift'] as Map<String, dynamic>);
  }
}
