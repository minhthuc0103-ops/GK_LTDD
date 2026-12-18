# Secret Note – Private Digital Vault

> “Your Notes, Your Secrets.”

Bài tập môn Lập trình di động. Ứng dụng ghi chú riêng tư làm theo đề xuất
*Secret Note*, viết bằng **Flutter** và dùng package **`biometric_storage`**
(vân tay trên Android, Face ID trên iPhone).

## Nội dung nộp bài

| Thành phần | Vị trí |
|---|---|
| Source code Flutter | Thư mục [`lib/`](lib), test trong [`test/`](test) |
| Slide thuyết trình | [`docs/Biometric_Storage_Van_tay_Face_ID.pptx`](docs/Biometric_Storage_Van_tay_Face_ID.pptx) |
| Tài liệu hướng dẫn | [`docs/HUONG_DAN.md`](docs/HUONG_DAN.md) (bản Word: [`docs/Huong_dan_su_dung_Biometric_Storage_Authentication.docx`](docs/Huong_dan_su_dung_Biometric_Storage_Authentication.docx)) |
| Video demo | https://youtu.be/-j5I013mT-Y |

## Chức năng

| Khu vực | Nội dung |
|---|---|
| Splash | Logo, tên, khẩu hiệu; kiểm tra đã có tài khoản chưa |
| Đăng ký | Họ tên, tên đăng nhập, mật khẩu (≥ 6 ký tự, nhập 2 lần). Face ID / vân tay bật sau trong Cài đặt. Nhiều tài khoản trên một máy, mỗi người kho dữ liệu riêng |
| Đăng nhập | Hiện sẵn tên tài khoản dùng gần nhất, chỉ cần nhập mật khẩu hoặc quét Face ID / vân tay. "Đổi tài khoản" để đăng nhập bằng tên đăng nhập khác. Sai 5 lần khoá 30 giây. "Quên mật khẩu?" đặt lại được nếu đã bật sinh trắc học |
| Dashboard | Lời chào, thống kê, tìm kiếm nhanh, ghi chú đã ghim, ghi chú gần đây |
| Note Editor | Tiêu đề, nội dung, danh mục, màu thẻ, ghim / bỏ ghim, chuyển vào thùng rác |
| Categories | Cá nhân, Học tập, Công việc, Nhật ký, Ý tưởng; lọc ghi chú theo danh mục |
| Private Journal | Nhật ký theo ngày, tâm trạng, xem theo dòng thời gian hoặc theo ngày |
| Private Vault | Cất ảnh / tài liệu đã mã hoá; phải xác thực lại mới mở; xem ảnh, xem tệp văn bản, xuất tệp |
| Trash | Khôi phục, xoá vĩnh viễn (có xác nhận), dọn sạch |
| Security Center | Mức bảo mật, mật khẩu, sinh trắc học, tự khoá, thông tin mã hoá, lần đăng nhập gần nhất |
| Settings | Sinh trắc học bật/tắt, đổi mật khẩu, thời gian tự khoá, giao diện sáng/tối, sao lưu & khôi phục, đổi tên / đổi / xoá tài khoản |

Tự khoá: khi rời app hoặc hết thời gian không thao tác (ngay lập tức / 30 giây /
1 phút / 5 phút / không tự khoá).

## Bảo mật (mục 8 của đề xuất)

- Mỗi tài khoản có một **khoá dữ liệu AES-256** ngẫu nhiên.
- Ghi chú, nhật ký, danh sách tệp và từng tệp trong kho được mã hoá
  **AES-256-GCM**, mỗi lần mã hoá dùng **nonce mới**; GCM phát hiện dữ liệu bị sửa.
- Khoá dữ liệu không bao giờ lưu dạng thuần. Nó được bọc theo 2 cách:
  - bằng khoá suy ra từ **mật khẩu** (PBKDF2-HMAC-SHA256, salt riêng, 30.000 vòng);
  - trong storage **`biometric_storage`** có bật xác thực (Android Keystore /
    iOS Keychain), chỉ đọc được sau khi quét sinh trắc học.
- Không lưu mật khẩu. Sai mật khẩu thì giải mã khoá thất bại (MAC sai), nên quên mật khẩu chỉ đặt lại được bằng bản khoá trong Keystore / Keychain (sinh trắc học).
- Dữ liệu đã mã hoá được ghi vào storage `biometric_storage` ở chế độ
  chỉ mã hoá (`authenticationRequired: false`), tệp kho ghi vào thư mục riêng của app.

Khác với đề xuất gốc (Java/XML/SQLite): nhóm làm bằng Flutter để chạy được cả
Android và iPhone; SQLite được thay bằng khối dữ liệu JSON đã mã hoá cho mỗi tài khoản.

## Thành viên

| Thành viên | MSSV |
|---|---|
| Tô Minh Thức | 2380602201 |
| Phan Thanh Trọng | 2380602351 |
| Phạm Thái Phong | 2380601685 |

## Cấu trúc

```
lib/
├── main.dart                     # Khởi động app, theme, tự khoá → về màn hình đăng nhập
├── app_controller.dart           # SecurityManager: tài khoản, phiên, tự khoá, thao tác dữ liệu
├── app_info.dart                 # Tên app, khẩu hiệu, Face ID / vân tay theo nền tảng
├── security/crypto_service.dart  # AES-256-GCM, PBKDF2
├── services/biometric_service.dart # Bọc biometric_storage, câu lỗi tiếng Việt
├── data/
│   ├── account_repository.dart   # Lưu tài khoản, bọc / mở khoá dữ liệu, đọc / ghi dữ liệu mã hoá
│   └── file_store.dart           # Lưu tệp kho đã mã hoá, chọn / xuất tệp
├── models/                       # Account, Note, NoteCategory, JournalEntry, VaultFile, VaultData
├── screens/                      # 10 màn hình theo đề xuất + đăng ký, đổi mật khẩu
├── theme/app_theme.dart          # Tông tím
└── widgets/                      # Ô nhập / nút đăng nhập, NoteCard, logo, avatar, hộp thoại dùng chung
test/
├── security_test.dart            # Mã hoá, đăng nhập, sai mật khẩu, quên mật khẩu, huỷ quét, dữ liệu lỗi, tự khoá...
└── widget_test.dart              # Luồng giao diện chính
```

## Cấu hình đã làm sẵn

- **Android:** `MainActivity` kế thừa `FlutterFragmentActivity`, quyền `USE_BIOMETRIC`,
  theme AppCompat. Trong `android/build.gradle.kts`: ép `compileSdk 36` cho
  `biometric_storage`, và áp plugin Kotlin cho `file_picker` (project tắt
  built-in Kotlin của AGP 9).
- **iOS:** `NSFaceIDUsageDescription`, `NSPhotoLibraryUsageDescription`. Build qua Codemagic.
- **Chỉ dùng `material_ui`**, không dùng `flutter/material.dart`.

## Chạy và kiểm tra

```bash
flutter pub get
flutter run
flutter analyze
flutter test
```

Máy ảo Android: Settings → Security → thêm vân tay; khi app hỏi quét thì vào
Extended controls → Fingerprint → *Touch sensor*.
