# Phân công – GK_LTDD: biometric_storage (Xác thực vân tay / Face ID)

Làm theo **2 giai đoạn**:
1. **Giai đoạn 1 – Công việc (làm trước):** code và kiểm thử. Mỗi người 1 file code và 1 việc phụ, khối lượng ngang nhau.
2. **Giai đoạn 2 – Slide và thuyết trình (làm sau):** chỉ bắt đầu khi app đã chạy hoàn chỉnh.

Khung project đã chạy được. Việc còn lại được đánh dấu `TODO(Tên)` trong code.

---

# GIAI ĐOẠN 1 – CÔNG VIỆC

| | Tô Minh Thức (NT) | Phan Thanh Trọng | Phạm Thái Phong |
|---|---|---|---|
| **File code** | `screens/lock_screen.dart` (khoá ứng dụng) | `services/biometric_service.dart` | `screens/secret_note_screen.dart` |
| **Việc phụ** | Quản lý repo, duyệt và gộp PR, README | Cấu hình Android/iOS, sửa lỗi build | Kiểm thử máy thật, quay video demo |
| **Nhánh Git** | `feature/lock-screen` | `feature/service` | `feature/ui` |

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

## Phan Thanh Trọng

**Code: `lib/services/biometric_service.dart`**
- [ ] `describeSupport()`: đủ tất cả các giá trị `CanAuthenticateResponse`, câu tiếng Việt dễ hiểu.
- [ ] `_guard()`: xử lý riêng `userCanceled`, `canceled`, `timeout`, `unknown`.
- [ ] Thêm tham số tên storage (cho màn hình khoá của Thức). **Làm việc này đầu tiên**, vì Thức cần dùng.
- [ ] Thử `StorageFileInitOptions`: `authenticationValidityDurationSeconds` (-1 hoặc 30) và `androidBiometricOnly`, ghi lại kết quả.

**Việc phụ**
- [ ] Kiểm tra lại cấu hình (đã làm sẵn): `USE_BIOMETRIC`, `FlutterFragmentActivity`,
      `Theme.AppCompat`, `NSFaceIDUsageDescription`. Hiểu và giải thích được vì sao cần từng mục.
- [ ] Sửa lỗi build Android cần JDK 17 (cài JDK 17 hoặc dùng foojay toolchain), hướng dẫn lại cho cả nhóm.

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

## Tiến độ giai đoạn 1

| Mốc | Việc |
|---|---|
| Ngày 1 | Thức đẩy khung lên. Cả nhóm clone, chạy thử, tạo nhánh. Trọng sửa lỗi JDK 17 |
| Ngày 2 | Trọng thêm tham số tên storage. Thức và Phong làm phần giao diện |
| Ngày 3–4 | Hoàn thành file code của mình, tạo PR. Thức duyệt và gộp |
| Ngày 5 | Ghép hoàn chỉnh, Phong kiểm thử máy thật và quay video |

**Điều kiện chuyển sang giai đoạn 2:** app chạy trên máy thật, đủ 3 tính năng
(khoá app, lưu/mở/xoá ghi chú, xử lý lỗi), các PR đã gộp vào `main`.

---

# GIAI ĐOẠN 2 – SLIDE VÀ THUYẾT TRÌNH (làm sau)

Mỗi người làm khoảng 4–5 slide về **chính phần mình đã code**, thuyết trình khoảng 5 phút.

| | Thức | Trọng | Phong |
|---|---|---|---|
| **Slide** | Mở đầu, lý thuyết, so sánh với `local_auth`, kiến trúc, kết luận | Cài đặt, API, bảng mã lỗi, code mẫu service | Sơ đồ luồng, ảnh chụp màn hình, kết quả kiểm thử |
| **Thuyết trình** | Phút 0–5 | Phút 5–10 | Phút 10–15 (demo trực tiếp) |

Thức ghép slide chung, cả nhóm tập thuyết trình ít nhất 1 lần trước ngày nộp.

---

## Quy tắc chung
- Chỉ sửa file của mình. Muốn sửa file người khác thì báo trước.
- Mỗi người tự commit và tạo PR bằng tài khoản của mình để giảng viên thấy phần đóng góp.
- Commit message viết rõ ràng, ví dụ: `feat(service): xử lý AuthException timeout`.
