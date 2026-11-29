import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../auth/auth_controller.dart';
import 'account_controller.dart';
import 'account_widgets.dart';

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

Future<UploadImage?> pickAccountImage() async {
  final file = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(
        label: 'Ảnh đại diện',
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
      if (mounted && image != null) controller.selectImage(image);
    } on FormatException catch (failure) {
      if (mounted) setState(() => pickerError = failure.message);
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

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final ok = await controller.save(name.text);
    if (mounted && ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => PopScope(
      canPop: !controller.busy,
      child: Scaffold(
        key: const ValueKey('account-profile'),
        backgroundColor: ProfileColors.background,
        appBar: AppBar(
          title: const Text('Thông tin cá nhân'),
          backgroundColor: ProfileColors.header,
          foregroundColor: ProfileColors.headerText,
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
                      onPressed: controller.busy || controller.uncertain
                          ? null
                          : controller.removeImage,
                      child: const Text('Xóa ảnh'),
                    ),
                ],
              ),
              const Text(
                'JPEG, PNG, WebP · Tối đa 5 MB',
                textAlign: TextAlign.center,
                style: TextStyle(color: ProfileColors.secondary, fontSize: 12),
              ),
              const SizedBox(height: 28),
              TextFormField(
                key: const ValueKey('profile-name'),
                controller: name,
                maxLength: 255,
                enabled: !controller.busy && !controller.uncertain,
                validator: AuthController.validateName,
                textInputAction: TextInputAction.done,
                style: const TextStyle(color: ProfileColors.text),
                decoration: const InputDecoration(
                  labelText: 'Họ và tên',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Số điện thoại: ${widget.auth.user?.phone ?? ''}',
                style: const TextStyle(color: ProfileColors.secondary),
              ),
              const SizedBox(height: 20),
              if (pickerError != null || controller.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    pickerError ?? controller.error!,
                    style: const TextStyle(color: ProfileColors.error),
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
                  onPressed: controller.busy || choosing ? null : save,
                  child: Text(controller.busy ? 'Đang lưu…' : 'Lưu thay đổi'),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
