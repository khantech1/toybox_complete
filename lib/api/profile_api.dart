import 'dart:io';
import '../models/user_model.dart';
import '../models/child_model.dart';
import '../models/contact_model.dart';
import '../models/toy_model.dart';
import '../utils/constants.dart';
import '../utils/shared_prefs.dart';
import 'api_client.dart';

class ProfileApi {
  ProfileApi._();

  /// Get current user profile
  static Future<UserModel> getMe() async {
    final data = await ApiClient.get(AppConstants.profile);
    return UserModel.fromJson(data as Map<String, dynamic>);
  }

  /// Get any user profile by ID (email/phone only for contacts)
  static Future<UserModel> getById(int userId) async {
    final data = await ApiClient.get('${AppConstants.profile}/$userId');
    return UserModel.fromJson(data as Map<String, dynamic>);
  }

  /// Toys a user owns that the current user may see (listed and unlisted).
  static Future<List<ToyModel>> getUserToys(int userId) async {
    final data = await ApiClient.get('${AppConstants.profile}/$userId/toys');
    return (data as List)
        .map((e) => ToyModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Update current user profile (name, address)
  static Future<UserModel> update({String? name, String? address}) async {
    final data = await ApiClient.put(AppConstants.profile, {
      'name': ?name,
      'address': ?address,
    });
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    await SharedPrefs.saveUserName(user.name);
    return user;
  }

  /// Upload/change profile picture
  static Future<UserModel> uploadProfilePic(File image) async {
    final data = await ApiClient.uploadFile(
      '${AppConstants.profile}/photo',
      'profile_pic',
      image,
      {},
    );
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    if (user.profilePic != null) {
      await SharedPrefs.saveUserPhoto(user.profilePic);
    }
    return user;
  }

  // ── Children ───────────────────────────────────────────────────────────────

  static List<ChildModel> _children(dynamic data) => (data as List)
      .map((e) => ChildModel.fromJson(e as Map<String, dynamic>))
      .toList();

  static Future<List<ChildModel>> getMyChildren() async =>
      _children(await ApiClient.get('${AppConstants.profile}/children'));

  /// Another user's children that the current user is allowed to see.
  static Future<List<ChildModel>> getUserChildren(int userId) async =>
      _children(await ApiClient.get('${AppConstants.profile}/$userId/children'));

  /// Upcoming birthdays of contacts' children, soonest first.
  static Future<List<ChildModel>> getUpcomingBirthdays({int days = 30}) async =>
      _children(await ApiClient.get(
        '${AppConstants.contacts}/birthdays',
        params: {'days': days.toString()},
      ));

  static Map<String, dynamic> _childBody(
    String name,
    DateTime birthDate,
    String? interests,
    bool visible,
  ) =>
      {
        'name': name,
        'birth_date': ChildModel.formatDate(birthDate),
        'interests': (interests == null || interests.trim().isEmpty) ? null : interests.trim(),
        'is_visible_to_contacts': visible,
      };

  static Future<ChildModel> addChild({
    required String name,
    required DateTime birthDate,
    String? interests,
    bool isVisibleToContacts = true,
  }) async {
    final data = await ApiClient.post(
      '${AppConstants.profile}/children',
      _childBody(name, birthDate, interests, isVisibleToContacts),
    );
    return ChildModel.fromJson(data as Map<String, dynamic>);
  }

  static Future<ChildModel> updateChild({
    required int childId,
    required String name,
    required DateTime birthDate,
    String? interests,
    bool isVisibleToContacts = true,
  }) async {
    final data = await ApiClient.put(
      '${AppConstants.profile}/children/$childId',
      _childBody(name, birthDate, interests, isVisibleToContacts),
    );
    return ChildModel.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> deleteChild(int childId) =>
      ApiClient.delete('${AppConstants.profile}/children/$childId');

  // ── Contacts ───────────────────────────────────────────────────────────────

  static Future<List<ContactModel>> getContacts() async {
    final data = await ApiClient.get(AppConstants.contacts);
    return (data as List)
        .map((e) => ContactModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> addContact(int contactUserId) async {
    await ApiClient.post(AppConstants.contacts, {'contact_id': contactUserId});
  }

  static Future<void> removeContact(int contactUserId) async {
    await ApiClient.delete('${AppConstants.contacts}/$contactUserId');
  }

  static Future<List<ContactModel>> syncContacts(
    List<String> phoneNumbers,
  ) async {
    final data = await ApiClient.post(AppConstants.syncContacts, {
      'phoneNumbers': phoneNumbers,
    });

    return (data as List)
        .map((e) => ContactModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
