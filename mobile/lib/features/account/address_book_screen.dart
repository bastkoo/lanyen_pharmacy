// address_book_screen.dart — Danh sách, thêm, sửa, xóa và chọn địa chỉ nhận hàng mặc định.
import 'package:flutter/material.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_colors.dart';
import '../../models/checkout.dart';
import '../../models/address_location.dart';
import 'account_controller.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Danh sách, thêm, sửa, xóa và chọn địa chỉ nhận hàng mặc định; giữ nguyên các slot và chú thích màu hiện có.
class AddressBookColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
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

/// Thành phần AddressBookScreen dùng cho danh sách, thêm, sửa, xóa và chọn địa chỉ nhận hàng mặc định.
class AddressBookScreen extends StatefulWidget {
  /// Khởi tạo AddressBookScreen với các dữ liệu và phụ thuộc được truyền vào.
  const AddressBookScreen({super.key, required this.api, this.locations});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AccountApi api;
  final ProvinceApi? locations;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<AddressBookScreen> createState() => _AddressBookScreenState();
}

/// Trạng thái và vòng đời của widget AddressBookScreen.
class _AddressBookScreenState extends State<AddressBookScreen> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final controller = AddressBookController(widget.api)..load();
  late final locations = widget.locations ?? ProvinceApi();
  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    controller.dispose();
    if (widget.locations == null) locations.dispose();
    super.dispose();
  }

  /// edit: Mở trình chỉnh sửa dòng giỏ hoặc địa chỉ đang chọn.
  Future<void> edit([DeliveryAddress? address]) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => _AddressEditor(
            controller: controller,
            address: address,
            api: locations,
          ),
        ),
      );

  /// delete: Xác nhận hoặc gửi yêu cầu xóa địa chỉ được chọn.
  Future<void> delete(DeliveryAddress address) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        // Nền từng địa chỉ và form.
        backgroundColor: AppColors.resolve(context, AddressBookColors.surface),
        title: Text(
          'Xóa địa chỉ?',
          style: TextStyle(
            // Địa chỉ chính và nội dung nhập liệu.
            color: AppColors.resolve(context, AddressBookColors.text),
          ),
        ),
        content: Text(
          address.full,
          style: TextStyle(
            // Chú thích và địa chỉ mặc định.
            color: AppColors.resolve(context, AddressBookColors.secondary),
          ),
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

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách, thêm, sửa, xóa và chọn địa chỉ nhận hàng mặc định.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Scaffold(
      key: const ValueKey('account-addresses'),
      // Nền quản lý địa chỉ.
      backgroundColor: AppColors.resolve(context, AddressBookColors.background),
      appBar: AppBar(
        title: const Text('Quản lý địa chỉ'),
        // Appbar nhận diện Lan Yến.
        backgroundColor: AppColors.resolveHeader(
          context,
          // Appbar nhận diện Lan Yến.
          AddressBookColors.header,
        ),
        // Chữ và mũi tên Appbar.
        foregroundColor: AppColors.resolveHeader(
          context,
          // Chữ và mũi tên Appbar.
          AddressBookColors.headerText,
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await controller.load();
        },
        // Thao tác sửa, thêm, chọn mặc định.
        color: AppColors.resolve(context, AddressBookColors.primary),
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
              LinearProgressIndicator(
                // Thao tác sửa, thêm, chọn mặc định.
                color: AppColors.resolve(context, AddressBookColors.primary),
              ),
            if (controller.error != null) ...[
              Text(
                controller.error!,
                style: TextStyle(
                  // Lỗi dữ liệu hoặc thao tác ghi.
                  color: AppColors.resolve(context, AddressBookColors.error),
                ),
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
              Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  'Bạn chưa có địa chỉ đã lưu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    // Chú thích và địa chỉ mặc định.
                    color: AppColors.resolve(
                      context,
                      // Chú thích và địa chỉ mặc định.
                      AddressBookColors.secondary,
                    ),
                  ),
                ),
              ),
            for (final address in controller.items)
              Container(
                key: ValueKey('address-${address.id}'),
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  // Nền từng địa chỉ và form.
                  color: AppColors.resolve(context, AddressBookColors.surface),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          // Thao tác sửa, thêm, chọn mặc định.
                          color: AppColors.resolve(
                            context,
                            // Thao tác sửa, thêm, chọn mặc định.
                            AddressBookColors.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            address.full,
                            style: TextStyle(
                              // Địa chỉ chính và nội dung nhập liệu.
                              color: AppColors.resolve(
                                context,
                                // Địa chỉ chính và nội dung nhập liệu.
                                AddressBookColors.text,
                              ),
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
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            // Nền nhãn địa chỉ mặc định.
                            color: AppColors.resolve(
                              context,
                              // Nền nhãn địa chỉ mặc định.
                              AddressBookColors.selected,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Địa chỉ mặc định',
                            style: TextStyle(
                              // Thao tác sửa, thêm, chọn mặc định.
                              color: AppColors.resolve(
                                context,
                                // Thao tác sửa, thêm, chọn mặc định.
                                AddressBookColors.primary,
                              ),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    Wrap(
                      alignment: WrapAlignment.end,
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

/// Thành phần _AddressEditor dùng cho danh sách, thêm, sửa, xóa và chọn địa chỉ nhận hàng mặc định.
class _AddressEditor extends StatefulWidget {
  /// Khởi tạo _AddressEditor với các dữ liệu và phụ thuộc được truyền vào.
  const _AddressEditor({
    required this.controller,
    required this.api,
    this.address,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AddressBookController controller;
  final ProvinceApi api;
  final DeliveryAddress? address;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<_AddressEditor> createState() => _AddressEditorState();
}

/// Trạng thái và vòng đời của widget AddressEditor.
class _AddressEditorState extends State<_AddressEditor> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final form = GlobalKey<FormState>();
  late final locations = AddressLocationController(
    widget.api,
    city: widget.address?.city ?? '',
    ward: widget.address?.ward ?? '',
  )..load();
  late final street = TextEditingController(text: widget.address?.street ?? '');
  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    locations.dispose();
    street.dispose();
    super.dispose();
  }

  /// save: Kiểm tra dữ liệu và lưu thay đổi, đồng thời quản lý trạng thái chờ và lỗi.
  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    if (!locations.canSave) return;
    final navigator = Navigator.of(context);
    final ok = await widget.controller.save({
      'TinhThanh': locations.city,
      'PhuongXa': locations.ward,
      'DiaChiCuThe': street.text.trim(),
    }, id: widget.address?.id);
    if (mounted && ok) navigator.pop();
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách, thêm, sửa, xóa và chọn địa chỉ nhận hàng mặc định.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.controller, locations]),
    builder: (context, _) => PopScope(
      canPop: !widget.controller.busy,
      child: Scaffold(
        // Nền quản lý địa chỉ.
        backgroundColor: AppColors.resolve(
          context,
          // Nền quản lý địa chỉ.
          AddressBookColors.background,
        ),
        appBar: AppBar(
          title: Text(widget.address == null ? 'Thêm địa chỉ' : 'Sửa địa chỉ'),
          // Appbar nhận diện Lan Yến.
          backgroundColor: AppColors.resolveHeader(
            context,
            // Appbar nhận diện Lan Yến.
            AddressBookColors.header,
          ),
          // Chữ và mũi tên Appbar.
          foregroundColor: AppColors.resolveHeader(
            context,
            // Chữ và mũi tên Appbar.
            AddressBookColors.headerText,
          ),
        ),
        body: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Địa chỉ nhận hàng',
                style: TextStyle(
                  // Địa chỉ chính và nội dung nhập liệu.
                  color: AppColors.resolve(context, AddressBookColors.text),
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Chọn tỉnh/thành phố và phường/xã, sau đó nhập số nhà để nhà thuốc giao hàng chính xác.',
                style: TextStyle(
                  // Chú thích và địa chỉ mặc định.
                  color: AppColors.resolve(
                    context,
                    // Chú thích và địa chỉ mặc định.
                    AddressBookColors.secondary,
                  ),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              _LocationField(
                fieldKey: 'city',
                label: 'Tỉnh / Thành phố',
                value: locations.city,
                loading: locations.loading,
                enabled:
                    !widget.controller.busy &&
                    !widget.controller.uncertain &&
                    !locations.loading &&
                    locations.provinces.isNotEmpty,
                onTap: () async {
                  final result = await chooseLocation(
                    context,
                    'Chọn tỉnh / thành phố',
                    locations.provinces,
                    locations.city,
                  );
                  if (mounted && result != null) {
                    await locations.selectProvince(result);
                  }
                },
              ),
              const SizedBox(height: 20),
              _LocationField(
                fieldKey: 'ward',
                label: 'Phường / Xã',
                value: locations.ward,
                loading: locations.loadingWards,
                enabled:
                    !widget.controller.busy &&
                    !widget.controller.uncertain &&
                    !locations.loadingWards &&
                    locations.wards.isNotEmpty,
                onTap: () async {
                  final result = await chooseLocation(
                    context,
                    'Chọn phường / xã',
                    locations.wards,
                    locations.ward,
                  );
                  if (mounted && result != null) locations.selectWard(result);
                },
              ),
              if (locations.loading || locations.loadingWards)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: LinearProgressIndicator(),
                ),
              if (locations.error != null) ...[
                const SizedBox(height: 12),
                Text(
                  locations.error!,
                  style: TextStyle(
                    // Lỗi dữ liệu hoặc thao tác ghi.
                    color: AppColors.resolve(context, AddressBookColors.error),
                  ),
                ),
                TextButton(
                  onPressed: locations.loading || locations.loadingWards
                      ? null
                      : locations.retry,
                  child: const Text('Tải lại danh mục địa chỉ'),
                ),
              ],
              if (widget.address != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    'Đã lưu: ${widget.address!.full}. Bạn có thể giữ địa chỉ này hoặc chọn lại theo danh mục hiện tại.',
                    style: TextStyle(
                      // Chú thích và địa chỉ mặc định.
                      color: AppColors.resolve(
                        context,
                        // Chú thích và địa chỉ mặc định.
                        AddressBookColors.secondary,
                      ),
                      height: 1.5,
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              for (final field in [(street, 'Số nhà, tên đường', 'street')])
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: TextFormField(
                    key: ValueKey('address-field-${field.$3}'),
                    controller: field.$1,
                    maxLength: 255,
                    enabled:
                        !widget.controller.busy && !widget.controller.uncertain,
                    style: TextStyle(
                      // Địa chỉ chính và nội dung nhập liệu.
                      color: AppColors.resolve(context, AddressBookColors.text),
                    ),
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
                    style: TextStyle(
                      // Lỗi dữ liệu hoặc thao tác ghi.
                      color: AppColors.resolve(
                        context,
                        // Lỗi dữ liệu hoặc thao tác ghi.
                        AddressBookColors.error,
                      ),
                    ),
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
                  onPressed: widget.controller.busy || !locations.canSave
                      ? null
                      : save,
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

/// chooseLocation: Mở bộ chọn tỉnh thành hoặc phường xã.
Future<AddressLocation?> chooseLocation(
  BuildContext context,
  String title,
  List<AddressLocation> items,
  String selected,
) => showModalBottomSheet<AddressLocation>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  // Nền từng địa chỉ và form.
  backgroundColor: AppColors.resolve(context, AddressBookColors.surface),
  showDragHandle: true,
  builder: (_) =>
      _LocationSheet(title: title, items: items, selected: selected),
);

/// Thành phần _LocationField dùng cho danh sách, thêm, sửa, xóa và chọn địa chỉ nhận hàng mặc định.
class _LocationField extends StatelessWidget {
  /// Khởi tạo _LocationField với các dữ liệu và phụ thuộc được truyền vào.
  const _LocationField({
    required this.fieldKey,
    required this.label,
    required this.value,
    required this.enabled,
    required this.loading,
    required this.onTap,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String fieldKey, label, value;
  final bool enabled, loading;
  final VoidCallback onTap;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách, thêm, sửa, xóa và chọn địa chỉ nhận hàng mặc định.
  @override
  Widget build(BuildContext context) => FormField<String>(
    validator: (_) =>
        value.isEmpty ? 'Vui lòng chọn ${label.toLowerCase()}.' : null,
    builder: (state) => Semantics(
      button: true,
      enabled: enabled,
      label: '$label: ${value.isEmpty ? 'Chưa chọn' : value}',
      child: InkWell(
        key: ValueKey('address-field-$fieldKey'),
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            enabled: enabled,
            errorText: state.errorText,
            suffixIcon: Icon(
              Icons.keyboard_arrow_down,
              // Chú thích và địa chỉ mặc định.
              color: AppColors.resolve(context, AddressBookColors.secondary),
            ),
          ),
          child: Text(
            value.isEmpty
                ? (loading ? 'Đang tải…' : 'Chọn ${label.toLowerCase()}')
                : value,
            style: TextStyle(
              color: value.isEmpty
                  // Chú thích và địa chỉ mặc định.
                  ? AppColors.resolve(context, AddressBookColors.secondary)
                  // Địa chỉ chính và nội dung nhập liệu.
                  : AppColors.resolve(context, AddressBookColors.text),
              height: 1.5,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Thành phần _LocationSheet dùng cho danh sách, thêm, sửa, xóa và chọn địa chỉ nhận hàng mặc định.
class _LocationSheet extends StatefulWidget {
  /// Khởi tạo _LocationSheet với các dữ liệu và phụ thuộc được truyền vào.
  const _LocationSheet({
    required this.title,
    required this.items,
    required this.selected,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String title, selected;
  final List<AddressLocation> items;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<_LocationSheet> createState() => _LocationSheetState();
}

/// Trạng thái và vòng đời của widget LocationSheet.
class _LocationSheetState extends State<_LocationSheet> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  String query = '';
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách, thêm, sửa, xóa và chọn địa chỉ nhận hàng mặc định.
  @override
  Widget build(BuildContext context) {
    final items = widget.items
        .where((item) => item.name.toLowerCase().contains(query.toLowerCase()))
        .toList();
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: FractionallySizedBox(
        heightFactor: keyboard > 0 ? 1 : .85,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: TextStyle(
                          // Địa chỉ chính và nội dung nhập liệu.
                          color: AppColors.resolve(
                            context,
                            // Địa chỉ chính và nội dung nhập liệu.
                            AddressBookColors.text,
                          ),
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng',
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.close,
                        // Chú thích và địa chỉ mặc định.
                        color: AppColors.resolve(
                          context,
                          // Chú thích và địa chỉ mặc định.
                          AddressBookColors.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  key: const ValueKey('address-location-search'),
                  decoration: const InputDecoration(
                    hintText: 'Tìm theo tên',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) => setState(() => query = value),
                ),
              ),
            ),
            if (items.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Không tìm thấy địa chỉ phù hợp.',
                    style: TextStyle(
                      // Chú thích và địa chỉ mặc định.
                      color: AppColors.resolve(
                        context,
                        // Chú thích và địa chỉ mặc định.
                        AddressBookColors.secondary,
                      ),
                    ),
                  ),
                ),
              ),
            SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return ListTile(
                  key: ValueKey('address-location-${item.code}'),
                  title: Text(
                    item.name,
                    style: TextStyle(
                      // Địa chỉ chính và nội dung nhập liệu.
                      color: AppColors.resolve(context, AddressBookColors.text),
                    ),
                  ),
                  trailing: Icon(
                    item.name == widget.selected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    // Thao tác sửa, thêm, chọn mặc định.
                    color: AppColors.resolve(
                      context,
                      // Thao tác sửa, thêm, chọn mặc định.
                      AddressBookColors.primary,
                    ),
                  ),
                  onTap: () => Navigator.pop(context, item),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
