import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:learnpoint_mobile/core/utils/notification_navigator.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/models/notification_model.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/providers/notification_provider.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMoreIfNeeded);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().load(refresh: true);
    });
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_loadMoreIfNeeded)
      ..dispose();
    super.dispose();
  }

  void _loadMoreIfNeeded() {
    if (_scrollController.position.extentAfter < 240) {
      context.read<NotificationProvider>().loadMore();
    }
  }

  Future<void> _open(NotificationModel notification) async {
    await context.read<NotificationProvider>().markAsRead(notification.id);
    if (!mounted) return;
    await NotificationNavigator.openFromModel(context, notification);
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? const Color(0xFFDC2626) : null,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<bool> _confirmDialog({
    required String title,
    required String content,
    String confirmLabel = 'Hapus',
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _deleteSingle(
    NotificationModel notification, {
    bool askConfirmation = false,
  }) async {
    if (askConfirmation) {
      final confirmed = await _confirmDialog(
        title: 'Hapus notifikasi?',
        content: 'Notifikasi "${notification.title}" akan dihapus permanen.',
      );
      if (!confirmed || !mounted) return;
    }

    final provider = context.read<NotificationProvider>();
    final success = await provider.deleteNotification(notification.id);
    if (!mounted) return;
    if (success) {
      _showSnackBar('Notifikasi berhasil dihapus.');
    } else {
      _showSnackBar(
        provider.error ?? 'Gagal menghapus notifikasi.',
        isError: true,
      );
    }
  }

  Future<void> _clearReadNotifications() async {
    final confirmed = await _confirmDialog(
      title: 'Hapus yang sudah dibaca?',
      content:
          'Semua notifikasi yang sudah dibaca akan dihapus. Notifikasi yang belum dibaca tetap disimpan.',
    );
    if (!confirmed || !mounted) return;

    final provider = context.read<NotificationProvider>();
    final deletedCount = await provider.clearRead();
    if (!mounted) return;
    if (deletedCount != null) {
      _showSnackBar(
        deletedCount > 0
            ? '$deletedCount notifikasi yang sudah dibaca berhasil dihapus.'
            : 'Tidak ada notifikasi yang sudah dibaca untuk dihapus.',
      );
    } else {
      _showSnackBar(
        provider.error ?? 'Gagal menghapus notifikasi yang sudah dibaca.',
        isError: true,
      );
    }
  }

  Future<void> _clearAllNotifications() async {
    final confirmed = await _confirmDialog(
      title: 'Hapus semua notifikasi?',
      content:
          'Seluruh riwayat notifikasi Anda (termasuk yang belum dibaca) akan dihapus permanen.',
      confirmLabel: 'Hapus Semua',
    );
    if (!confirmed || !mounted) return;

    final provider = context.read<NotificationProvider>();
    final success = await provider.clearAll();
    if (!mounted) return;
    if (success) {
      _showSnackBar('Semua riwayat notifikasi berhasil dihapus.');
    } else {
      _showSnackBar(
        provider.error ?? 'Gagal menghapus semua notifikasi.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final notifications = provider.notifications;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Notifikasi', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFF8FAFC),
        surfaceTintColor: Colors.transparent,
        actions: [
          if (provider.hasUnread)
            TextButton.icon(
              onPressed: provider.isMutating ? null : () => provider.markAllAsRead(),
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: const Text('Tandai dibaca'),
            ),
          if (provider.hasNotifications)
            PopupMenuButton<_NotificationMenuAction>(
              tooltip: 'Opsi hapus notifikasi',
              enabled: !provider.isMutating,
              onSelected: (action) {
                switch (action) {
                  case _NotificationMenuAction.clearRead:
                    _clearReadNotifications();
                  case _NotificationMenuAction.clearAll:
                    _clearAllNotifications();
                }
              },
              itemBuilder: (context) => [
                if (provider.hasRead)
                  const PopupMenuItem(
                    value: _NotificationMenuAction.clearRead,
                    child: Row(
                      children: [
                        Icon(Icons.cleaning_services_outlined, size: 18),
                        SizedBox(width: 10),
                        Expanded(child: Text('Hapus sudah dibaca')),
                      ],
                    ),
                  ),
                const PopupMenuItem(
                  value: _NotificationMenuAction.clearAll,
                  child: Row(
                    children: [
                      Icon(Icons.delete_sweep_outlined, size: 18, color: Color(0xFFDC2626)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Hapus semua',
                          style: TextStyle(color: Color(0xFFDC2626)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: _buildBody(provider, notifications),
    );
  }

  Widget _buildBody(
    NotificationProvider provider,
    List<NotificationModel> notifications,
  ) {
    if (provider.isLoading && notifications.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && notifications.isEmpty) {
      return _ErrorState(message: provider.error!, onRetry: provider.refresh);
    }
    if (notifications.isEmpty) {
      return RefreshIndicator(
        onRefresh: provider.refresh,
        child: ListView(children: const [SizedBox(height: 220), Center(child: Text('Belum ada notifikasi'))]),
      );
    }
    return RefreshIndicator(
      onRefresh: provider.refresh,
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: notifications.length + (provider.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == notifications.length) {
            return const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator()));
          }
          final notification = notifications[index];
          return Dismissible(
            key: ValueKey('notif-${notification.id}'),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Hapus',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.delete_outline_rounded, color: Colors.white, size: 26),
                ],
              ),
            ),
            onDismissed: (_) => _deleteSingle(notification),
            child: _NotificationCard(
              notification: notification,
              onTap: () => _open(notification),
              onDelete: () => _deleteSingle(notification, askConfirmation: true),
            ),
          );
        },
      ),
    );
  }
}

enum _NotificationMenuAction { clearRead, clearAll }

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final Future<void> Function() onRetry;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_rounded, size: 42, color: Color(0xFF64748B)),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ]),
        ),
      );
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.onTap,
    required this.onDelete,
  });
  final NotificationModel notification;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: notification.isRead ? Colors.white : const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: notification.isRead ? const Color(0xFFE2E8F0) : const Color(0xFFBFDBFE)),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(width: 44, height: 44, decoration: BoxDecoration(color: notification.backgroundColor, borderRadius: BorderRadius.circular(13)), child: Icon(notification.icon, color: notification.color)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          notification.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                    ),
                    if (!notification.isRead)
                      const Padding(
                        padding: EdgeInsets.only(left: 8, top: 7),
                        child: CircleAvatar(
                          radius: 4,
                          backgroundColor: Color(0xFF2563EB),
                        ),
                      ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: onDelete,
                      tooltip: 'Hapus notifikasi',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 32,
                        height: 32,
                      ),
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFFEF2F2),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(notification.message, style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF475569))),
                const SizedBox(height: 10),
                Text(notification.timeAgo, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Color(0xFF64748B))),
              ])),
            ]),
          ),
        ),
      );
}
