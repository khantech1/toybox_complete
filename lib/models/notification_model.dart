class NotificationModel {
  final int notificationId;
  final String type;
  final String title;
  final String? body;
  final int? toyId;
  final int? requestId;
  final int? giftId;
  final int? actorUserId;
  final bool isRead;
  final DateTime createdAt;

  const NotificationModel({
    required this.notificationId,
    required this.type,
    required this.title,
    required this.isRead,
    required this.createdAt,
    this.body,
    this.toyId,
    this.requestId,
    this.giftId,
    this.actorUserId,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      notificationId: json['notification_id'] as int,
      type: json['type'] as String,
      title: json['title'] as String,
      body: json['body'] as String?,
      toyId: json['toy_id'] as int?,
      requestId: json['request_id'] as int?,
      giftId: json['gift_id'] as int?,
      actorUserId: json['actor_user_id'] as int?,
      isRead: json['is_read'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  NotificationModel markedRead() => NotificationModel(
        notificationId: notificationId,
        type: type,
        title: title,
        body: body,
        toyId: toyId,
        requestId: requestId,
        giftId: giftId,
        actorUserId: actorUserId,
        isRead: true,
        createdAt: createdAt,
      );
}
