# Phân công – GK_LTDD: biometric_storage (Xác thực vân tay / Face ID)

Mỗi người có **4 phần ngang nhau**: 1 file code, 1 phần cấu hình hoặc kiểm thử,
khoảng 4 slide và khoảng 5 phút thuyết trình.
Khung project đã chạy được. Việc còn lại được đánh dấu `TODO(Tên)` trong code.

## Tổng quan

| | Tô Minh Thức (NT) | Phan Thanh Trọng | Phạm Thái Phong |
|---|---|---|---|
| **File code** | `screens/lock_screen.dart` (khoá ứng dụng) | `services/biometric_service.dart` | `screens/secret_note_screen.dart` |
| **Việc phụ** | Quản lý repo, duyệt và gộp PR, README | Cấu hình Android/iOS, bảng mã lỗi | Kiểm thử máy thật, quay video demo |
| **Slide** | Mở đầu, lý thuyết, so sánh, kết luận | Cài đặt, API, xử lý lỗi | Luồng hoạt động, ảnh chụp màn hình, demo |
| **Thuyết trình** | Phút 0–5 | Phút 5–10 | Phút 10–15 (demo trực tiếp) |
| **Nhánh Git** | `feature/lock-screen` | `feature/service` | `feature/ui` |

---

## Tô Minh Thức – Nhóm trưởng

**Code: `lib/screens/lock_screen.dart`**
- [ ] Mở app thì gọi `checkSupport()`. Nếu máy không hỗ trợ thì cho vào và báo lý do.
- [ ] Lần đầu: ghi một khoá vào storage `app_lock`. Các lần sau: đọc storage đó để mở khoá.
- [ ] Thành công thì sang `HomeScreen`. Thất bại hoặc bấm huỷ thì ở lại và hiện lỗi.
- [ ] Bàn với Trọng: thêm tham số tên storage cho `BiometricService`.

**Việc phụ**
- [ ] Đẩy khung lên GitHub, nhắc Phong chấp nhận lời mời vào repo.
- [ ] Duyệt và gộp PR của Trọng và Phong, xử lý xung đột nếu có.
- [ ] Hoàn thiện README.

**Slide (4–5 slide)**
- [ ] Sinh trắc học là gì, vì sao cần.
- [ ] Giới thiệu `biometric_storage`, bảng so sánh với `local_auth`.
- [ ] Sơ đồ kiến trúc: Flutter → MethodChannel → Android Keystore / iOS Keychain (Secure Enclave).
- [ ] Ưu, nhược điểm (Web/Windows không có sinh trắc học), kết luận, hướng phát triển.

---

## Phan Thanh Trọng

**Code: `lib/services/biometric_service.dart`**
- [ ] `describeSupport()`: đủ tất cả các giá trị `CanAuthenticateResponse`, câu tiếng Việt dễ hiểu.
- [ ] `_guard()`: xử lý riêng `userCanceled`, `canceled`, `timeout`, `unknown`.
- [ ] Thêm tham số tên storage (cho màn hình khoá của Thức).
- [ ] Thử `StorageFileInitOptions`: `authenticationValidityDurationSeconds` (-1 hoặc 30) và `androidBiometricOnly`, ghi lại kết quả để trình bày.

**Việc phụ**
- [ ] Kiểm tra lại cấu hình (đã làm sẵn): `USE_BIOMETRIC`, `FlutterFragmentActivity`,
      `Theme.AppCompat`, `NSFaceIDUsageDescription`. Hiểu và giải thích được vì sao cần từng mục.
- [ ] Sửa lỗi build JDK 17 nếu máy gặp (cài JDK 17 hoặc dùng foojay toolchain).

**Slide (4–5 slide)**
- [ ] Các bước cài đặt: `flutter pub add`, cấu hình Android, cấu hình iOS.
- [ ] Giải thích API: `canAuthenticate`, `getStorage`, `read`, `write`, `delete`, `PromptInfo`.
- [ ] Bảng mã lỗi và cách xử lý.
- [ ] Đoạn code mẫu ngắn của service.

---

## Phạm Thái Phong

**Code: `lib/screens/secret_note_screen.dart`**
- [ ] Làm đẹp giao diện: icon vân tay lớn, trạng thái khoá/mở, màu sắc.
- [ ] Thay dòng trạng thái bằng SnackBar hoặc dialog, màu xanh khi thành công, đỏ khi lỗi.
- [ ] Tuỳ chỉnh `PromptInfo` (tiêu đề, mô tả, nút huỷ tiếng Việt).
- [ ] Ô nhập trống thì không cho bấm Lưu. Hỏi xác nhận trước khi Xoá.

**Việc phụ**
- [ ] Kiểm thử trên máy thật: lưu, mở, xoá thành công; bấm huỷ; quét sai nhiều lần;
      máy chưa đăng ký vân tay. Ghi kết quả vào bảng.
- [ ] Quay video demo dự phòng (phòng khi máy lỗi lúc thuyết trình).

**Slide (4–5 slide)**
- [ ] Sơ đồ luồng: Nhập ghi chú → Lưu → quét vân tay → mã hoá → Mở → quét → giải mã.
- [ ] Ảnh chụp màn hình các bước.
- [ ] Bảng kết quả kiểm thử.
- [ ] Demo trực tiếp.

---

## Tiến độ đề xuất

| Mốc | Việc |
|---|---|
| Ngày 1 | Thức đẩy khung lên. Cả nhóm clone, chạy thử, tạo nhánh của mình |
| Ngày 2–4 | Mỗi người làm file code của mình, tạo PR. Thức duyệt và gộp |
| Ngày 5 | Ghép hoàn chỉnh, Phong kiểm thử máy thật và quay video |
| Ngày 6 | Ghép slide chung (Thức), tập thuyết trình |
| Ngày 7 | Thuyết trình |

## Quy tắc chung
- Chỉ sửa file của mình. Muốn sửa file người khác thì báo trước.
- Mỗi người tự commit và tạo PR bằng tài khoản của mình để giảng viên thấy phần đóng góp.
- Commit message viết rõ ràng, ví dụ: `feat(service): xử lý AuthException timeout`.
