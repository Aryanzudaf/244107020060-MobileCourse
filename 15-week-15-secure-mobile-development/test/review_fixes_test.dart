import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcements_providers.dart';
import 'package:campus_notify/features/auth/domain/entities/auth_session.dart';
import 'package:campus_notify/features/auth/domain/repositories/auth_repository.dart';
import 'package:campus_notify/features/auth/domain/usecases/login.dart';
import 'package:campus_notify/features/push/domain/repositories/push_service.dart';
import 'package:campus_notify/features/push/presentation/providers/push_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repository yang melanggar kontrak: sukses tapi tanpa entity.
class _BrokenAnnouncementRepository implements AnnouncementRepository {
  @override
  Future<({Announcement? announcement, Failure? failure})> getAnnouncement(
    String id,
  ) async => (announcement: null, failure: null);

  @override
  Future<({List<Announcement>? items, Failure? failure})>
  listAnnouncements() async => (items: <Announcement>[], failure: null);
}

/// Push yang gagal total (mis. Firebase belum dikonfigurasi).
class _ThrowingPushService implements PushService {
  @override
  Future<String> requestPermission() async =>
      throw Exception('firebase belum siap');

  @override
  Future<void> initToken(Future<void> Function(String token) onToken) async =>
      throw Exception('firebase belum siap');

  @override
  Future<void> subscribeTopic(String topic) async {}

  @override
  Future<void> simulateIncoming(String route) async {}

  @override
  set onBanner(
    void Function(String title, String body, String route) handler,
  ) {}
}

/// Mencatat email yang benar-benar diterima repository.
class _RecordingAuthRepository implements AuthRepository {
  String? lastEmail;

  @override
  Future<({AuthSession? session, Failure? failure})> login({
    required String email,
    required String password,
  }) async {
    lastEmail = email;
    return (
      session: const AuthSession(access: 'a', refresh: 'r'),
      failure: null,
    );
  }

  @override
  Future<({String? access, Failure? failure})> refresh(
    String refreshToken,
  ) async => (access: 'a', failure: null);
}

void main() {
  test('Login memangkas spasi email sebelum memanggil repository', () async {
    final repo = _RecordingAuthRepository();
    final result = await Login(repo)
        .call(email: '  aryan@student.polinema.ac.id ', password: 'rahasia123');
    expect(result.failure, isNull);
    expect(repo.lastEmail, 'aryan@student.polinema.ac.id');
  });

  test('provider pengumuman tidak memakai null-assertion', () async {
    final container = ProviderContainer(
      overrides: [
        announcementRepositoryProvider.overrideWithValue(
          _BrokenAnnouncementRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(announcementProvider('1').future),
      throwsA(isA<LocalFailure>()),
    );
  });

  test(
    'setup push yang gagal tidak melempar (state jadi "tidak tersedia")',
    () async {
      final container = ProviderContainer(
        overrides: [
          pushServiceProvider.overrideWithValue(_ThrowingPushService()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(pushUiProvider.notifier).setup();

      expect(container.read(pushUiProvider).permission, 'tidak tersedia');
      expect(container.read(pushUiProvider).topic, '-');
    },
  );
}
