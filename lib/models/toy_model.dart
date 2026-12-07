import 'toy_image_model.dart';
import 'category_model.dart';
import 'user_model.dart';

class ToyModel {
  final int toyId;
  final int ownerUserId;
  final String toyName;
  final String? toyDescription;
  final int? categoryId;
  final int? desiredCategoryId;
  final int? conditionStatus;
  final double? value;

  /// Listed for exchange in contacts' catalogs. Unlisted toys are only in "my toys".
  final bool isListed;

  /// Exchange types the owner accepts: 'permanent' | 'temporary' | 'any' (requester chooses).
  final String exchangeType;

  /// Owner only: who can see the toy, 'all' | 'except' | 'only' (null for other viewers).
  final String? visibility;

  /// Owner only: contacts left out ('except') or shared with ('only').
  final List<int> visibilityUserIds;

  /// Who has the toy right now; differs from the owner during a temporary exchange.
  final int currentHolderUserId;
  final bool isOnLoan;

  // Only filled on detail / catalog / profile views.
  final int priorityCount;
  final bool isPrioritizedByMe;
  final bool hasPendingGift;

  // Nested / joined data returned by the API
  final UserModel? owner;
  final UserModel? currentHolder;
  final CategoryModel? category;
  final CategoryModel? desiredCategory;
  final List<ToyImageModel> images;

  const ToyModel({
    required this.toyId,
    required this.ownerUserId,
    required this.toyName,
    this.toyDescription,
    this.categoryId,
    this.desiredCategoryId,
    this.conditionStatus,
    this.value,
    this.isListed = true,
    this.exchangeType = 'any',
    this.visibility,
    this.visibilityUserIds = const [],
    int? currentHolderUserId,
    this.isOnLoan = false,
    this.priorityCount = 0,
    this.isPrioritizedByMe = false,
    this.hasPendingGift = false,
    this.owner,
    this.currentHolder,
    this.category,
    this.desiredCategory,
    this.images = const [],
  }) : currentHolderUserId = currentHolderUserId ?? ownerUserId;

  factory ToyModel.fromJson(Map<String, dynamic> json) {
    final ownerId = json['owner_user_id'] as int;
    return ToyModel(
      toyId: json['toy_id'] as int,
      ownerUserId: ownerId,
      toyName: json['toy_name'] as String,
      toyDescription: json['toy_description'] as String?,
      categoryId: json['category_id'] as int?,
      desiredCategoryId: json['desired_category_id'] as int?,
      conditionStatus: json['condition_status'] as int?,
      value: json['value'] != null ? (json['value'] as num).toDouble() : null,
      isListed: json['is_listed'] as bool? ?? true,
      exchangeType: json['exchange_type'] as String? ?? 'any',
      visibility: json['visibility'] as String?,
      visibilityUserIds: (json['visibility_user_ids'] as List?)?.map((e) => e as int).toList() ?? const [],
      currentHolderUserId: json['current_holder_user_id'] as int? ?? ownerId,
      isOnLoan: json['is_on_loan'] as bool? ?? false,
      priorityCount: json['priority_count'] as int? ?? 0,
      isPrioritizedByMe: json['is_prioritized_by_me'] as bool? ?? false,
      hasPendingGift: json['has_pending_gift'] as bool? ?? false,
      owner: json['owner'] != null
          ? UserModel.fromJson(json['owner'] as Map<String, dynamic>)
          : null,
      currentHolder: json['current_holder'] != null
          ? UserModel.fromJson(json['current_holder'] as Map<String, dynamic>)
          : null,
      category: json['category'] != null
          ? CategoryModel.fromJson(json['category'] as Map<String, dynamic>)
          : null,
      desiredCategory: json['desired_category'] != null
          ? CategoryModel.fromJson(json['desired_category'] as Map<String, dynamic>)
          : null,
      images: json['images'] != null
          ? (json['images'] as List)
              .map((e) => ToyImageModel.fromJson(e as Map<String, dynamic>))
              .toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() => {
        'toy_id': toyId,
        'owner_user_id': ownerUserId,
        'toy_name': toyName,
        'toy_description': toyDescription,
        'category_id': categoryId,
        'desired_category_id': desiredCategoryId,
        'condition_status': conditionStatus,
        'value': value,
        'is_listed': isListed,
        'exchange_type': exchangeType,
      };

  /// True when the owner fixed the exchange type, so the requester cannot choose.
  bool get hasFixedExchangeType => exchangeType != 'any';

  String? get primaryImageUrl => images.isNotEmpty ? images.first.imageUrl : null;

  /// True when [userId] holds this toy on loan but doesn't own it.
  bool isBorrowedBy(int? userId) =>
      userId != null && isOnLoan && currentHolderUserId == userId && ownerUserId != userId;
}
