// Một người dùng của app. Không giới hạn số người: ai cũng có thể thêm thư mục
// ghi chú của mình. Mỗi người có một storage riêng được bảo vệ bằng sinh trắc học.

import 'dart:convert';

class Profile {
  const Profile({required this.id, required this.name});

  final String id;
  final String name;

  /// Tên storage của thư mục ghi chú (mỗi người một storage riêng).
  String get storageName => 'folder_$id';

  /// Tên gọi ngắn dùng trong câu chữ, ví dụ "Thức".
  String get shortName => name.trim().split(RegExp(r'\s+')).last;

  String get initial => shortName.isEmpty ? '?' : shortName[0].toUpperCase();

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  factory Profile.fromJson(Map<String, dynamic> json) =>
      Profile(id: json['id'] as String, name: json['name'] as String);

  static String encodeList(List<Profile> list) =>
      jsonEncode([for (final p in list) p.toJson()]);

  /// Chuỗi null / hỏng thì coi như chưa có ai.
  static List<Profile> decodeList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      return [
        for (final e in jsonDecode(raw) as List<dynamic>)
          Profile.fromJson(e as Map<String, dynamic>),
      ];
    } catch (_) {
      return [];
    }
  }
}
