import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:learnpoint_mobile/core/config/api_config.dart';
import 'package:learnpoint_mobile/core/widgets/authenticated_file_preview_page.dart';
import 'package:learnpoint_mobile/features/siswa/materi/data/materi_preferences_service.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/models/task_model.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/services/task_api_service.dart';

const List<String> _choiceKeys = ['a', 'b', 'c', 'd', 'e'];

class _MatchingData {
  final List<dynamic> prompts;
  final List<dynamic> options;

  const _MatchingData({required this.prompts, required this.options});
}

class _MatchLine {
  final Offset start;
  final Offset end;

  const _MatchLine(this.start, this.end);
}

class _MatchLinePainter extends CustomPainter {
  final List<_MatchLine> lines;

  const _MatchLinePainter(this.lines);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2563EB)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final line in lines) {
      final dx = (line.end.dx - line.start.dx) * 0.5;

      final path = Path()
        ..moveTo(line.start.dx, line.start.dy)
        ..cubicTo(
          line.start.dx + dx,
          line.start.dy,
          line.end.dx - dx,
          line.end.dy,
          line.end.dx,
          line.end.dy,
        );

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MatchLinePainter oldDelegate) => true;
}

class DetailTugasPilganScreen extends StatefulWidget {
  final TaskModel task;

  const DetailTugasPilganScreen({super.key, required this.task});

  @override
  State<DetailTugasPilganScreen> createState() =>
      _DetailTugasPilganScreenState();
}

class _DetailTugasPilganScreenState extends State<DetailTugasPilganScreen> {
  // Warna mengikuti palet Tailwind pada halaman Laravel.
  static const Color primary = Color(0xFF2563EB); // blue-600
  static const Color primaryDark = Color(0xFF1D4ED8); // blue-700
  static const Color background = Color(0xFFF8FAFC); // slate-50
  static const Color textDark = Color(0xFF0F172A); // slate-900
  static const Color textBody = Color(0xFF334155); // slate-700
  static const Color textMuted = Color(0xFF64748B); // slate-500
  static const Color textSubtle = Color(0xFF94A3B8); // slate-400
  static const Color borderColor = Color(0xFFE2E8F0); // slate-200
  static const Color slate100 = Color(0xFFF1F5F9);
  static const Color slate50 = Color(0xFFF8FAFC);
  static const Color slate600 = Color(0xFF475569);
  static const Color slate800 = Color(0xFF1E293B);
  static const Color blue50 = Color(0xFFEFF6FF);
  static const Color blue100 = Color(0xFFDBEAFE);
  static const Color blue300 = Color(0xFF93C5FD);
  static const Color blue400 = Color(0xFF60A5FA);
  static const Color blue700 = Color(0xFF1D4ED8);
  static const Color blue800 = Color(0xFF1E40AF);
  static const Color sky50 = Color(0xFFF0F9FF);
  static const Color sky100 = Color(0xFFE0F2FE);
  static const Color sky600 = Color(0xFF0284C7);
  static const Color sky700 = Color(0xFF0369A1);
  static const Color sky800 = Color(0xFF075985);
  static const Color emerald50 = Color(0xFFECFDF5);
  static const Color emerald100 = Color(0xFFD1FAE5);
  static const Color emerald600 = Color(0xFF059669);
  static const Color emerald700 = Color(0xFF047857);
  static const Color emerald800 = Color(0xFF065F46);
  static const Color rose100 = Color(0xFFFFE4E6);
  static const Color rose600 = Color(0xFFE11D48);

  bool isLoading = true;
  bool isSubmitting = false;
  bool isSubmitted = false;

  String? errorMessage;

  double? score;

  Map<String, dynamic> taskData = {};

  List<Map<String, dynamic>> questions = [];

  // ID soal -> jawaban siswa.
  // single_choice: String (huruf kecil)
  // multiple_choice: List<String>
  // matching: Map<String, String> (id pertanyaan -> id jawaban)
  final Map<String, dynamic> answers = {};

  // Matching: pertanyaan yang sedang dipilih untuk dipasangkan, per soal.
  final Map<String, String> _activePrompt = {};

  // Matching: posisi anchor untuk menggambar garis, relatif terhadap papan.
  final Map<String, GlobalKey> _anchorKeys = {};
  final Map<String, GlobalKey> _boardKeys = {};
  final Map<String, Rect> _anchorRects = {};
  bool _measureScheduled = false;

  static const int questionsPerPage = 10;
  int currentPage = 0;

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _questionSectionKey = GlobalKey();

  int get totalPages =>
      questions.isEmpty ? 1 : (questions.length / questionsPerPage).ceil();

  List<Map<String, dynamic>> get visibleQuestions {
    if (questions.isEmpty) return const <Map<String, dynamic>>[];

    final start = currentPage * questionsPerPage;
    final endCandidate = start + questionsPerPage;
    final end = endCandidate > questions.length
        ? questions.length
        : endCandidate;

    return questions.sublist(start, end);
  }

  @override
  void initState() {
    super.initState();

    isSubmitted = widget.task.isSubmitted;
    _recordLastTugas();

    loadDetail();
  }

  Future<void> _recordLastTugas({
    String? subject,
    String? title,
    String? deskripsi,
    String? deadline,
    bool? submitted,
    double? loadedScore,
  }) async {
    await MateriPreferencesService.saveLastTugas(
      id: int.tryParse(widget.task.id),
      subject: (subject != null && subject.trim().isNotEmpty)
          ? subject.trim()
          : widget.task.subject,
      title: (title != null && title.trim().isNotEmpty)
          ? title.trim()
          : widget.task.title,
      deskripsi: deskripsi ?? widget.task.description,
      taskType: 'pilihan_ganda',
      deadline: deadline ?? widget.task.deadline,
      timeRemainingTag: widget.task.timeRemainingTag,
      isSubmitted: submitted ?? isSubmitted,
      score: loadedScore?.toString() ?? widget.task.score,
      footerNote: widget.task.footerNote,
    );
  }
  
  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // ============================================================
  // DETAIL TUGAS
  // ============================================================

  Future<void> loadDetail() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await TaskApiService.getPilganDetail(widget.task.id);

      if (!mounted) return;

      final loadedTaskData = Map<String, dynamic>.from(result);

      // SOAL
      final rawQuestions = _firstValue(result, ['soals', 'soal']);

      final entries = <MapEntry<int, Map<String, dynamic>>>[];

      if (rawQuestions is List) {
        for (final item in rawQuestions) {
          if (item is Map) {
            entries.add(
              MapEntry(entries.length, Map<String, dynamic>.from(item)),
            );
          }
        }
      }

      // Urutkan berdasarkan "urutan". Jika tidak ada, pertahankan urutan asli.
      entries.sort((a, b) {
        final first = int.tryParse(a.value['urutan']?.toString() ?? '');
        final second = int.tryParse(b.value['urutan']?.toString() ?? '');

        if (first != null && second != null && first != second) {
          return first.compareTo(second);
        }

        return a.key.compareTo(b.key);
      });

      final loadedQuestions = entries.map((e) => e.value).toList();

      // PENGUMPULAN
      final submission = _firstValue(result, ['submission', 'pengumpulan']);

      double? loadedScore;
      final submitted = submission is Map;

      if (submission is Map) {
        final nilai = submission['nilai'];

        if (nilai != null) {
          loadedScore = double.tryParse(nilai.toString());
        }
      }

      // JAWABAN SISWA
      answers.clear();
      _activePrompt.clear();

      final savedAnswers = _firstValue(result, ['jawaban_siswa']);

      if (savedAnswers is List) {
        for (final item in savedAnswers) {
          if (item is Map) {
            final questionId = item['soal_id']?.toString();
            final rawAnswer = item['jawaban_dipilih'];

            if (questionId != null && rawAnswer != null) {
              answers[questionId] = _decodeSavedAnswer(rawAnswer);
            }
          }
        }
      }

      final pageCount = loadedQuestions.isEmpty
          ? 1
          : (loadedQuestions.length / questionsPerPage).ceil();

      if (!mounted) return;

      setState(() {
        taskData = loadedTaskData;
        questions = loadedQuestions;

        if (currentPage >= pageCount) {
          currentPage = pageCount - 1;
        }

        score = loadedScore;
        isSubmitted = submitted || widget.task.isSubmitted;
        isLoading = false;
      });

      final info = loadedTaskData['tugas'] is Map
          ? loadedTaskData['tugas'] as Map
          : loadedTaskData;
      await _recordLastTugas(
        subject: info['mapel']?.toString(),
        title: info['judul']?.toString(),
        deskripsi: info['deskripsi']?.toString(),
        deadline: info['deadline']?.toString(),
        submitted: submitted || widget.task.isSubmitted,
        loadedScore: loadedScore,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  dynamic _firstValue(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      if (data[key] != null) return data[key];
    }

    return null;
  }

  // ============================================================
  // DATA TUGAS
  // ============================================================

  Map<String, dynamic> get taskInfo {
    final nested = taskData['tugas'];

    if (nested is Map) {
      return Map<String, dynamic>.from(nested);
    }

    return taskData;
  }

  String getTaskValue(String key, String fallback) {
    final value = taskInfo[key];

    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }

    return value.toString();
  }

  String get teacherName {
    final direct = taskData['guru'] ?? taskInfo['guru'];

    if (direct is String && direct.trim().isNotEmpty) {
      return direct;
    }

    final pengampu = taskInfo['pengampu_kelas'];

    if (pengampu is Map) {
      final guruMapel = pengampu['guru_mapel'];

      if (guruMapel is Map) {
        final guru = guruMapel['guru'];

        if (guru is Map) {
          final nama = guru['nama'] ?? guru['nama_guru'];

          if (nama != null && nama.toString().trim().isNotEmpty) {
            return nama.toString();
          }
        }
      }
    }

    return 'Nama guru belum tersedia';
  }

  String formatDeadline(String value) {
    if (value.isEmpty || value == 'null') {
      return 'Tidak ditentukan';
    }

    try {
      final date = DateTime.parse(value).toLocal();

      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'Mei',
        'Jun',
        'Jul',
        'Agu',
        'Sep',
        'Okt',
        'Nov',
        'Des',
      ];

      return '${date.day.toString().padLeft(2, '0')} '
          '${months[date.month - 1]} ${date.year}, '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return value;
    }
  }

  // ============================================================
  // PARSING PILIHAN & JAWABAN
  // ============================================================

  Map<String, dynamic> parseChoices(dynamic value) {
    dynamic decoded = value;

    if (value is String) {
      try {
        decoded = jsonDecode(value);
      } catch (_) {
        return {};
      }
    }

    if (decoded is Map) {
      return Map<String, dynamic>.from(
        decoded.map((key, val) => MapEntry(key.toString().toLowerCase(), val)),
      );
    }

    return {};
  }

  _MatchingData _matchingData(Map<String, dynamic> question) {
    dynamic decoded = question['pilihan'];

    if (decoded is String) {
      try {
        decoded = jsonDecode(decoded);
      } catch (_) {
        decoded = null;
      }
    }

    if (decoded is! Map) {
      return const _MatchingData(prompts: [], options: []);
    }

    final prompts =
        decoded['pertanyaan'] ?? decoded['questions'] ?? decoded['kiri'];
    final options =
        decoded['jawaban'] ?? decoded['answers'] ?? decoded['kanan'];

    return _MatchingData(
      prompts: prompts is List ? prompts : const [],
      options: options is List ? options : const [],
    );
  }

  String _itemId(dynamic item, int index) {
    if (item is Map) {
      final value = item['id'] ?? item['key'] ?? item['kode'];

      if (value != null) return value.toString();
    }

    return index.toString();
  }

  String _labelOf(dynamic item) {
    if (item is Map) {
      for (final key in [
        'teks',
        'text',
        'label',
        'isi',
        'jawaban',
        'pertanyaan',
        'value',
      ]) {
        final value = item[key];

        if (value != null && value.toString().trim().isNotEmpty) {
          return value.toString();
        }
      }

      return '';
    }

    return item?.toString() ?? '';
  }

  int _optionIndex(List<dynamic> options, String optionId) {
    for (var i = 0; i < options.length; i++) {
      if (_itemId(options[i], i) == optionId) return i;
    }

    return -1;
  }

  dynamic _decodeSavedAnswer(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString().toLowerCase()).toList();
    }

    if (value is Map) {
      return Map<String, String>.fromEntries(
        value.entries
            .where((e) => e.value != null)
            .map((e) => MapEntry(e.key.toString(), e.value.toString())),
      );
    }

    if (value is String) {
      final text = value.trim();

      if ((text.startsWith('[') && text.endsWith(']')) ||
          (text.startsWith('{') && text.endsWith('}'))) {
        try {
          return _decodeSavedAnswer(jsonDecode(text));
        } catch (_) {}
      }

      return text.toLowerCase();
    }

    return value;
  }

  String getQuestionType(Map<String, dynamic> question) {
    final type = question['tipe_soal']?.toString().toLowerCase().trim();

    if (type == 'multiple_choice' || type == 'matching') return type!;

    return 'single_choice';
  }

  String _questionId(Map<String, dynamic> question) {
    return question['id']?.toString() ?? '';
  }

  // ============================================================
  // MEMILIH JAWABAN
  // ============================================================

  void selectAnswer(String questionId, String answer) {
    if (isSubmitted || isSubmitting) return;

    setState(() => answers[questionId] = answer.toLowerCase());
  }

  void toggleMultipleAnswer(String questionId, String answer) {
    if (isSubmitted || isSubmitting) return;

    final key = answer.toLowerCase();

    final current = answers[questionId];
    final selected = current is List
        ? current.map((e) => e.toString()).toList()
        : <String>[];

    if (selected.contains(key)) {
      selected.remove(key);
    } else {
      selected.add(key);
    }

    setState(() {
      if (selected.isEmpty) {
        answers.remove(questionId);
      } else {
        answers[questionId] = selected;
      }
    });
  }

  Map<String, String> _matchingPairs(String questionId) {
    final raw = answers[questionId];

    if (raw is! Map) return <String, String>{};

    return raw.map((key, value) => MapEntry(key.toString(), value.toString()));
  }

  bool _isMatchingComplete(Map<String, dynamic> question) {
    final data = _matchingData(question);

    if (data.prompts.isEmpty) return false;

    final pairs = _matchingPairs(_questionId(question));

    for (var i = 0; i < data.prompts.length; i++) {
      final promptId = _itemId(data.prompts[i], i);

      if ((pairs[promptId] ?? '').isEmpty) return false;
    }

    return true;
  }

  bool _isAnswered(Map<String, dynamic> question) {
    final value = answers[_questionId(question)];

    switch (getQuestionType(question)) {
      case 'multiple_choice':
        return value is List && value.isNotEmpty;
      case 'matching':
        return _isMatchingComplete(question);
      default:
        return value != null && value.toString().isNotEmpty;
    }
  }

  // Klik pernyataan: pilih atau batalkan pilihan (sama dengan Laravel).
  void _onPromptTap(String questionId, String promptId) {
    if (isSubmitted || isSubmitting) return;

    setState(() {
      if (_activePrompt[questionId] == promptId) {
        _activePrompt.remove(questionId);
      } else {
        _activePrompt[questionId] = promptId;
      }
    });
  }

  // Klik pilihan jawaban: pasangkan dengan pernyataan yang sedang dipilih.
  // Jika pilihan sudah dipakai pasangan lain, pasangan tersebut dilepas.
  void _onOptionTap(String questionId, String optionId) {
    final active = _activePrompt[questionId];

    if (isSubmitted || isSubmitting || active == null) return;

    setState(() {
      final pairs = _matchingPairs(questionId);

      pairs.removeWhere(
        (promptId, value) => value == optionId && promptId != active,
      );

      pairs[active] = optionId;

      answers[questionId] = pairs;
      _activePrompt.remove(questionId);
    });
  }

  // ============================================================
  // POSISI GARIS MATCHING
  // ============================================================

  GlobalKey _anchorKey(String anchorId) {
    return _anchorKeys.putIfAbsent(anchorId, () => GlobalKey());
  }

  GlobalKey _boardKey(String questionId) {
    return _boardKeys.putIfAbsent(questionId, () => GlobalKey());
  }

  void _scheduleMeasure() {
    if (_measureScheduled) return;

    _measureScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;

      if (!mounted) return;

      final next = <String, Rect>{};

      _boardKeys.forEach((questionId, boardKey) {
        final boardBox = boardKey.currentContext?.findRenderObject();

        if (boardBox is! RenderBox || !boardBox.hasSize) return;

        final boardOrigin = boardBox.localToGlobal(Offset.zero);

        _anchorKeys.forEach((anchorId, anchorKey) {
          if (!anchorId.startsWith('$questionId|')) return;

          final box = anchorKey.currentContext?.findRenderObject();

          if (box is! RenderBox || !box.hasSize) return;

          final origin = box.localToGlobal(Offset.zero) - boardOrigin;

          next[anchorId] = origin & box.size;
        });
      });

      if (!_sameRects(_anchorRects, next)) {
        setState(() {
          _anchorRects
            ..clear()
            ..addAll(next);
        });
      }
    });
  }

  bool _sameRects(Map<String, Rect> a, Map<String, Rect> b) {
    if (a.length != b.length) return false;

    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }

    return true;
  }

  List<_MatchLine> _linesFor(String questionId, Map<String, String> pairs) {
    final lines = <_MatchLine>[];

    pairs.forEach((promptId, optionId) {
      final from = _anchorRects['$questionId|s|$promptId'];
      final to = _anchorRects['$questionId|o|$optionId'];

      if (from == null || to == null) return;

      lines.add(
        _MatchLine(
          Offset(from.right, from.center.dy),
          Offset(to.left, to.center.dy),
        ),
      );
    });

    return lines;
  }

  // ============================================================
  // PAGINATION
  // ============================================================

  void goToPage(int page) {
    if (page < 0 || page >= totalPages) return;

    setState(() => currentPage = page);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _questionSectionKey.currentContext;

      if (context != null) {
        Scrollable.ensureVisible(
          context,
          alignment: 0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ============================================================
  // PENGUMPULAN
  // ============================================================

  Future<void> confirmSubmit() async {
    if (isSubmitted || isSubmitting) return;

    if (questions.isEmpty) {
      showMessage('Belum ada soal yang tersedia.');
      return;
    }

    final unanswered = questions.where((q) => !_isAnswered(q)).length;

    if (unanswered > 0) {
      final firstIndex = questions.indexWhere((q) => !_isAnswered(q));
      final targetPage = firstIndex ~/ questionsPerPage;

      showMessage('Masih ada $unanswered soal yang belum dijawab.');

      if (targetPage != currentPage) {
        goToPage(targetPage);
      }

      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Kumpulkan Jawaban?',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'Pastikan seluruh jawaban sudah benar. '
            'Setelah dikumpulkan, jawaban tidak dapat diubah kembali.',
            style: TextStyle(fontSize: 13, height: 1.6, color: textMuted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Periksa Lagi'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Ya, Kumpulkan'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await submitAnswers();
    }
  }

  Future<void> submitAnswers() async {
    setState(() {
      isSubmitting = true;
    });

    try {
      final result = await TaskApiService.submitPilgan(
        id: widget.task.id,
        answers: Map<String, dynamic>.from(answers),
      );

      if (!mounted) return;

      final nilai = result['nilai'];

      setState(() {
        isSubmitted = true;
        isSubmitting = false;

        if (nilai != null) {
          score = double.tryParse(nilai.toString());
        }
      });

      showMessage('Jawaban berhasil dikumpulkan!', color: emerald600);

      await loadDetail();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSubmitting = false;
      });

      showMessage(e.toString());
    }
  }

  void showMessage(String message, {Color color = textDark}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ============================================================
  // DEKORASI
  // ============================================================

  BoxDecoration cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: borderColor),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.03),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  // ============================================================
  // BUILD UTAMA
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: textDark,
        elevation: 0,
        surfaceTintColor: Colors.transparent,

        title: const Text(
          'Detail Tugas',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),

        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFF1F5F9)),
        ),
      ),

      body: SafeArea(
        child: (isLoading && taskData.isEmpty)
            ? const Center(child: CircularProgressIndicator(color: primary))
            : errorMessage != null
            ? _buildError()
            : _buildContent(),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 45, color: textMuted),

            const SizedBox(height: 12),

            const Text(
              'Gagal memuat tugas',
              style: TextStyle(fontWeight: FontWeight.w800, color: textDark),
            ),

            const SizedBox(height: 8),

            Text(
              errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: textMuted),
            ),

            const SizedBox(height: 15),

            ElevatedButton(
              onPressed: loadDetail,
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. INFORMASI TUGAS (termasuk deskripsi dan lampiran)
              _buildTaskInfo(),

              // 2. INFORMASI NILAI (hanya jika sudah dikumpulkan)
              if (isSubmitted) ...[
                const SizedBox(height: 8),
                _buildSubmissionInfo(),
              ],

              const SizedBox(height: 8),

              // 3. DAFTAR SOAL, PAGINATION, DAN PENGUMPULAN
              _buildQuestionSection(),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BADGE
  // ============================================================

  Widget _buildInfoBadge({
    IconData? icon,
    required String text,
    required Color foreground,
    required Color background,
    required Color border,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INFORMASI TUGAS
  // ============================================================

  Widget _buildTaskInfo() {
    final title = getTaskValue('judul', widget.task.title);
    final description = getTaskValue('deskripsi', widget.task.description);
    final deadline = getTaskValue('deadline', widget.task.deadline);
    final teacher = teacherName;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _buildInfoBadge(
                icon: Icons.calendar_today_outlined,
                text: formatDeadline(deadline),
                foreground: sky700,
                background: sky50,
                border: sky100,
              ),
              _buildInfoBadge(
                icon: Icons.format_list_bulleted,
                text: 'Pilihan Ganda',
                foreground: blue700,
                background: blue50,
                border: blue100,
              ),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              height: 1.3,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: textDark,
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: blue50,
                  borderRadius: BorderRadius.circular(50),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  size: 20,
                  color: primary,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Guru Pengampu',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: textSubtle,
                      ),
                    ),

                    const SizedBox(height: 2),

                    Text(
                      teacher,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: textBody,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          const Divider(height: 1, thickness: 1, color: slate100),

          const SizedBox(height: 14),

          const Text(
            'DESKRIPSI TUGAS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              color: textSubtle,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            description.isEmpty ? 'Tidak ada deskripsi tugas.' : description,
            style: const TextStyle(fontSize: 13, height: 1.6, color: slate600),
          ),

          if (_hasAttachment()) ...[
            const SizedBox(height: 14),
            const Divider(height: 1, thickness: 1, color: slate100),
            const SizedBox(height: 14),
            _buildAttachment(),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // LAMPIRAN
  // ============================================================

  bool _hasAttachment() {
    final file = taskInfo['file_lampiran'] ?? taskData['file_lampiran'];

    return file != null && file.toString().isNotEmpty;
  }

  Widget _buildAttachment() {
    final file = (taskInfo['file_lampiran'] ?? taskData['file_lampiran'])
        .toString();

    final fileName = file.split('/').last;
    final rawUrl = (taskInfo['file_url'] ?? taskData['file_url'])?.toString();
    final taskId = int.tryParse(widget.task.id) ?? 0;

    final fileUrl = rawUrl != null && rawUrl.trim().isNotEmpty
        ? ApiConfig.resolveUrl(rawUrl)
        : (taskId > 0 ? ApiConfig.fileTugasEndpoint(taskId) : '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'BERKAS LAMPIRAN',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
            color: textSubtle,
          ),
        ),

        const SizedBox(height: 10),

        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: slate50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: rose100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.picture_as_pdf_outlined,
                  color: rose600,
                  size: 20,
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Lampiran Tugas',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: slate800,
                      ),
                    ),

                    const SizedBox(height: 2),

                    Text(
                      fileName.isNotEmpty ? fileName : 'Berkas lampiran',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: textMuted),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Dibuka melalui halaman preview terautentikasi,
              // karena unduhan langsung memerlukan token login.
              OutlinedButton.icon(
                onPressed: fileUrl.isEmpty
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AuthenticatedFilePreviewPage(
                              fileName: fileName.isNotEmpty
                                  ? fileName
                                  : 'Lampiran Tugas',
                              fileUrl: fileUrl,
                            ),
                          ),
                        );
                      },
                icon: const Icon(Icons.download_rounded, size: 14),
                label: const Text('Unduh Berkas'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: slate600,
                  side: const BorderSide(color: borderColor),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // INFORMASI NILAI
  // ============================================================

  Widget _buildSubmissionInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: emerald50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.check_circle,
                  color: emerald600,
                  size: 22,
                ),
              ),

              const SizedBox(width: 12),

              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tugas Selesai Dikerjakan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: textDark,
                      ),
                    ),

                    SizedBox(height: 2),

                    Text(
                      'Jawaban berhasil dikumpulkan dan dinilai otomatis.',
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.5,
                        color: textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: blue50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: blue100),
            ),
            child: Column(
              children: [
                const Text(
                  'Nilai Akhir',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: sky600,
                  ),
                ),

                const SizedBox(height: 2),

                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: score?.toStringAsFixed(2) ?? '-',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: primary,
                        ),
                      ),
                      const TextSpan(
                        text: ' / 100',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: blue400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: emerald50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: emerald100),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline, size: 15, color: emerald700),

                SizedBox(width: 8),

                Expanded(
                  child: Text(
                    'Jawaban tugas sudah dikunci. Kamu tidak dapat mengubah atau mengerjakan ulang tugas ini setelah dikumpulkan.',
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.5,
                      color: emerald800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SEKSI SOAL
  // ============================================================

  Widget _buildQuestionSection() {
    final List<Widget> cards = visibleQuestions.asMap().entries.map((entry) {
      final absoluteIndex = currentPage * questionsPerPage + entry.key;

      return _buildQuestionCard(entry.value, absoluteIndex);
    }).toList();

    Widget? submitWidget;

    if (questions.isNotEmpty) {
      submitWidget = isSubmitted
          ? _buildSubmittedNotice()
          : _buildSubmitSection();
    }

    return Column(
      key: _questionSectionKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildQuestionHeader(),

        const SizedBox(height: 8),

        if (questions.isEmpty)
          _buildEmptyQuestions()
        else ...[
          ...cards,
          if (questions.length > questionsPerPage) ...[
            const SizedBox(height: 4),
            _buildPagination(),
          ],
        ],

        if (submitWidget != null) ...[const SizedBox(height: 8), submitWidget],
      ],
    );
  }

  Widget _buildQuestionHeader() {
    final isDone = isSubmitted;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Soal Pilihan Ganda',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: textDark,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                '${questions.length} soal tersedia. Setiap halaman menampilkan maksimal $questionsPerPage soal.',
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.5,
                  color: textMuted,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 8),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: isDone ? emerald50 : sky50,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: isDone ? emerald100 : sky100),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDone ? Icons.check_circle : Icons.edit_note,
                size: 13,
                color: isDone ? emerald700 : sky700,
              ),

              const SizedBox(width: 5),

              Text(
                isDone ? 'Sudah Dikumpulkan' : 'Belum Dikerjakan',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: isDone ? emerald700 : sky700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyQuestions() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: cardDecoration(),
      child: const Column(
        children: [
          Icon(Icons.quiz_outlined, size: 40, color: textSubtle),

          SizedBox(height: 10),

          Text(
            'Belum ada soal tersedia',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: textBody,
            ),
          ),

          SizedBox(height: 4),

          Text(
            'Guru belum menambahkan soal untuk tugas ini.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: textSubtle),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // KARTU SOAL
  // ============================================================

  Widget _buildQuestionCard(Map<String, dynamic> question, int index) {
    final questionId = _questionId(question);
    final type = getQuestionType(question);
    final answered = _isAnswered(question);
    final bobot = question['bobot'];
    final imageUrl = question['gambar_url']?.toString();
    final questionText = (question['pertanyaan'] ?? '').toString().trim();
    final choices = parseChoices(question['pilihan']);
    final selected = answers[questionId];

    Widget body;

    if (type == 'matching') {
      body = _buildMatching(question);
    } else if (choices.isEmpty) {
      body = const Text(
        'Pilihan jawaban belum tersedia.',
        style: TextStyle(fontSize: 12, color: Colors.red),
      );
    } else {
      final isMultiple = type == 'multiple_choice';

      final selectedList = isMultiple && selected is List
          ? selected.map((e) => e.toString()).toList()
          : <String>[];

      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final key in _choiceKeys)
            if (_hasChoice(choices, key))
              _buildChoice(
                questionId: questionId,
                letter: key,
                text: choices[key].toString(),
                multiple: isMultiple,
                selected: isMultiple
                    ? selectedList.contains(key)
                    : selected == key,
              ),
        ],
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER SOAL
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: sky50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Soal ${index + 1}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: sky700,
                  ),
                ),
              ),

              const Spacer(),

              if (bobot != null) ...[
                Text(
                  'Bobot: $bobot',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: textSubtle,
                  ),
                ),
                const SizedBox(width: 8),
              ],

              Text(
                answered ? 'Sudah dijawab' : 'Belum dijawab',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: answered ? primary : textSubtle,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // JENIS SOAL
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildTypeBadge(type),
              Text(
                _typeHint(type),
                style: const TextStyle(fontSize: 11, color: textSubtle),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // TEKS PERTANYAAN
          Text(
            questionText,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              fontWeight: FontWeight.w600,
              color: slate800,
            ),
          ),

          // GAMBAR SOAL
          if (imageUrl != null && imageUrl.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: slate50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Gambar Soal',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      ApiConfig.publicAssetUrl(imageUrl),
                      width: double.infinity,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          'Gambar soal tidak dapat dimuat.',
                          style: TextStyle(fontSize: 11, color: textMuted),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          body,
        ],
      ),
    );
  }

  bool _hasChoice(Map<String, dynamic> choices, String key) {
    final value = choices[key];

    return value != null && value.toString().trim().isNotEmpty;
  }

  Widget _buildTypeBadge(String type) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: blue50,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_typeIcon(type), size: 11, color: blue700),
          const SizedBox(width: 4),
          Text(
            _typeLabel(type),
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: blue700,
            ),
          ),
        ],
      ),
    );
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'multiple_choice':
        return 'Pilihan Ganda Kompleks';
      case 'matching':
        return 'Menjodohkan';
      default:
        return 'Pilihan Ganda';
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'multiple_choice':
        return Icons.checklist;
      case 'matching':
        return Icons.compare_arrows;
      default:
        return Icons.radio_button_checked;
    }
  }

  String _typeHint(String type) {
    switch (type) {
      case 'multiple_choice':
        return 'Pilih semua jawaban yang benar.';
      case 'matching':
        return 'Pasangkan pertanyaan dengan jawaban yang sesuai.';
      default:
        return 'Pilih satu jawaban yang paling tepat.';
    }
  }

  // ============================================================
  // PILIHAN GANDA & KOMPLEKS
  // ============================================================

  Widget _buildChoice({
    required String questionId,
    required String letter,
    required String text,
    required bool selected,
    required bool multiple,
  }) {
    final locked = isSubmitted || isSubmitting;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: locked
            ? null
            : () {
                if (multiple) {
                  toggleMultipleAnswer(questionId, letter);
                } else {
                  selectAnswer(questionId, letter);
                }
              },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: selected ? blue50 : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? blue300 : borderColor,
              width: selected ? 1.4 : 1,
            ),
            boxShadow: selected
                ? [BoxShadow(color: blue100, spreadRadius: 1)]
                : null,
          ),
          child: Row(
            children: [
              Icon(
                multiple
                    ? (selected
                          ? Icons.check_box
                          : Icons.check_box_outline_blank)
                    : (selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked),
                size: 18,
                color: selected ? primary : textSubtle,
              ),

              const SizedBox(width: 8),

              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? primary : slate100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  letter.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : textMuted,
                  ),
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: textBody,
                  ),
                ),
              ),

              if (selected) ...[
                const SizedBox(width: 8),
                const Icon(Icons.check_circle, size: 16, color: primary),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // MENJODOHKAN
  // ============================================================

  Widget _buildMatching(Map<String, dynamic> question) {
    final questionId = _questionId(question);
    final data = _matchingData(question);

    if (data.prompts.isEmpty || data.options.isEmpty) {
      return const Text(
        'Data pasangan menjodohkan belum tersedia.',
        style: TextStyle(fontSize: 12, color: Colors.red),
      );
    }

    final pairs = _matchingPairs(questionId);
    final active = _activePrompt[questionId];
    final locked = isSubmitted || isSubmitting;
    final total = data.prompts.length;

    final filled = data.prompts
        .asMap()
        .entries
        .where(
          (entry) => (pairs[_itemId(entry.value, entry.key)] ?? '').isNotEmpty,
        )
        .length;

    final lines = _linesFor(questionId, pairs);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // PROGRESS
        Row(
          children: [
            const Expanded(
              child: Text(
                'Pasangan terisi',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: textMuted,
                ),
              ),
            ),
            Text(
              '$filled/$total',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: blue700,
              ),
            ),
          ],
        ),

        const SizedBox(height: 5),

        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : filled / total,
            minHeight: 6,
            backgroundColor: slate100,
            valueColor: const AlwaysStoppedAnimation<Color>(primary),
          ),
        ),

        const SizedBox(height: 12),

        // PAPAN MATCHING
        LayoutBuilder(
          builder: (context, constraints) {
            _scheduleMeasure();

            return Stack(
              key: _boardKey(questionId),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _columnHeader('Pertanyaan'),
                          const SizedBox(height: 8),
                          ...data.prompts.asMap().entries.map(
                            (entry) => _buildPromptCard(
                              questionId: questionId,
                              item: entry.value,
                              index: entry.key,
                              options: data.options,
                              pairs: pairs,
                              active: active,
                              locked: locked,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 48),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _columnHeader('Pilihan Jawaban'),
                          const SizedBox(height: 8),
                          ...data.options.asMap().entries.map(
                            (entry) => _buildOptionCard(
                              questionId: questionId,
                              option: entry.value,
                              index: entry.key,
                              pairs: pairs,
                              active: active,
                              locked: locked,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: _MatchLinePainter(lines)),
                  ),
                ),
              ],
            );
          },
        ),

        if (!locked) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: blue50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 13, color: sky600),

                SizedBox(width: 8),

                Expanded(
                  child: Text(
                    'Setiap pilihan jawaban hanya dapat digunakan satu kali. Klik pertanyaan yang sudah dipasangkan untuk mengganti jawabannya.',
                    style: TextStyle(fontSize: 10, height: 1.5, color: blue700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _columnHeader(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: blue50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: blue100),
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: blue800,
          ),
        ),
      ),
    );
  }

  Widget _buildPromptCard({
    required String questionId,
    required dynamic item,
    required int index,
    required List<dynamic> options,
    required Map<String, String> pairs,
    required String? active,
    required bool locked,
  }) {
    final promptId = _itemId(item, index);
    final optionId = pairs[promptId];
    final paired = optionId != null && optionId.isNotEmpty;
    final isActive = active == promptId;
    final highlighted = paired || isActive;

    final optionIndex = paired ? _optionIndex(options, optionId) : -1;

    final pairedText = optionIndex >= 0
        ? 'Jawaban ${optionIndex + 1}: ${_labelOf(options[optionIndex])}'
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: locked ? null : () => _onPromptTap(questionId, promptId),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          key: _anchorKey('$questionId|s|$promptId'),
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: highlighted ? blue50 : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? blue400 : (paired ? blue300 : borderColor),
              width: isActive ? 1.6 : 1,
            ),
            boxShadow: isActive
                ? [BoxShadow(color: blue100, spreadRadius: 2)]
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: paired ? primary : blue100,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  String.fromCharCode(65 + index),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: paired ? Colors.white : blue700,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _labelOf(item),
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                        color: textBody,
                      ),
                    ),

                    if (pairedText != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        pairedText,
                        style: const TextStyle(
                          fontSize: 10,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: blue700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              if (paired) ...[
                const SizedBox(width: 6),
                const Icon(Icons.check_circle, size: 16, color: primary),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required String questionId,
    required dynamic option,
    required int index,
    required Map<String, String> pairs,
    required String? active,
    required bool locked,
  }) {
    final optionId = _itemId(option, index);
    final used = pairs.values.contains(optionId);
    final blocked = locked || (active == null && used);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: blocked ? null : () => _onOptionTap(questionId, optionId),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          key: _anchorKey('$questionId|o|$optionId'),
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: used ? blue100 : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: used ? blue400 : borderColor),
            boxShadow: used
                ? [BoxShadow(color: blue100, spreadRadius: 1)]
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: used ? primary : blue100,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: used ? Colors.white : blue700,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              Expanded(
                child: Text(
                  _labelOf(option),
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    fontWeight: used ? FontWeight.w700 : FontWeight.w500,
                    color: used ? blue800 : textBody,
                  ),
                ),
              ),

              if (used) ...[
                const SizedBox(width: 6),
                const Icon(Icons.check_circle, size: 16, color: primary),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // PAGINATION
  // ============================================================

  Widget _buildPagination() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: cardDecoration(),
      child: Row(
        children: [
          OutlinedButton.icon(
            onPressed: currentPage > 0 ? () => goToPage(currentPage - 1) : null,
            icon: const Icon(Icons.arrow_back, size: 14),
            label: const Text('Sebelumnya'),
            style: OutlinedButton.styleFrom(
              foregroundColor: slate600,
              side: const BorderSide(color: borderColor),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          Expanded(
            child: Column(
              children: [
                Text(
                  'Halaman ${currentPage + 1} dari $totalPages',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: textBody,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  '$questionsPerPage soal per halaman',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: textSubtle),
                ),
              ],
            ),
          ),

          ElevatedButton.icon(
            onPressed: currentPage < totalPages - 1
                ? () => goToPage(currentPage + 1)
                : null,
            icon: const Icon(Icons.arrow_forward, size: 14),
            label: const Text('Berikutnya'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: blue300,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // KIRIM JAWABAN
  // ============================================================

  Widget _buildSubmitSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: sky50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: sky100),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 14, color: sky600),

                SizedBox(width: 8),

                Expanded(
                  child: Text(
                    'Periksa kembali seluruh jawaban sebelum mengumpulkan. Setelah dikirim, jawaban tidak dapat diubah atau dikerjakan ulang. Nilai dihitung otomatis oleh sistem.',
                    style: TextStyle(fontSize: 11, height: 1.6, color: sky800),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              onPressed: isSubmitting ? null : confirmSubmit,
              icon: isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 16),
              label: Text(
                isSubmitting ? 'Mengirim...' : 'Kirim Jawaban',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: blue300,
                elevation: 2,
                shadowColor: blue100,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmittedNotice() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: emerald50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: emerald100),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle, size: 16, color: emerald600),

          SizedBox(width: 8),

          Expanded(
            child: Text(
              'Kamu sudah menyelesaikan tugas ini. Jawaban tidak dapat diubah kembali.',
              style: TextStyle(fontSize: 11, height: 1.6, color: emerald800),
            ),
          ),
        ],
      ),
    );
  }
}
