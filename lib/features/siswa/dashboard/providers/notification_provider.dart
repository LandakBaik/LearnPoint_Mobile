import 'package:flutter/foundation.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/models/notification_model.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/services/notification_service.dart';

/// State inbox, badge, dan sinkronisasi aksi notifikasi dengan API Laravel.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider({NotificationService? service})
      : _service = service ?? NotificationService();

  final NotificationService _service;
  final List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  int _readCount = 0;
  int _totalCount = 0;
  int _currentPage = 0;
  int _lastPage = 1;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isMutating = false;
  String? _error;

  List<NotificationModel> get notifications => List.unmodifiable(_notifications);
  int get unreadCount => _unreadCount;
  int get readCount => _readCount;
  int get totalCount => _totalCount;
  bool get hasUnread => unreadCount > 0;
  bool get hasRead => _readCount > 0 || _notifications.any((item) => item.isRead);
  bool get hasNotifications => _notifications.isNotEmpty || _totalCount > 0;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isMutating => _isMutating;
  bool get hasMore => _currentPage < _lastPage;
  String? get error => _error;

  Future<void> load({bool refresh = false}) async {
    if (_isLoading || (!refresh && _currentPage > 0)) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _service.fetch(page: 1);
      _notifications
        ..clear()
        ..addAll(result.items);
      _currentPage = result.currentPage;
      _lastPage = result.lastPage;
      _unreadCount = result.unreadCount;
      _totalCount = result.totalCount > 0 ? result.totalCount : result.items.length;
      _readCount = result.readCount > 0
          ? result.readCount
          : result.items.where((item) => item.isRead).length;
    } catch (e) {
      _error = _friendlyError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() => load(refresh: true);

  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || !hasMore) return;
    _isLoadingMore = true;
    notifyListeners();
    try {
      final result = await _service.fetch(page: _currentPage + 1);
      _notifications.addAll(result.items);
      _currentPage = result.currentPage;
      _lastPage = result.lastPage;
      _unreadCount = result.unreadCount;
      if (result.totalCount > 0) {
        _totalCount = result.totalCount;
        _readCount = result.readCount;
      }
    } catch (e) {
      _error = _friendlyError(e);
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> refreshUnreadCount() async {
    try {
      _unreadCount = await _service.fetchUnreadCount();
      notifyListeners();
    } catch (_) {
      // Badge lama tetap ditampilkan ketika perangkat sedang offline.
    }
  }

  Future<void> markAsRead(String id) async {
    final index = _notifications.indexWhere((item) => item.id == id);
    if (index < 0 || _notifications[index].isRead) return;
    final previous = _notifications[index];
    _notifications[index] = previous.copyWith(isRead: true);
    _unreadCount = (_unreadCount - 1).clamp(0, _unreadCount);
    _readCount++;
    notifyListeners();
    try {
      _notifications[index] = await _service.markAsRead(id);
      await refreshUnreadCount();
    } catch (e) {
      _notifications[index] = previous;
      _unreadCount++;
      _readCount = (_readCount - 1).clamp(0, _readCount);
      _error = _friendlyError(e);
      notifyListeners();
    }
  }

  Future<void> markAllAsRead() async {
    if (!hasUnread) return;
    final before = List<NotificationModel>.from(_notifications);
    final previousUnread = _unreadCount;
    final previousRead = _readCount;
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    _readCount = (_readCount + previousUnread)
        .clamp(0, _totalCount > 0 ? _totalCount : _notifications.length);
    _unreadCount = 0;
    notifyListeners();
    try {
      await _service.markAllAsRead();
    } catch (e) {
      _notifications
        ..clear()
        ..addAll(before);
      _unreadCount = previousUnread;
      _readCount = previousRead;
      _error = _friendlyError(e);
      notifyListeners();
    }
  }

  /// Menghapus satu notifikasi secara optimistik lalu menyinkronkan ke server.
  Future<bool> deleteNotification(String id) async {
    final index = _notifications.indexWhere((item) => item.id == id);
    if (index < 0) return false;

    final removed = _notifications[index];
    final previousUnread = _unreadCount;
    final previousRead = _readCount;
    final previousTotal = _totalCount;

    _notifications.removeAt(index);
    if (!removed.isRead) {
      _unreadCount = (_unreadCount - 1).clamp(0, _unreadCount);
    } else {
      _readCount = (_readCount - 1).clamp(0, _readCount);
    }
    _totalCount = (_totalCount - 1).clamp(0, _totalCount);
    _error = null;
    notifyListeners();

    try {
      await _service.deleteNotification(id);
      return true;
    } catch (e) {
      _notifications.insert(index.clamp(0, _notifications.length), removed);
      _unreadCount = previousUnread;
      _readCount = previousRead;
      _totalCount = previousTotal;
      _error = _friendlyError(e);
      notifyListeners();
      return false;
    }
  }

  /// Menghapus seluruh notifikasi yang sudah dibaca.
  Future<int?> clearRead() async {
    if (!hasRead || _isMutating) return 0;

    final before = List<NotificationModel>.from(_notifications);
    final previousRead = _readCount;
    final previousTotal = _totalCount;
    final removedLocalCount =
        _notifications.where((item) => item.isRead).length;

    _isMutating = true;
    _notifications.removeWhere((item) => item.isRead);
    final decremented = _readCount > 0 ? _readCount : removedLocalCount;
    _totalCount = (_totalCount - decremented).clamp(0, _totalCount);
    _readCount = 0;
    _error = null;
    notifyListeners();

    try {
      final deletedCount = await _service.clearRead();
      if (_notifications.isEmpty && hasMore) {
        _isMutating = false;
        await load(refresh: true);
      }
      return deletedCount;
    } catch (e) {
      _notifications
        ..clear()
        ..addAll(before);
      _readCount = previousRead;
      _totalCount = previousTotal;
      _error = _friendlyError(e);
      notifyListeners();
      return null;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  /// Menghapus seluruh riwayat notifikasi pengguna.
  Future<bool> clearAll() async {
    if (!hasNotifications || _isMutating) return true;

    final before = List<NotificationModel>.from(_notifications);
    final previousUnread = _unreadCount;
    final previousRead = _readCount;
    final previousTotal = _totalCount;
    final previousPage = _currentPage;
    final previousLastPage = _lastPage;

    _isMutating = true;
    _notifications.clear();
    _unreadCount = 0;
    _readCount = 0;
    _totalCount = 0;
    _currentPage = 1;
    _lastPage = 1;
    _error = null;
    notifyListeners();

    try {
      await _service.clearAll();
      return true;
    } catch (e) {
      _notifications
        ..clear()
        ..addAll(before);
      _unreadCount = previousUnread;
      _readCount = previousRead;
      _totalCount = previousTotal;
      _currentPage = previousPage;
      _lastPage = previousLastPage;
      _error = _friendlyError(e);
      notifyListeners();
      return false;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  /// Mengosongkan state notifikasi di memori saat logout atau sesi berakhir.
  void clear() {
    _notifications.clear();
    _unreadCount = 0;
    _readCount = 0;
    _totalCount = 0;
    _currentPage = 0;
    _lastPage = 1;
    _isLoading = false;
    _isLoadingMore = false;
    _isMutating = false;
    _error = null;
    notifyListeners();
  }

  String _friendlyError(Object error) => error is NotificationException
      ? error.message
      : 'Gagal memuat notifikasi. Silakan coba lagi.';
}
