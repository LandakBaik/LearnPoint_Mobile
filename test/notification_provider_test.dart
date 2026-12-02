import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:learnpoint_mobile/features/siswa/dashboard/models/notification_model.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/providers/notification_provider.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/screens/notifikasi_screen.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/services/notification_service.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/widgets/dashboard_header_widget.dart';
import 'package:learnpoint_mobile/features/siswa/profile/models/student_profile_model.dart';

class _FakeNotificationService extends NotificationService {
  _FakeNotificationService({List<NotificationModel>? initialItems})
      : items = List<NotificationModel>.from(initialItems ?? _defaultItems());

  final List<NotificationModel> items;
  bool shouldFailDelete = false;
  bool shouldFailClearRead = false;
  bool shouldFailClearAll = false;

  static List<NotificationModel> _defaultItems() => [
        const NotificationModel(
          id: '1',
          title: 'Tugas baru',
          message: 'Kerjakan tugas Matematika halaman 12.',
          type: 'tugas_baru',
          url: '/siswa/tugas/1',
          data: {'id_referensi': 1},
          isRead: false,
          timeAgo: '5 menit lalu',
        ),
        const NotificationModel(
          id: '2',
          title: 'Materi baru',
          message: 'Materi IPA Bab 3 telah dipublikasikan.',
          type: 'materi_baru',
          url: '/siswa/mapel/2',
          data: {'id_referensi': 2},
          isRead: false,
          timeAgo: '1 jam lalu',
        ),
        const NotificationModel(
          id: '3',
          title: 'Nilai tugas keluar',
          message: 'Tugas Bahasa Indonesia sudah dinilai.',
          type: 'nilai_tugas',
          url: '/siswa/tugas/3',
          data: {'id_referensi': 3},
          isRead: true,
          timeAgo: 'Kemarin',
        ),
      ];

  @override
  Future<NotificationPage> fetch({int page = 1, int perPage = 20}) async {
    final unread = items.where((item) => !item.isRead).length;
    final read = items.where((item) => item.isRead).length;
    return NotificationPage(
      items: List<NotificationModel>.from(items),
      currentPage: page,
      lastPage: 1,
      unreadCount: unread,
      totalCount: items.length,
      readCount: read,
    );
  }

  @override
  Future<int> fetchUnreadCount() async =>
      items.where((item) => !item.isRead).length;

  @override
  Future<NotificationModel> markAsRead(String id) async {
    final index = items.indexWhere((item) => item.id == id);
    if (index < 0) throw const NotificationException('Notifikasi tidak ditemukan.');
    items[index] = items[index].copyWith(isRead: true);
    return items[index];
  }

  @override
  Future<void> markAllAsRead() async {
    for (var i = 0; i < items.length; i++) {
      items[i] = items[i].copyWith(isRead: true);
    }
  }

  @override
  Future<void> deleteNotification(String id) async {
    if (shouldFailDelete) {
      throw const NotificationException('Gagal menghapus dari server.');
    }
    items.removeWhere((item) => item.id == id);
  }

  @override
  Future<int> clearRead() async {
    if (shouldFailClearRead) {
      throw const NotificationException('Gagal membersihkan yang sudah dibaca.');
    }
    final before = items.length;
    items.removeWhere((item) => item.isRead);
    return before - items.length;
  }

  @override
  Future<void> clearAll() async {
    if (shouldFailClearAll) {
      throw const NotificationException('Gagal menghapus semua notifikasi.');
    }
    items.clear();
  }
}

void main() {
  group('NotificationProvider', () {
    test('loads notifications and marks single/all as read', () async {
      final service = _FakeNotificationService();
      final provider = NotificationProvider(service: service);

      await provider.load();
      expect(provider.notifications.length, 3);
      expect(provider.unreadCount, 2);
      expect(provider.readCount, 1);
      expect(provider.totalCount, 3);
      expect(provider.hasUnread, isTrue);
      expect(provider.hasRead, isTrue);

      await provider.markAsRead('1');
      expect(provider.unreadCount, 1);
      expect(provider.readCount, 2);

      await provider.markAllAsRead();
      expect(provider.unreadCount, 0);
      expect(provider.readCount, 3);
      expect(provider.hasUnread, isFalse);
    });

    test('deletes single notification and rolls back on failure', () async {
      final service = _FakeNotificationService();
      final provider = NotificationProvider(service: service);
      await provider.load();

      // Hapus notifikasi belum dibaca ('1')
      final deletedUnread = await provider.deleteNotification('1');
      expect(deletedUnread, isTrue);
      expect(provider.notifications.map((e) => e.id).toList(), ['2', '3']);
      expect(provider.unreadCount, 1);
      expect(provider.readCount, 1);
      expect(provider.totalCount, 2);

      // Gagal menghapus notifikasi -> rollback state
      service.shouldFailDelete = true;
      final failed = await provider.deleteNotification('2');
      expect(failed, isFalse);
      expect(provider.notifications.map((e) => e.id).toList(), ['2', '3']);
      expect(provider.unreadCount, 1);
      expect(provider.totalCount, 2);
      expect(provider.error, 'Gagal menghapus dari server.');
    });

    test('clears read notifications and supports rollback on failure', () async {
      final service = _FakeNotificationService();
      final provider = NotificationProvider(service: service);
      await provider.load();

      service.shouldFailClearRead = true;
      final failedCount = await provider.clearRead();
      expect(failedCount, isNull);
      expect(provider.notifications.length, 3);
      expect(provider.readCount, 1);

      service.shouldFailClearRead = false;
      final deletedCount = await provider.clearRead();
      expect(deletedCount, 1);
      expect(provider.notifications.map((e) => e.id).toList(), ['1', '2']);
      expect(provider.readCount, 0);
      expect(provider.unreadCount, 2);
      expect(provider.totalCount, 2);
    });

    test('clears all notifications and supports rollback on failure', () async {
      final service = _FakeNotificationService();
      final provider = NotificationProvider(service: service);
      await provider.load();

      service.shouldFailClearAll = true;
      final failed = await provider.clearAll();
      expect(failed, isFalse);
      expect(provider.notifications.length, 3);
      expect(provider.unreadCount, 2);

      service.shouldFailClearAll = false;
      final cleared = await provider.clearAll();
      expect(cleared, isTrue);
      expect(provider.notifications, isEmpty);
      expect(provider.unreadCount, 0);
      expect(provider.readCount, 0);
      expect(provider.totalCount, 0);
      expect(provider.hasNotifications, isFalse);
    });
  });

  group('NotificationScreen delete interactions', () {
    Widget buildTestApp(NotificationProvider provider) {
      return ChangeNotifierProvider<NotificationProvider>.value(
        value: provider,
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: Column(
                  children: [
                    DashboardHeaderWidget(
                      profile: const StudentProfileModel.empty(),
                      onNotificationTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const NotificationScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
    }

    testWidgets('deletes single notification via button and updates header badge', (
      tester,
    ) async {
      final service = _FakeNotificationService();
      final provider = NotificationProvider(service: service);
      await provider.load();

      await tester.pumpWidget(buildTestApp(provider));
      expect(find.text('2'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.notifications_none_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Tugas baru'), findsOneWidget);
      expect(find.text('Materi baru'), findsOneWidget);

      // Tap tombol hapus pada item pertama ('Tugas baru')
      await tester.tap(find.byTooltip('Hapus notifikasi').first);
      await tester.pumpAndSettle();

      expect(find.text('Hapus notifikasi?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Tugas baru'), findsNothing);
      expect(find.text('Notifikasi berhasil dihapus.'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('deletes single notification by swiping left', (tester) async {
      final service = _FakeNotificationService();
      final provider = NotificationProvider(service: service);
      await provider.load();

      await tester.pumpWidget(
        ChangeNotifierProvider<NotificationProvider>.value(
          value: provider,
          child: const MaterialApp(home: NotificationScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(find.text('Materi baru'), const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(find.text('Materi baru'), findsNothing);
      expect(find.text('Notifikasi berhasil dihapus.'), findsOneWidget);
      expect(provider.unreadCount, 1);
    });

    testWidgets('clears read and clears all notifications via menu', (
      tester,
    ) async {
      final service = _FakeNotificationService();
      final provider = NotificationProvider(service: service);
      await provider.load();

      await tester.pumpWidget(
        ChangeNotifierProvider<NotificationProvider>.value(
          value: provider,
          child: const MaterialApp(home: NotificationScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Hapus yang sudah dibaca
      await tester.tap(find.byTooltip('Opsi hapus notifikasi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus sudah dibaca'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Nilai tugas keluar'), findsNothing);
      expect(find.text('Tugas baru'), findsOneWidget);

      // Hapus semua notifikasi
      await tester.tap(find.byTooltip('Opsi hapus notifikasi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus semua'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus Semua'));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada notifikasi'), findsOneWidget);
      expect(provider.notifications, isEmpty);
    });
  });
}
