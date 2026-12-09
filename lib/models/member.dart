// Thành viên nhóm. Mỗi người có một thư mục ghi chú riêng, được mã hoá trong
// một storage riêng của biometric_storage.

class Member {
  const Member({
    required this.id,
    required this.name,
    required this.mssv,
    required this.role,
  });

  final String id;
  final String name;
  final String mssv;
  final String role;

  /// Tên storage của thư mục ghi chú (mỗi người một storage riêng).
  String get storageName => 'folder_$id';

  /// Tên gọi ngắn dùng trong câu chữ, ví dụ "Thức".
  String get shortName => name.split(' ').last;

  String get initial => shortName[0];
}

const kMembers = [
  Member(
    id: 'thuc',
    name: 'Tô Minh Thức',
    mssv: '2380602201',
    role: 'Lý thuyết, khoá ứng dụng',
  ),
  Member(
    id: 'trong',
    name: 'Phan Thanh Trọng',
    mssv: '2380602351',
    role: 'Cài đặt, cấu hình, service',
  ),
  Member(
    id: 'phong',
    name: 'Phạm Thái Phong',
    mssv: '2380601685',
    role: 'Giao diện, demo, kiểm thử',
  ),
];
