// Nơi lưu tệp của kho riêng tư và cầu nối chọn / xuất tệp.
// Tách thành lớp riêng để test thay bằng bản chạy trong bộ nhớ.

import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Lưu các tệp ĐÃ MÃ HOÁ vào thư mục riêng của app.
abstract class FileStore {
  Future<void> write(String name, List<int> bytes);
  Future<Uint8List?> read(String name);
  Future<void> delete(String name);
}

class DiskFileStore implements FileStore {
  Directory? _dir;

  Future<Directory> _folder() async {
    if (_dir != null) return _dir!;
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}vault');
    if (!await dir.exists()) await dir.create(recursive: true);
    return _dir = dir;
  }

  Future<File> _file(String name) async =>
      File('${(await _folder()).path}${Platform.pathSeparator}$name');

  @override
  Future<void> write(String name, List<int> bytes) async {
    await (await _file(name)).writeAsBytes(bytes, flush: true);
  }

  @override
  Future<Uint8List?> read(String name) async {
    final f = await _file(name);
    return await f.exists() ? f.readAsBytes() : null;
  }

  @override
  Future<void> delete(String name) async {
    final f = await _file(name);
    if (await f.exists()) await f.delete();
  }
}

/// Một tệp người dùng vừa chọn.
class PickedFile {
  const PickedFile(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}

/// Chọn tệp từ máy và xuất tệp ra ngoài.
class FileGateway {
  const FileGateway();

  Future<PickedFile?> pick({required bool imagesOnly}) async {
    final result = await FilePicker.pickFiles(
      type: imagesOnly ? FileType.image : FileType.any,
      withData: true,
    );
    final file = result?.files.single;
    if (file == null) return null;
    final bytes = file.bytes ??
        (file.path != null ? await File(file.path!).readAsBytes() : null);
    if (bytes == null) return null;
    return PickedFile(file.name, bytes);
  }

  /// Trả về đường dẫn đã lưu, hoặc null nếu người dùng huỷ.
  Future<String?> save(String fileName, Uint8List bytes) =>
      FilePicker.saveFile(fileName: fileName, bytes: bytes);
}
