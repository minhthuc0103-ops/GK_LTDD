// Thông tin chung của ứng dụng, dùng ở nhiều màn hình.

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Tên hiển thị của ứng dụng.
const kAppName = 'Biometric storage authentication';

/// Tên cách xác thực theo nền tảng: iPhone dùng Face ID, Android dùng vân tay.
String get biometricName =>
    defaultTargetPlatform == TargetPlatform.iOS ? 'Face ID' : 'vân tay';

IconData get biometricIcon =>
    defaultTargetPlatform == TargetPlatform.iOS ? Icons.face : Icons.fingerprint;
