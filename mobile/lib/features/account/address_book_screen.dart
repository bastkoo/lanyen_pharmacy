import 'package:flutter/material.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_colors.dart';
import '../../models/checkout.dart';
import 'account_controller.dart';

class AddressBookColors {
  AddressBookColors._();
  // Nền quản lý địa chỉ.
  static const background = AppColors.background;
  // Nền từng địa chỉ và form.
  static const surface = AppColors.surface;
  // Appbar nhận diện Lan Yến.
  static const header = AppColors.appBarBackground;
  // Chữ và mũi tên Appbar.
  static const headerText = AppColors.appBarForeground;
  // Địa chỉ chính và nội dung nhập liệu.
  static const text = AppColors.textPrimary;
  // Chú thích và địa chỉ mặc định.
  static const secondary = AppColors.textSecondary;
  // Thao tác sửa, thêm, chọn mặc định.
  static const primary = AppColors.primaryDark;
  // Lỗi dữ liệu hoặc thao tác ghi.
  static const error = AppColors.error;
  // Nền nhãn địa chỉ mặc định.
  static const selected = AppColors.primaryLight;
}

class AddressBookScreen extends StatefulWidget {
  const AddressBookScreen({super.key, required this.api});
  final AccountApi api;
  @override
  State<AddressBookScreen> createState() => _AddressBookScreenState();
}

class _AddressBookScreenState extends State<AddressBookScreen> {
  late final controller = AddressBookController(widget.api)..load();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> edit([DeliveryAddress? address]) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              _AddressEditor(controller: controller, address: address),
        ),
      );
  Future<void> delete(DeliveryAddress address) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        backgroundColor: AddressBookColors.surface,
        title: const Text(
          'Xóa địa chỉ?',
          style: TextStyle(color: AddressBookColors.text),
        ),
        content: Text(
          address.full,
          style: const TextStyle(color: AddressBookColors.secondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Giữ địa chỉ'),
          ),
          FilledButton(
            key: const ValueKey('address-confirm-delete'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa địa chỉ'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) await controller.delete(address.id);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Scaffold(
      key: const ValueKey('account-addresses'),
      backgroundColor: AddressBookColors.background,
      appBar: AppBar(
        title: const Text('Quản lý địa chỉ'),
        backgroundColor: AddressBookColors.header,
        foregroundColor: AddressBookColors.headerText,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await controller.load();
        },
        color: AddressBookColors.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            OutlinedButton.icon(
              key: const ValueKey('address-add'),
              onPressed:
                  controller.busy || controller.loading || controller.uncertain
                  ? null
                  : () => edit(),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Thêm địa chỉ'),
            ),
            const SizedBox(height: 20),
            if (controller.loading)
              const LinearProgressIndicator(color: AddressBookColors.primary),
            if (controller.error != null) ...[
              Text(
                controller.error!,
                style: const TextStyle(color: AddressBookColors.error),
              ),
              TextButton(
                onPressed: controller.busy || controller.loading
                    ? null
                    : controller.load,
                child: const Text('Tải lại địa chỉ'),
              ),
            ],
            if (!controller.loading &&
                controller.items.isEmpty &&
                controller.error == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  'Bạn chưa có địa chỉ đã lưu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AddressBookColors.secondary),
                ),
              ),
            for (final address in controller.items)
              Container(
                key: ValueKey('address-${address.id}'),
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AddressBookColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: AddressBookColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            address.full,
                            style: const TextStyle(
                              color: AddressBookColors.text,
                              fontWeight: FontWeight.w600,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (address.primary)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AddressBookColors.selected,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Địa chỉ mặc định',
                            style: TextStyle(
                              color: AddressBookColors.primary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          key: ValueKey('address-edit-${address.id}'),
                          onPressed: controller.busy || controller.uncertain
                              ? null
                              : () => edit(address),
                          child: const Text('Sửa'),
                        ),
                        TextButton(
                          key: ValueKey('address-delete-${address.id}'),
                          onPressed: controller.busy || controller.uncertain
                              ? null
                              : () => delete(address),
                          child: const Text('Xóa'),
                        ),
                        if (!address.primary)
                          TextButton(
                            onPressed: controller.busy || controller.uncertain
                                ? null
                                : () => controller.primary(address.id),
                            child: const Text('Đặt làm mặc định'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _AddressEditor extends StatefulWidget {
  const _AddressEditor({required this.controller, this.address});
  final AddressBookController controller;
  final DeliveryAddress? address;
  @override
  State<_AddressEditor> createState() => _AddressEditorState();
}

class _AddressEditorState extends State<_AddressEditor> {
  final form = GlobalKey<FormState>();
  late final city = TextEditingController(text: widget.address?.city ?? '');
  late final ward = TextEditingController(text: widget.address?.ward ?? '');
  late final street = TextEditingController(text: widget.address?.street ?? '');
  @override
  void dispose() {
    city.dispose();
    ward.dispose();
    street.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final navigator = Navigator.of(context);
    final ok = await widget.controller.save({
      'TinhThanh': city.text.trim(),
      'PhuongXa': ward.text.trim(),
      'DiaChiCuThe': street.text.trim(),
    }, id: widget.address?.id);
    if (mounted && ok) navigator.pop();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) => PopScope(
      canPop: !widget.controller.busy,
      child: Scaffold(
        backgroundColor: AddressBookColors.background,
        appBar: AppBar(
          title: Text(widget.address == null ? 'Thêm địa chỉ' : 'Sửa địa chỉ'),
          backgroundColor: AddressBookColors.header,
          foregroundColor: AddressBookColors.headerText,
        ),
        body: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              for (final field in [
                (city, 'Tỉnh / Thành phố', 'city'),
                (ward, 'Phường / Xã', 'ward'),
                (street, 'Số nhà, tên đường', 'street'),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: TextFormField(
                    key: ValueKey('address-field-${field.$3}'),
                    controller: field.$1,
                    maxLength: 255,
                    enabled:
                        !widget.controller.busy && !widget.controller.uncertain,
                    style: const TextStyle(color: AddressBookColors.text),
                    decoration: InputDecoration(labelText: field.$2),
                    validator: (value) =>
                        value == null ||
                            value.trim().isEmpty ||
                            value.runes.any((c) => c < 32)
                        ? 'Vui lòng nhập ${field.$2.toLowerCase()} hợp lệ.'
                        : null,
                  ),
                ),
              if (widget.controller.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    widget.controller.error!,
                    style: const TextStyle(color: AddressBookColors.error),
                  ),
                ),
              if (widget.controller.uncertain)
                OutlinedButton(
                  onPressed: widget.controller.loading
                      ? null
                      : () async {
                          final ok = await widget.controller.load();
                          if (context.mounted && ok) Navigator.pop(context);
                        },
                  child: const Text('Kiểm tra địa chỉ đã lưu'),
                )
              else
                FilledButton(
                  key: const ValueKey('address-save'),
                  onPressed: widget.controller.busy ? null : save,
                  child: Text(
                    widget.controller.busy ? 'Đang lưu…' : 'Lưu địa chỉ',
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
