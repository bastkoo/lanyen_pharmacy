import 'package:file_selector/file_selector.dart';

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../auth/auth_controller.dart';
import 'account_controller.dart';
import 'account_widgets.dart';
import 'avatar_picker.dart';

import 'package:flutter/foundation.dart';

class ProfileColors {
  ProfileColors._();
  // Nền trang sửa thông tin cá nhân.
  static const background = AppColors.background;
  // Nền Appbar và chữ Appbar.
  static const header = AppColors.appBarBackground;
  // Chữ tiêu đề và nút quay lại.
  static const headerText = AppColors.appBarForeground;
  // Nội dung thông tin cá nhân và chữ nhập liệu.
  static const text = AppColors.textPrimary;
  // Mô tả dung lượng ảnh và số điện thoại.
  static const secondary = AppColors.textSecondary;
  // Thông báo lỗi lưu hồ sơ.
  static const error = AppColors.error;
  // Biểu tượng và đường dẫn chọn ảnh.
  static const primary = AppColors.primaryDark;
}

Future<UploadImage?> pickAccountImage({String label = 'Ảnh đại diện'}) async {
  final file = await openFile(
    acceptedTypeGroups: [
      XTypeGroup(
        label: label,
        extensions: ['jpg', 'jpeg', 'png', 'webp'],
        mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
        uniformTypeIdentifiers: ['public.image'],
      ),
    ],
  );
  if (file == null) return null;
  if (await file.length() > 5 * 1024 * 1024) {
    throw const FormatException('Chọn ảnh có dung lượng tối đa 5 MB.');
  }
  final extension = file.name.split('.').last.toLowerCase();
  final mime = const {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
  }[extension];
  if (mime == null) {
    throw const FormatException('Chọn ảnh JPEG, PNG hoặc WebP.');
  }
  final bytes = await file.readAsBytes();
  if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
    throw const FormatException('Ảnh trống hoặc vượt quá 5 MB.');
  }
  return UploadImage(bytes, file.name, mime);
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.auth, this.pickImage});
  final AuthController auth;
  final Future<UploadImage?> Function()? pickImage;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final controller = ProfileController(widget.auth);
  late final name = TextEditingController(text: widget.auth.user!.name);
  final form = GlobalKey<FormState>();
  String? pickerError;
  bool choosing = false;
  bool closing = false;
  @override
  void dispose() {
    controller.dispose();
    name.dispose();
    super.dispose();
  }

  Future<void> choose() async {
    if (choosing || controller.busy || controller.uncertain) return;
    setState(() {
      choosing = true;
      pickerError = null;
    });
    try {
      final image = await (widget.pickImage ?? pickAccountImage)();
      if (mounted && image != null) await acceptImage(image);
    } on FormatException catch (failure) {
      if (mounted) setState(() => pickerError = failure.message);
    } on MissingPluginException {
      if (mounted) {
        setState(
          () => pickerError = 'Bộ chọn ảnh chưa được nạp. Hãy đóng và chạy lại ứng dụng; nếu dùng trình duyệt, hãy tải lại trang.',
        );
      }
    } on UnimplementedError {
      if (mounted) {
        setState(
          () => pickerError = 'Bộ chọn ảnh chưa được nạp. Hãy đóng và chạy lại ứng dụng; nếu dùng trình duyệt, hãy tải lại trang.',
        );
      }
    } on UnsupportedError {
      if (mounted) {
        setState(
          () => pickerError = 'Thiết bị chưa hỗ trợ bộ chọn ảnh. Hãy thử trên trình duyệt hoặc thiết bị khác.',
        );
      }
    } on Exception {
      if (mounted) {
        setState(
          () => pickerError = 'Chưa mở được bộ chọn ảnh. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => choosing = false);
    }
  }

  Future<void> acceptImage(UploadImage image) async {
    try {
      final codec = await ui.instantiateImageCodec(
        image.bytes,
        targetWidth: 512,
      );
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
      if (mounted) controller.selectImage(image);
    } on Object {
      if (mounted) {
        setState(
          () => pickerError = 'Không đọc được nội dung ảnh. Vui lòng chọn ảnh JPEG, PNG hoặc WebP khác.',
        );
      }
    }
  }

  Future<void> save() async {
    if (closing || controller.busy || choosing) return;
    if (!form.currentState!.validate()) return;
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    final ok = await controller.save(name.text);
    if (!mounted || !ok || route?.isCurrent != true) return;
    setState(() => closing = true);
    // Phản hồi lưu cập nhật cả AuthController và trang dưới. Chờ chúng xây lại
    // xong rồi mới pop; không pop tiếp trang dưới nếu người dùng đã quay lại.
    await WidgetsBinding.instance.endOfFrame;
    if (mounted && route?.isCurrent == true) navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => PopScope(
      canPop: !controller.busy,
      child: Scaffold(
        key: const ValueKey('account-profile'),
        backgroundColor: AppColors.resolve(context, ProfileColors.background),
        appBar: AppBar(
          title: const Text('Thông tin cá nhân'),
          backgroundColor: AppColors.resolveHeader(
            context,
            ProfileColors.header,
          ),
          foregroundColor: AppColors.resolveHeader(
            context,
            ProfileColors.headerText,
          ),
        ),
        body: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: AccountAvatar(
                  url: controller.avatar,
                  bytes: controller.image?.bytes,
                  size: 104,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                children: [
                  if (kIsWeb && widget.pickImage == null)
                    BrowserAvatarPicker(
                      key: const ValueKey('profile-browser-picker'),
                      disabled:
                          controller.busy || controller.uncertain || choosing,
                      onSelected: acceptImage,
                      onError: (error) {
                        if (mounted) setState(() => pickerError = error);
                      },
                      onBusy: (value) {
                        if (mounted) {
                          setState(() {
                            choosing = value;
                            if (value) pickerError = null;
                          });
                        }
                      },
                    )
                  else
                    TextButton.icon(
                      key: const ValueKey('profile-choose-image'),
                      onPressed:
                          controller.busy || controller.uncertain || choosing
                          ? null
                          : choose,
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: Text(choosing ? 'Đang chọn ảnh…' : 'Chọn ảnh'),
                    ),
                  if (controller.avatar != null || controller.image != null)
                    TextButton(
                      onPressed:
                          controller.busy || controller.uncertain || choosing
                          ? null
                          : controller.removeImage,
                      child: const Text('Xóa ảnh'),
                    ),
                ],
              ),
              Text(
                'JPEG, PNG, WebP · Tối đa 5 MB',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.resolve(context, ProfileColors.secondary),
                  fontSize: 12,
                ),
              ),
              if (controller.image case final selected?) ...[
                const SizedBox(height: 12),
                Text(
                  'Đã chọn: ${selected.filename}',
                  key: const ValueKey('profile-selected-image'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.resolve(context, ProfileColors.primary),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Nhấn “Lưu thay đổi” để cập nhật ảnh đại diện.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.resolve(context, ProfileColors.secondary),
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 28),
              TextFormField(
                key: const ValueKey('profile-name'),
                controller: name,
                maxLength: 255,
                enabled: !controller.busy && !controller.uncertain,
                validator: AuthController.validateName,
                textInputAction: TextInputAction.done,
                style: TextStyle(
                  color: AppColors.resolve(context, ProfileColors.text),
                ),
                decoration: const InputDecoration(
                  labelText: 'Họ và tên',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Số điện thoại: ${widget.auth.user?.displayPhone ?? ''}',
                style: TextStyle(
                  color: AppColors.resolve(context, ProfileColors.secondary),
                ),
              ),
              const SizedBox(height: 20),
              if (pickerError != null || controller.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    pickerError ?? controller.error!,
                    style: TextStyle(
                      color: AppColors.resolve(context, ProfileColors.error),
                    ),
                  ),
                ),
              if (controller.uncertain)
                OutlinedButton(
                  onPressed: controller.busy
                      ? null
                      : () async {
                          final read = await controller.reload();
                          if (context.mounted && read) {
                            Navigator.pop(context, false);
                          }
                        },
                  child: const Text('Kiểm tra lại hồ sơ'),
                )
              else
                FilledButton(
                  key: const ValueKey('profile-save'),
                  onPressed: controller.busy || choosing || closing
                      ? null
                      : save,
                  child: Text(controller.busy ? 'Đang lưu…' : 'Lưu thay đổi'),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
