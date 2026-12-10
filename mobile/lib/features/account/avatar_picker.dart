// avatar_picker.dart — Chọn triển khai tải ảnh đại diện theo nền tảng bằng conditional export.
export 'avatar_picker_stub.dart'
    if (dart.library.js_interop) 'avatar_picker_web.dart';
