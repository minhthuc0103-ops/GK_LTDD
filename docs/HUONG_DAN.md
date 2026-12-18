# Hướng dẫn sử dụng Biometric Storage Authentication

Tài liệu này hướng dẫn cách dùng từng màn hình của app và cách bật đăng nhập bằng vân tay hoặc Face ID.

Video demo: https://youtu.be/-j5I013mT-Y

## 1. Yêu cầu

- Điện thoại Android 7.0 (API 24) trở lên, hoặc iPhone có Face ID / Touch ID.
- Muốn đăng nhập bằng sinh trắc học thì máy phải đặt khoá màn hình và đăng ký sẵn vân tay (hoặc khuôn mặt) trong Cài đặt của điện thoại.

## 2. Tạo tài khoản và đăng nhập

1. Mở app lần đầu, màn hình Splash chuyển sang trang tạo tài khoản.
2. Nhập họ tên, tên đăng nhập và mật khẩu (ít nhất 6 ký tự, nhập 2 lần).
3. Lần sau mở app, tên tài khoản dùng gần nhất hiện sẵn, chỉ cần nhập mật khẩu.

Nhập sai mật khẩu 5 lần thì app khoá ô đăng nhập 30 giây. Nút "Đổi tài khoản" dùng khi một máy có nhiều tài khoản; mỗi tài khoản có kho dữ liệu riêng.

## 3. Bật đăng nhập bằng vân tay / Face ID

Vào Cài đặt, bấm "Đăng nhập bằng sinh trắc học" rồi chọn một chế độ:

- "Bảo mật cao (vân tay)": dùng thư viện `biometric_storage`. Khoá dữ liệu được cất trong Android Keystore (iPhone: Keychain), chỉ lấy ra được sau khi quét đúng. Trên iPhone, mục này hiện là "Đăng nhập bằng Face ID".
- "Dễ dùng (cho phép khuôn mặt)": chỉ có trên Android, dùng thư viện `local_auth`. Chấp nhận cả nhận diện khuôn mặt 2D nhưng bảo mật thấp hơn, app sẽ hỏi lại trước khi bật.
- "Tắt đăng nhập bằng sinh trắc học".

Sau khi bật, màn hình đăng nhập có thêm nút quét. Quét đúng là vào thẳng Trang chủ; bấm Huỷ hoặc quét sai thì vẫn đăng nhập được bằng mật khẩu.

Android tự chọn cảm biến, app không chọn được. Trên máy Android 10 như OPPO F9, nếu máy có cả vân tay và khuôn mặt thì hộp quét luôn dùng vân tay. Muốn thử đăng nhập bằng khuôn mặt trên máy này, phải xoá vân tay trong Cài đặt điện thoại và chọn chế độ "Dễ dùng".

Khi thêm hoặc xoá vân tay / khuôn mặt trên điện thoại, khoá cũ mất hiệu lực. App sẽ báo lỗi và cần bật lại sinh trắc học trong Cài đặt.

## 4. Quên mật khẩu

Bấm "Quên mật khẩu?" ở màn hình đăng nhập rồi quét vân tay / Face ID để đặt mật khẩu mới. Cách này chỉ dùng được khi tài khoản đã bật sinh trắc học từ trước. App không lưu mật khẩu, nên nếu chưa bật sinh trắc học thì không có cách lấy lại dữ liệu.

## 5. Các màn hình chính

- Trang chủ: lời chào, số ghi chú, ô tìm kiếm, ghi chú đã ghim và ghi chú gần đây.
- Ghi chú: tiêu đề, nội dung, danh mục, màu thẻ, ghim hoặc bỏ ghim. Xoá thì ghi chú vào Thùng rác.
- Danh mục: Cá nhân, Học tập, Công việc, Nhật ký, Ý tưởng; bấm vào để lọc ghi chú.
- Nhật ký: mỗi ngày một trang, có chọn tâm trạng, xem theo dòng thời gian hoặc theo ngày.
- Kho riêng tư: cất ảnh và tài liệu đã mã hoá. Mỗi lần mở kho phải xác thực lại.
- Thùng rác: khôi phục, xoá vĩnh viễn (có hỏi lại) hoặc dọn sạch.
- Trung tâm bảo mật: mức bảo mật hiện tại, trạng thái sinh trắc học, tự khoá, lần đăng nhập gần nhất.
- Cài đặt: sinh trắc học, đổi mật khẩu, thời gian tự khoá, giao diện sáng / tối, sao lưu và khôi phục, đổi tên, đổi tài khoản, xoá tài khoản.

App tự khoá khi rời app hoặc khi không thao tác quá thời gian đã chọn (ngay lập tức, 30 giây, 1 phút, 5 phút, hoặc không tự khoá).

## 6. Lỗi thường gặp

| App báo | Cách xử lý |
|---|---|
| Máy chưa đăng ký vân tay | Vào Cài đặt điện thoại, mục Bảo mật, thêm vân tay rồi bật lại trong app |
| Vân tay trên máy đã thay đổi nên khoá cũ không còn hợp lệ | Tắt rồi bật lại sinh trắc học trong app |
| Quét sai quá nhiều lần, cảm biến đang bị khoá tạm thời | Đợi khoảng 30 giây hoặc đăng nhập bằng mật khẩu |
| Không bật được chế độ Bảo mật cao | Máy chỉ có khuôn mặt 2D (loại yếu); dùng chế độ Dễ dùng hoặc đăng ký vân tay |
