// Dữ liệu của một tài khoản: ghi chú (gồm cả thùng rác), nhật ký, tệp trong
// kho riêng tư. Cả khối được mã hoá AES-256-GCM trước khi ghi xuống máy.

import 'package:material_ui/material_ui.dart';

// ---------------------------------------------------------------------------
// Danh mục
// ---------------------------------------------------------------------------
class NoteCategory {
  const NoteCategory(this.id, this.name, this.icon, this.color);

  final String id;
  final String name;
  final IconData icon;
  final Color color;

  static const all = [
    NoteCategory('personal', 'Cá nhân', Icons.person_outline, Color(0xFF7E57C2)),
    NoteCategory('study', 'Học tập', Icons.school_outlined, Color(0xFF42A5F5)),
    NoteCategory('work', 'Công việc', Icons.work_outline, Color(0xFF26A69A)),
    NoteCategory('diary', 'Nhật ký', Icons.menu_book_outlined, Color(0xFFEC407A)),
    NoteCategory('idea', 'Ý tưởng', Icons.lightbulb_outline, Color(0xFFFFA726)),
  ];

  static NoteCategory byId(String id) =>
      all.firstWhere((c) => c.id == id, orElse: () => all.first);
}

/// Màu thẻ ghi chú. Chỉ số 0 = không tô màu.
const kNoteColors = [
  Color(0x00000000),
  Color(0xFFB39DDB),
  Color(0xFF90CAF9),
  Color(0xFF80CBC4),
  Color(0xFFA5D6A7),
  Color(0xFFFFE082),
  Color(0xFFFFAB91),
  Color(0xFFF48FB1),
];

DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v) : null;

// ---------------------------------------------------------------------------
// Ghi chú
// ---------------------------------------------------------------------------
class Note {
  const Note({
    required this.id,
    required this.title,
    required this.content,
    required this.categoryId,
    required this.createdAt,
    required this.updatedAt,
    this.colorIndex = 0,
    this.isPinned = false,
    this.deletedAt,
  });

  final String id;
  final String title;
  final String content;
  final String categoryId;
  final int colorIndex;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Khác null nghĩa là đang nằm trong thùng rác.
  final DateTime? deletedAt;

  bool get inTrash => deletedAt != null;
  NoteCategory get category => NoteCategory.byId(categoryId);

  Note copyWith({
    String? title,
    String? content,
    String? categoryId,
    int? colorIndex,
    bool? isPinned,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool restore = false,
  }) =>
      Note(
        id: id,
        title: title ?? this.title,
        content: content ?? this.content,
        categoryId: categoryId ?? this.categoryId,
        colorIndex: colorIndex ?? this.colorIndex,
        isPinned: isPinned ?? this.isPinned,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: restore ? null : (deletedAt ?? this.deletedAt),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'categoryId': categoryId,
        'colorIndex': colorIndex,
        'isPinned': isPinned,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'deletedAt': deletedAt?.toIso8601String(),
      };

  factory Note.fromJson(Map<String, dynamic> j) => Note(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        content: j['content'] as String? ?? '',
        categoryId: j['categoryId'] as String? ?? 'personal',
        colorIndex: j['colorIndex'] as int? ?? 0,
        isPinned: j['isPinned'] as bool? ?? false,
        createdAt: _date(j['createdAt']) ?? DateTime.now(),
        updatedAt: _date(j['updatedAt']) ?? DateTime.now(),
        deletedAt: _date(j['deletedAt']),
      );
}

// ---------------------------------------------------------------------------
// Nhật ký
// ---------------------------------------------------------------------------
class Mood {
  const Mood(this.emoji, this.label);
  final String emoji;
  final String label;

  static const all = [
    Mood('😢', 'Buồn'),
    Mood('😕', 'Không vui'),
    Mood('😐', 'Bình thường'),
    Mood('🙂', 'Vui'),
    Mood('😄', 'Rất vui'),
  ];
}

class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.date,
    required this.content,
    required this.mood,
    required this.createdAt,
  });

  final String id;

  /// Ngày của nhật ký (chỉ dùng phần ngày).
  final DateTime date;
  final String content;

  /// Chỉ số trong [Mood.all].
  final int mood;
  final DateTime createdAt;

  Mood get moodInfo => Mood.all[mood.clamp(0, Mood.all.length - 1)];

  JournalEntry copyWith({DateTime? date, String? content, int? mood}) =>
      JournalEntry(
        id: id,
        date: date ?? this.date,
        content: content ?? this.content,
        mood: mood ?? this.mood,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'content': content,
        'mood': mood,
        'createdAt': createdAt.toIso8601String(),
      };

  factory JournalEntry.fromJson(Map<String, dynamic> j) => JournalEntry(
        id: j['id'] as String,
        date: _date(j['date']) ?? DateTime.now(),
        content: j['content'] as String? ?? '',
        mood: j['mood'] as int? ?? 2,
        createdAt: _date(j['createdAt']) ?? DateTime.now(),
      );
}

// ---------------------------------------------------------------------------
// Tệp trong kho riêng tư
// ---------------------------------------------------------------------------
class VaultFile {
  const VaultFile({
    required this.id,
    required this.fileName,
    required this.storedName,
    required this.isImage,
    required this.size,
    required this.createdAt,
  });

  final String id;
  final String fileName;

  /// Tên tệp đã mã hoá trên máy (không chứa tên gốc).
  final String storedName;
  final bool isImage;
  final int size;
  final DateTime createdAt;

  String get extension {
    final i = fileName.lastIndexOf('.');
    return i < 0 ? '' : fileName.substring(i + 1).toLowerCase();
  }

  bool get isText =>
      const ['txt', 'md', 'csv', 'json', 'log', 'xml'].contains(extension);

  Map<String, dynamic> toJson() => {
        'id': id,
        'fileName': fileName,
        'storedName': storedName,
        'isImage': isImage,
        'size': size,
        'createdAt': createdAt.toIso8601String(),
      };

  factory VaultFile.fromJson(Map<String, dynamic> j) => VaultFile(
        id: j['id'] as String,
        fileName: j['fileName'] as String,
        storedName: j['storedName'] as String,
        isImage: j['isImage'] as bool? ?? false,
        size: j['size'] as int? ?? 0,
        createdAt: _date(j['createdAt']) ?? DateTime.now(),
      );
}

// ---------------------------------------------------------------------------
// Toàn bộ dữ liệu của một tài khoản
// ---------------------------------------------------------------------------
class VaultData {
  const VaultData({
    this.notes = const [],
    this.journals = const [],
    this.files = const [],
  });

  final List<Note> notes;
  final List<JournalEntry> journals;
  final List<VaultFile> files;

  List<Note> get activeNotes => notes.where((n) => !n.inTrash).toList()
    ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  List<Note> get trash => notes.where((n) => n.inTrash).toList()
    ..sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));
  List<Note> get pinned => activeNotes.where((n) => n.isPinned).toList();

  VaultData copyWith({
    List<Note>? notes,
    List<JournalEntry>? journals,
    List<VaultFile>? files,
  }) =>
      VaultData(
        notes: notes ?? this.notes,
        journals: journals ?? this.journals,
        files: files ?? this.files,
      );

  Map<String, dynamic> toJson() => {
        'version': 1,
        'notes': [for (final n in notes) n.toJson()],
        'journals': [for (final j in journals) j.toJson()],
        'files': [for (final f in files) f.toJson()],
      };

  factory VaultData.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) f) => [
          for (final e in (j[key] as List<dynamic>? ?? const []))
            f(e as Map<String, dynamic>),
        ];
    return VaultData(
      notes: list('notes', Note.fromJson),
      journals: list('journals', JournalEntry.fromJson),
      files: list('files', VaultFile.fromJson),
    );
  }
}
