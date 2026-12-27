// avatar_picker_web.dart — Bộ chọn tệp ảnh đại diện dành riêng cho trình duyệt.
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Bộ chọn tệp ảnh đại diện dành riêng cho trình duyệt; giữ nguyên các slot và chú thích màu hiện có.
class BrowserAvatarPickerColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  BrowserAvatarPickerColors._();
  // Chữ và biểu tượng chọn ảnh.
  static const foreground = AppColors.primaryDark;
  // Chữ khi đang lưu hoặc kiểm tra ảnh.
  static const disabled = AppColors.textSecondary;
  // Viền chọn ảnh khi điều hướng bằng bàn phím.
  static const focus = AppColors.primaryDark;
  // Viền trong suốt khi chưa AppColors.resolve(context, focus).
  static const idleBorder = AppColors.appBarSurfaceTint;
}

// Người dùng nhấn trực tiếp input của trình duyệt: không phụ thuộc plugin hoặc
// lời gọi click() sau sự kiện Flutter. Hủy hộp chọn không khóa nút Chọn ảnh.
/// Thành phần BrowserAvatarPicker dùng cho bộ chọn tệp ảnh đại diện dành riêng cho trình duyệt.
class BrowserAvatarPicker extends StatefulWidget {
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

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<BrowserAvatarPicker> createState() => _BrowserAvatarPickerState();
}

/// Trạng thái và vòng đời của widget BrowserAvatarPicker.
class _BrowserAvatarPickerState extends State<BrowserAvatarPicker> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  web.HTMLInputElement? input;
  bool focused = false;
  // ==================== VÒNG ĐỜI ====================
  /// didUpdateWidget: Đồng bộ state khi widget cha cung cấp cấu hình mới.
  @override
  void didUpdateWidget(covariant BrowserAvatarPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    input?.disabled = widget.disabled;
  }

  /// selected: Tải danh sách thuốc đã chọn trong chương trình.
  Future<void> selected() async {
    final file = input?.files?.item(0);
    if (file == null || widget.disabled) return;
    widget.onBusy(true);
    try {
      final mime = const {
        'jpg': 'image/jpeg',
        'jpeg': 'image/jpeg',
        'png': 'image/png',
        'webp': 'image/webp',
      }[file.name.split('.').last.toLowerCase()];
      if (mime == null || (file.type.isNotEmpty && file.type != mime)) {
        throw const FormatException('Chọn ảnh JPEG, PNG hoặc WebP hợp lệ.');
      }
      if (file.size == 0 || file.size > 5 * 1024 * 1024) {
        throw const FormatException('Ảnh trống hoặc vượt quá 5 MB.');
      }
      final bytes = (await file.arrayBuffer().toDart).toDart.asUint8List();
      if (mounted) await widget.onSelected(UploadImage(bytes, file.name, mime));
    } on FormatException catch (error) {
      if (mounted) widget.onError(error.message);
    } on Object {
      if (mounted) widget.onError('Chưa đọc được ảnh. Vui lòng chọn lại tệp.');
    } finally {
      input?.value = '';
      if (mounted) widget.onBusy(false);
    }
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Bộ chọn tệp ảnh đại diện dành riêng cho trình duyệt.
  @override
  Widget build(BuildContext context) => Container(
    height: MediaQuery.textScalerOf(context).scale(14) * 2 + 20,
    width: 170,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      border: Border.all(
        color: focused
            // Viền chọn ảnh khi điều hướng bằng bàn phím.
            ? AppColors.resolve(context, BrowserAvatarPickerColors.focus)
            // Viền trong suốt khi chưa AppColors.resolve(context, focus).
            : AppColors.resolve(context, BrowserAvatarPickerColors.idleBorder),
        width: 2,
      ),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_a_photo_outlined,
                size: 20,
                color: widget.disabled
                    // Chữ khi đang lưu hoặc kiểm tra ảnh.
                    ? AppColors.resolve(
                        context,
                        // Chữ khi đang lưu hoặc kiểm tra ảnh.
                        BrowserAvatarPickerColors.disabled,
                      )
                    // Chữ và biểu tượng chọn ảnh.
                    : AppColors.resolve(
                        context,
                        // Chữ và biểu tượng chọn ảnh.
                        BrowserAvatarPickerColors.foreground,
                      ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Chọn ảnh',
                  style: TextStyle(
                    color: widget.disabled
                        // Chữ khi đang lưu hoặc kiểm tra ảnh.
                        ? AppColors.resolve(
                            context,
                            // Chữ khi đang lưu hoặc kiểm tra ảnh.
                            BrowserAvatarPickerColors.disabled,
                          )
                        // Chữ và biểu tượng chọn ảnh.
                        : AppColors.resolve(
                            context,
                            // Chữ và biểu tượng chọn ảnh.
                            BrowserAvatarPickerColors.foreground,
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
        HtmlElementView.fromTagName(
          tagName: 'input',
          onElementCreated: (element) {
            input = element as web.HTMLInputElement;
            input!
              ..type = 'file'
              ..accept = '.jpg,.jpeg,.png,.webp'
              ..disabled = widget.disabled;
            input!.setAttribute('aria-label', 'Chọn ảnh đại diện');
            input!.style
              ..opacity = '0'
              ..width = '100%'
              ..height = '100%'
              ..cursor = 'pointer';
            input!.addEventListener(
              'focus',
              ((web.Event event) {
                if (mounted) setState(() => focused = true);
              }).toJS,
            );
            input!.addEventListener(
              'blur',
              ((web.Event event) {
                if (mounted) setState(() => focused = false);
              }).toJS,
            );
            input!.addEventListener(
              'change',
              ((web.Event event) {
                selected();
              }).toJS,
            );
          },
        ),
      ],
    ),
  );
}
