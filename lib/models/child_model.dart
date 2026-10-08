import 'user_model.dart';

class ChildModel {
  final int childId;
  final int parentUserId;
  final String name;

  /// Calendar date only (no time zone).
  final DateTime birthDate;
  final String? interests;
  final bool isVisibleToContacts;

  /// Set when listing other people's children (upcoming birthdays).
  final UserModel? parent;

  const ChildModel({
    required this.childId,
    required this.parentUserId,
    required this.name,
    required this.birthDate,
    this.interests,
    this.isVisibleToContacts = true,
    this.parent,
  });

  factory ChildModel.fromJson(Map<String, dynamic> json) {
    final parts = (json['birth_date'] as String).split('-').map(int.parse).toList();
    return ChildModel(
      childId: json['child_id'] as int,
      parentUserId: json['parent_user_id'] as int,
      name: json['name'] as String,
      birthDate: DateTime(parts[0], parts[1], parts[2]),
      interests: json['interests'] as String?,
      isVisibleToContacts: json['is_visible_to_contacts'] as bool? ?? true,
      parent: json['parent'] != null
          ? UserModel.fromJson(json['parent'] as Map<String, dynamic>)
          : null,
    );
  }

  static String formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // Birthday maths in the device's local calendar.

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  /// Feb 29 birthdays fall on Feb 28 in non-leap years.
  DateTime _birthdayIn(int year) {
    final leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
    if (birthDate.month == 2 && birthDate.day == 29 && !leap) return DateTime(year, 2, 28);
    return DateTime(year, birthDate.month, birthDate.day);
  }

  DateTime get nextBirthday {
    final today = _today();
    final thisYear = _birthdayIn(today.year);
    return thisYear.isBefore(today) ? _birthdayIn(today.year + 1) : thisYear;
  }

  int get daysUntilBirthday => nextBirthday.difference(_today()).inDays;

  int get age {
    final today = _today();
    var a = today.year - birthDate.year;
    if (_birthdayIn(today.year).isAfter(today)) a--;
    return a < 0 ? 0 : a;
  }

  int get turningAge => nextBirthday.year - birthDate.year;

  bool get isBirthdayToday => daysUntilBirthday == 0;

  String get ageLabel {
    if (age >= 1) return '$age ${age == 1 ? 'year' : 'years'} old';
    final months = (_today().difference(birthDate).inDays / 30.44).floor();
    return '$months ${months == 1 ? 'month' : 'months'} old';
  }

  String get countdownLabel {
    final d = daysUntilBirthday;
    if (d == 0) return 'Birthday today! 🎂';
    if (d == 1) return 'Turns $turningAge tomorrow';
    return 'Turns $turningAge in $d days';
  }
}
