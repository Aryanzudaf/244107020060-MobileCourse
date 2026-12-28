import '../../../../core/failures.dart';
import '../entities/announcement.dart';

/// Kontrak pembacaan pengumuman yang dibutuhkan domain.
/// Implementasi (in-memory/remote) hidup di `data`.
abstract class AnnouncementRepository {
  Future<({Announcement? announcement, Failure? failure})> getAnnouncement(
    String id,
  );

  /// Semua pengumuman untuk daftar/pencarian. Record yang sama: sukses
  /// membawa `items`, gagal membawa `failure` (tanpa exception).
  Future<({List<Announcement>? items, Failure? failure})> listAnnouncements();
}
