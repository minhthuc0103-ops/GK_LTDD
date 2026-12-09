# Biometric storage authentication

Bài tập giữa kỳ môn Lập trình di động – demo package **`biometric_storage`**:
xác thực **vân tay (Android)** và **Face ID (iPhone)** để bảo vệ dữ liệu.

- **Khoá ứng dụng:** mở app phải xác thực mới vào được trang chủ.
- **Ghi chú bí mật:** ghi chú được mã hoá bằng khoá nằm trong phần cứng
  (Android Keystore / iOS Keychain), chỉ đọc lại được sau khi xác thực.

## Thành viên

| Thành viên | MSSV | Phụ trách |
|---|---|---|
| Tô Minh Thức | 2380602201 | Lý thuyết, khoá ứng dụng `lock_screen.dart`, trang chủ, README, gộp PR |
| Phan Thanh Trọng | 2380602351 | Cài đặt và cấu hình, `services/biometric_service.dart`, xử lý lỗi |
| Phạm Thái Phong | 2380601685 | Giao diện `screens/folder_screen.dart`, demo, kiểm thử |

## Cấu trúc

```
lib/
├── main.dart                      # Khởi động app, theme sáng/tối
├── app_info.dart                  # Tên app, tên cách xác thực theo nền tảng
├── theme/app_theme.dart           # Theme dùng chung
├── widgets/common_widgets.dart    # Nền gradient, biểu tượng có sóng, thanh trạng thái
├── screens/
│   ├── lock_screen.dart           # Thức: khoá ứng dụng
│   ├── home_screen.dart           # Thức: trang chủ
│   └── folder_screen.dart         # Thư mục ghi chú từng người (thêm/sửa/xoá)
└── services/
    └── biometric_service.dart     # Trọng: bọc biometric_storage, xử lý lỗi
test/
├── fake_biometric_service.dart    # Service giả để test không cần cảm biến
└── widget_test.dart
```

Cả 3 màn hình đều gọi qua `BiometricService`, không gọi trực tiếp `biometric_storage`.

## Cấu hình đã làm sẵn

- **Android:** `minSdk` mặc định của Flutter là 24 (biometric_storage cần ≥ 23), quyền `USE_BIOMETRIC`,
  `MainActivity` kế thừa `FlutterFragmentActivity`, theme `Theme.AppCompat`,
  `compileSdk 36` ép cho plugin ở `android/build.gradle.kts`.
- **iOS:** `NSFaceIDUsageDescription` trong `Info.plist`. Build qua Codemagic (`codemagic.yaml`).
- **Chỉ dùng `material_ui`:** mọi file import `package:material_ui/material_ui.dart`,
  không dùng `flutter/material.dart` (trộn hai thư viện sẽ lỗi `No MaterialLocalizations`).

## Chạy

```bash
flutter pub get
flutter run
```

Nên chạy trên **máy thật** đã đăng ký vân tay. Nếu dùng máy ảo Android:
Settings → Security → thêm vân tay, sau đó trong Extended controls → Fingerprint → *Touch sensor*.

Kiểm tra:

```bash
flutter analyze
flutter test
```

## Quy trình Git

1. `git checkout -b <ten-nhanh>`
2. Commit, sau đó `git push -u origin <ten-nhanh>`
3. Tạo Pull Request vào `main` để duyệt và gộp.
