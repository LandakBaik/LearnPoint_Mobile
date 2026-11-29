import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:learnpoint_mobile/features/siswa/mapel/widgets/mapel_skeleton_widget.dart';
import 'package:learnpoint_mobile/features/siswa/materi/data/materi_preferences_service.dart';
import 'package:learnpoint_mobile/features/siswa/materi/models/materi_model.dart';
import 'package:learnpoint_mobile/features/siswa/materi/screens/detail_materi_screen.dart';
import 'package:learnpoint_mobile/features/siswa/materi/widgets/materi_error_state_widget.dart';

enum _MateriFilterType { semua, disimpan, selesai }

class MateriListSectionWidget extends StatefulWidget {
  final String subjectName;
  final List<MateriItemModel> materiList;
  final Set<String> completedKeys;
  final Set<String> bookmarkedKeys;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final VoidCallback onMateriOpened;

  const MateriListSectionWidget({
    super.key,
    required this.subjectName,
    required this.materiList,
    required this.completedKeys,
    this.bookmarkedKeys = const {},
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.onMateriOpened,
  });

  @override
  State<MateriListSectionWidget> createState() =>
      _MateriListSectionWidgetState();
}

class _MateriListSectionWidgetState extends State<MateriListSectionWidget> {
  _MateriFilterType _activeFilter = _MateriFilterType.semua;

  bool _isItemCompleted(MateriItemModel item) {
    final itemKey = MateriPreferencesService.getMateriKey(
      widget.subjectName,
      item.judul,
      id: item.id,
    );
    final oldItemKey = MateriPreferencesService.getMateriKey(
      widget.subjectName,
      item.judul,
    );
    return widget.completedKeys.contains(itemKey) ||
        widget.completedKeys.contains(oldItemKey);
  }

  bool _isItemBookmarked(MateriItemModel item) {
    final itemKey = MateriPreferencesService.getMateriKey(
      widget.subjectName,
      item.judul,
      id: item.id,
    );
    final oldItemKey = MateriPreferencesService.getMateriKey(
      widget.subjectName,
      item.judul,
    );
    return widget.bookmarkedKeys.contains(itemKey) ||
        widget.bookmarkedKeys.contains(oldItemKey);
  }

  int get _bookmarkedCount =>
      widget.materiList.where(_isItemBookmarked).length;

  int get _completedCount =>
      widget.materiList.where(_isItemCompleted).length;

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return const DetailMapelListSkeletonWidget();
    }

    if (widget.errorMessage != null) {
      return Center(
        child: MateriErrorStateWidget(
          message: widget.errorMessage!,
          onRetry: widget.onRetry,
        ),
      );
    }

    if (widget.materiList.isEmpty) {
      return Center(
        child: MateriErrorStateWidget.empty(
          message: 'Guru belum mengunggah materi untuk mata pelajaran ini.',
          onRetry: widget.onRetry,
        ),
      );
    }

    final indexedEntries = <({int originalIndex, MateriItemModel item})>[];
    for (int i = 0; i < widget.materiList.length; i++) {
      final item = widget.materiList[i];
      if (_activeFilter == _MateriFilterType.disimpan &&
          !_isItemBookmarked(item)) {
        continue;
      }
      if (_activeFilter == _MateriFilterType.selesai &&
          !_isItemCompleted(item)) {
        continue;
      }
      indexedEntries.add((originalIndex: i, item: item));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Baris Filterisasi Materi: Semua, Disimpan (Bookmark), & Selesai
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              _buildFilterChip(
                type: _MateriFilterType.semua,
                label: 'Semua (${widget.materiList.length})',
                icon: Icons.grid_view_rounded,
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                type: _MateriFilterType.disimpan,
                label: 'Disimpan ($_bookmarkedCount)',
                icon: Icons.bookmark_rounded,
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                type: _MateriFilterType.selesai,
                label: 'Selesai ($_completedCount)',
                icon: Icons.check_circle_rounded,
              ),
            ],
          ),
        ),

        if (indexedEntries.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3EEFF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    _activeFilter == _MateriFilterType.disimpan
                        ? Icons.bookmark_border_rounded
                        : Icons.task_alt_rounded,
                    color: const Color(0xFF7B4AE2),
                    size: 26,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _activeFilter == _MateriFilterType.disimpan
                      ? 'Belum ada materi yang disimpan'
                      : 'Belum ada materi yang selesai dipelajari',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _activeFilter == _MateriFilterType.disimpan
                      ? 'Ketuk ikon simpan (bookmark) di halaman Detail Materi untuk menandai materi penting.'
                      : 'Tandai materi selesai setelah kamu mempelajarinya.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          )
        else
          ...indexedEntries.map((entry) {
            final int index = entry.originalIndex;
            final MateriItemModel apiItem = entry.item;
            final String title = apiItem.judul;

            final isCompleted = _isItemCompleted(apiItem);
            final isBookmarked = _isItemBookmarked(apiItem);

            final subtitleParts = <String>['Bab ${index + 1}'];
            if (apiItem.hasVideo) subtitleParts.add('Video');
            if (apiItem.hasFile) subtitleParts.add('Lampiran');
            final subtitleText = subtitleParts.join(' • ');

            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.035),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DetailMateriPage(
                          title: title,
                          subject: widget.subjectName,
                          materiItem: apiItem,
                        ),
                      ),
                    );
                    widget.onMateriOpened();
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3EEFF),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.menu_book_rounded,
                                color: Color(0xFF7B4AE2),
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF0F172A),
                                      height: 1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    subtitleText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isBookmarked) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3EEFF),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.bookmark_rounded,
                                  color: Color(0xFF7B4AE2),
                                  size: 16,
                                ),
                              ),
                            ],
                            const SizedBox(width: 8),
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: const Icon(
                                Icons.chevron_right_rounded,
                                color: Color(0xFF475569),
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Progres belajar',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                            if (isCompleted)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFECFDF5),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Selesai',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF059669),
                                  ),
                                ),
                              )
                            else
                              Text(
                                'Belum dimulai',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: isCompleted ? 1.0 : 0.0,
                            minHeight: 5,
                            backgroundColor: const Color(0xFFF1F5F9),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFF7B4AE2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildFilterChip({
    required _MateriFilterType type,
    required String label,
    required IconData icon,
  }) {
    final bool isSelected = _activeFilter == type;

    return GestureDetector(
      onTap: () {
        setState(() {
          _activeFilter = type;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF7B4AE2) : Colors.white,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF7B4AE2)
                : const Color(0xFFE2E8F0),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF7B4AE2).withValues(alpha: 0.22),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : const Color(0xFF64748B),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
