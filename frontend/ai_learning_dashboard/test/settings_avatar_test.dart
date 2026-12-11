import 'dart:typed_data';

import 'package:ai_learning_dashboard/controllers/settings_controller.dart';
import 'package:ai_learning_dashboard/models/api/student_profile_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settings_test_fixtures.dart';

void main() {
  test('uploads the avatar after saving the profile', () async {
    final repository = MemorySettingsRepository(
      profile: testStudentProfile(),
    );
    final controller = SettingsController(repository: repository);
    await controller.load();

    final saved = await controller.saveProfile(
      const StudentProfileInput(
        fullName: 'Samira El Amrani',
        email: 'samira@example.com',
        studentCode: 'STU-001',
      ),
      avatarBytes: Uint8List.fromList(<int>[0x89, 0x50, 0x4E, 0x47]),
      avatarFileName: 'photo.png',
    );

    expect(saved, isTrue);
    expect(repository.profileUpdateCount, 1);
    expect(repository.avatarUploadCount, 1);
    expect(controller.profile!.avatarUrl, endsWith('.png'));
  });

  test('does not upload an avatar when the profile save fails', () async {
    final repository = MemorySettingsRepository(
      profile: testStudentProfile(),
      profileSaveError: 'Serveur indisponible',
    );
    final controller = SettingsController(repository: repository);
    await controller.load();

    final saved = await controller.saveProfile(
      const StudentProfileInput(
        fullName: 'Samira El Amrani',
        email: 'samira@example.com',
      ),
      avatarBytes: Uint8List.fromList(<int>[0x89, 0x50, 0x4E, 0x47]),
      avatarFileName: 'photo.png',
    );

    expect(saved, isFalse);
    expect(repository.avatarUploadCount, 0);
    expect(controller.profileMutationError, 'Serveur indisponible');
  });
}
