// avatar_picker_stub.dart — Triển khai dự phòng của bộ chọn ảnh đại diện ngoài Web.
import 'package:flutter/widgets.dart';

import '../../core/network/api_client.dart';

// Native tiếp tục dùng file_selector trong ProfileScreen.
/// Thành phần BrowserAvatarPicker dùng cho triển khai dự phòng của bộ chọn ảnh đại diện ngoài Web.
class BrowserAvatarPicker extends StatelessWidget {
  /// Khởi tạo BrowserAvatarPicker với các dữ liệu và phụ thuộc được truyền vào.
  const BrowserAvatarPicker({
    super.key,
    required this.disabled,
    required this.onSelected,
    required this.onError,
    required this.onBusy,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final bool disabled;
  final Future<void> Function(UploadImage) onSelected;
  final ValueChanged<String> onError;
  final ValueChanged<bool> onBusy;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Triển khai dự phòng của bộ chọn ảnh đại diện ngoài Web.
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
