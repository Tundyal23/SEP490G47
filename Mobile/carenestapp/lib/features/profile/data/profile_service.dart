import '../../../core/network/api_client.dart';
import '../models/profile_completeness.dart';

class ProfileService {
  ProfileService({ApiClient? client}) : client = client ?? ApiClient.shared;
  final ApiClient client;
  Future<ProfileCompleteness> completeness() async =>
      ProfileCompleteness.fromJson(
        Map<String, dynamic>.from(
          await client.request('GET', '/Profile/completeness') as Map,
        ),
      );
  Future<Map<String, dynamic>> profile() async =>
      Map<String, dynamic>.from(await client.request('GET', '/Profile') as Map);
  Future<Map<String, dynamic>> status() async => Map<String, dynamic>.from(
    await client.request('GET', '/Onboarding/status') as Map,
  );
  Future<void> savePersonal(Map<String, dynamic> data) =>
      client.request('PUT', '/Profile', body: data);

  Future<List<Map<String, dynamic>>> locations() async =>
      (await client.request('GET', '/address/location-tree') as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

  Future<String> uploadAvatar(ApiFile file) async =>
      await client.request('POST', '/Profile/upload-avatar', body: file)
          as String;

  Future<Map<String, dynamic>> caregiverOptions() async =>
      Map<String, dynamic>.from(
        await client.request('GET', '/Onboarding/caregiver/options') as Map,
      );

  Future<List<Map<String, dynamic>>> caregiverSkills() async =>
      (await client.request('GET', '/Onboarding/skills') as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

  Future<void> saveCaregiver(Map<String, dynamic> data) =>
      client.request('PUT', '/Onboarding/caregiver/profile', body: data);
  Future<void> saveCaregiverSkills(List<Map<String, dynamic>> skills) => client
      .request('PUT', '/Onboarding/caregiver/skills', body: {'skills': skills});
  Future<void> saveCaregiverSchedule(List<Map<String, dynamic>> availability) =>
      client.request(
        'PUT',
        '/Onboarding/caregiver/availability',
        body: {'availability': availability},
      );

  Future<void> saveFamily({required String description, required int count}) =>
      client.request(
        'PUT',
        '/onboarding/family/profile',
        body: {'familyDescription': description, 'numberOfElders': count},
      );

  Future<Map<String, dynamic>> saveElder(
    Map<String, dynamic> data, {
    String? id,
  }) async => Map<String, dynamic>.from(
    await client.request(
      id == null ? 'POST' : 'PUT',
      id == null ? '/Profile/elderly' : '/Profile/elderly/$id',
      body: data,
    ) as Map,
  );

  Future<void> deleteElder(String id) =>
      client.request('DELETE', '/Profile/elderly/$id');
}
