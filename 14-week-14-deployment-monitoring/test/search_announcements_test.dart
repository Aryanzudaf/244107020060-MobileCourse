import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/usecases/search_announcements.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const items = [
    Announcement(id: '1', title: 'Kuliah pengganti Senin', body: 'B1'),
    Announcement(id: '2', title: 'UTS Pemrograman Mobile', body: 'Lab 3'),
    Announcement(id: '3', title: 'Jadwal kuliah berubah', body: 'A2'),
  ];

  const search = SearchAnnouncements();

  test('query kosong mengembalikan semua pengumuman', () {
    expect(search(items, ''), hasLength(3));
  });

  test('query huruf kecil mencocokkan judul', () {
    final result = search(items, 'jadwal');
    expect(result, hasLength(1));
    expect(result.single.id, '3');
  });

  test('query huruf besar tetap mencocokkan (tidak case-sensitive)', () {
    expect(search(items, 'JADWAL'), hasLength(1));
  });

  test('query dengan spasi tepi diabaikan', () {
    expect(search(items, '  UTS  '), hasLength(1));
    expect(search(items, '   '), hasLength(3));
  });

  test('query tak cocok mengembalikan daftar kosong', () {
    expect(search(items, 'zzz-tak-ada'), isEmpty);
  });
}
