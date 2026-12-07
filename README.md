# GK_LTDD – biometric_storage: Xác thực vân tay / Face ID

Bài tập giữa kỳ môn Lập trình di động.
Ứng dụng demo **"Ghi chú bí mật"**: ghi chú được mã hoá bằng khoá trong phần cứng
(Android Keystore / iOS Keychain). Chỉ đọc được sau khi quét vân tay hoặc Face ID.

## Thành viên

| Thành viên | MSSV | Phụ trách |
|---|---|---|
| Tô Minh Thức (nhóm trưởng) | 2380602201 | Lý thuyết, khoá ứng dụng `lock_screen.dart`, README, gộp PR |
| Phan Thanh Trọng | 2380602351 | Cài đặt và cấu hình, `services/biometric_service.dart`, xử lý lỗi |
| Phạm Thái Phong | 2380601685 | Giao diện `screens/secret_note_screen.dart`, demo, kiểm thử |

## Cấu trúc

```
lib/
├── main.dart                      # Thức
├── screens/
│   ├── lock_screen.dart           # Thức (khoá ứng dụng)
│   ├── home_screen.dart           # Thức
│   └── secret_note_screen.dart    # Phong
└── services/
    └── biometric_service.dart     # Trọng
```

Việc còn lại của từng người được đánh dấu `TODO(Tên)` trong code. Chi tiết xem [PHAN_CONG.md](PHAN_CONG.md).

## Cấu hình đã làm sẵn

- **Android:** `minSdk` mặc định của Flutter là 24 (biometric_storage cần ≥ 23), quyền `USE_BIOMETRIC`, `MainActivity` kế thừa
  `FlutterFragmentActivity`, theme `Theme.AppCompat`.
- **iOS:** `NSFaceIDUsageDescription` trong `Info.plist`.

## Chạy

```bash
flutter pub get
flutter run
```

Nên chạy trên **máy thật** đã đăng ký vân tay. Nếu dùng máy ảo Android:
Settings → Security → thêm vân tay, sau đó trong Extended controls → Fingerprint → *Touch sensor*.

## Quy trình Git

1. `git checkout -b feature/<ten-phan>` (ví dụ `feature/service`, `feature/ui`)
2. Commit, sau đó `git push -u origin feature/<ten-phan>`
3. Tạo Pull Request vào `main`, nhóm trưởng duyệt và gộp.
