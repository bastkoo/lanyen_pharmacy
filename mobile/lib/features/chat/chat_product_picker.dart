// chat_product_picker.dart — Tìm thuốc, chọn đơn vị và số lượng gửi trong hội thoại.
import 'package:flutter/material.dart';

import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../models/catalog.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Tìm thuốc, chọn đơn vị và số lượng gửi trong hội thoại; giữ nguyên các slot và chú thích màu hiện có.
class ChatPickerColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  ChatPickerColors._();
  // Nền bảng chọn sản phẩm.
  static const background = AppColors.surface;
  // Tên sản phẩm và nội dung nhập.
  static const text = AppColors.textPrimary;
  // Nhãn đơn vị, số lượng và mô tả.
  static const secondary = AppColors.textSecondary;
  // Lỗi tìm kiếm hoặc chọn số lượng.
  static const error = AppColors.error;
  // Biểu tượng thuốc và mục đã chọn.
  static const selected = AppColors.primaryDark;
  // Nền ảnh sản phẩm.
  static const imageBackground = AppColors.background;
  // Biểu tượng khi thiếu ảnh sản phẩm.
  static const imagePlaceholder = AppColors.textSecondary;
  // Viền thẻ sản phẩm và khay đã chọn.
  static const border = AppColors.border;
  // Chữ báo sản phẩm hết hàng.
  static const outOfStock = AppColors.error;
  // Nền khay sản phẩm đã chọn.
  static const selectionBackground = AppColors.background;
  // Nền huy hiệu số lượng đã chọn.
  static const selectionBadge = AppColors.primaryLight;
  // Giá tham khảo trong khay đã chọn.
  static const selectionPrice = AppColors.primaryDark;
}

/// Thành phần ChatProductPicker dùng cho tìm thuốc, chọn đơn vị và số lượng gửi trong hội thoại.
class ChatProductPicker extends StatefulWidget {
  /// Khởi tạo ChatProductPicker với các dữ liệu và phụ thuộc được truyền vào.
  const ChatProductPicker({super.key, required this.api, this.initialSearch = ''});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CatalogApi api;
  final String initialSearch;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<ChatProductPicker> createState() => _ChatProductPickerState();
}

/// Trạng thái và vòng đời của widget ChatProductPicker.
class _ChatProductPickerState extends State<ChatProductPicker> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final search = TextEditingController();
  final searchFocus = FocusNode();
  final selected = <int, Map<String, dynamic>>{};
  List<CatalogProduct> items = [];
  int page = 0, pages = 0, version = 0;
  bool loading = false;
  String? error;
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    search.text = widget.initialSearch;
    load();
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    version++;
    search.dispose();
    searchFocus.dispose();
    super.dispose();
  }

  /// load: Tải dữ liệu của chức năng, quản lý trạng thái chờ và bỏ kết quả không còn phù hợp.
  Future<void> load({bool more = false}) async {
    final current = ++version, next = more ? page + 1 : 1;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await widget.api.products(
        search: search.text.trim(),
        page: next,
        includeOffers: true,
      );
      if (!mounted || current != version) return;
      setState(() {
        items = more ? [...items, ...data.items] : data.items;
        page = data.page;
        pages = data.pages;
      });
    } on ApiException catch (failure) {
      if (mounted && current == version) {
        setState(() => error = failure.message);
      }
    } finally {
      if (mounted && current == version) setState(() => loading = false);
    }
  }

  /// select: Cập nhật mục hoặc thuốc được chọn để thao tác.
  Future<void> select(CatalogProduct product) async {
    final units = product.prices.where((u) => u.available).toList();
    if (units.isEmpty || selected.length >= 30) return;
    final value = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _ProductSelectionDialog(product: product, units: units),
    );
    if (mounted && value != null) {
      setState(() => selected[value['MaDonGia'] as int] = value);
    }
  }

  /// _products: Lọc hoặc dựng danh sách thuốc phục vụ bộ chọn tư vấn.
  Widget _products(bool expanded) => ListView(
    shrinkWrap: !expanded,
    physics: expanded ? null : const NeverScrollableScrollPhysics(),
    children: [
      for (final item in items)
        _PickerProductCard(
          product: item,
          onAdd: item.prices.any((u) => u.available) && selected.length < 30
              ? () => select(item)
              : null,
        ),
      if (!loading && items.isEmpty)
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('Chưa tìm thấy sản phẩm phù hợp.'),
        ),
      if (page < pages)
        TextButton(
          onPressed: loading ? null : () => load(more: true),
          child: const Text('Xem thêm'),
        ),
    ],
  );
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tìm thuốc, chọn đơn vị và số lượng gửi trong hội thoại.
  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .88,
    child: Material(
      // Nền bảng chọn sản phẩm.
      color: AppColors.resolve(context, ChatPickerColors.background),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            12,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scrollable =
                  MediaQuery.textScalerOf(context).scale(16) > 24 ||
                  constraints.maxHeight < 520;
              final content = Column(
                mainAxisSize: scrollable ? MainAxisSize.min : MainAxisSize.max,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Sản phẩm tư vấn',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            // Tên sản phẩm và nội dung nhập.
                            color: AppColors.resolve(
                              context,
                              // Tên sản phẩm và nội dung nhập.
                              ChatPickerColors.text,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Đóng',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    key: const ValueKey('chat-product-search'),
                    controller: search,
                    focusNode: searchFocus,
                    maxLength: 100,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) {
                      FocusScope.of(context).unfocus();
                      load();
                    },
                    decoration: InputDecoration(
                      labelText: 'Tìm tên sản phẩm',
                      counterText: '',
                      suffixIcon: IconButton(
                        tooltip: 'Tìm kiếm',
                        onPressed: load,
                        icon: const Icon(Icons.search),
                      ),
                    ),
                  ),
                  if (loading && items.isEmpty)
                    const LinearProgressIndicator(),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(
                        // Lỗi tìm kiếm hoặc chọn số lượng.
                        color: AppColors.resolve(
                          context,
                          // Lỗi tìm kiếm hoặc chọn số lượng.
                          ChatPickerColors.error,
                        ),
                      ),
                    ),
                  if (scrollable)
                    _products(false)
                  else
                    Expanded(child: _products(true)),
                  if (!scrollable ||
                      MediaQuery.viewInsetsOf(context).bottom == 0) ...[
                    const SizedBox(height: 12),
                    _SelectedProducts(
                      selected: selected,
                      onRemove: (id) => setState(() => selected.remove(id)),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Giá và số lượng còn hàng được kiểm tra lại trước khi gửi.',
                      style: TextStyle(
                        fontSize: 12,
                        // Nhãn đơn vị, số lượng và mô tả.
                        color: AppColors.resolve(
                          context,
                          // Nhãn đơn vị, số lượng và mô tả.
                          ChatPickerColors.secondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: selected.isEmpty
                          ? null
                          : () => Navigator.pop(
                              context,
                              selected.values
                                  .map(
                                    (line) => <String, dynamic>{
                                      'MaThuoc': line['MaThuoc'],
                                      'MaDonGia': line['MaDonGia'],
                                      'SoLuong': line['SoLuong'],
                                    },
                                  )
                                  .toList(),
                            ),
                      icon: const Icon(Icons.send_outlined),
                      label: Text('Gửi thẻ sản phẩm (${selected.length})'),
                    ),
                  ],
                ],
              );
              return scrollable
                  ? SingleChildScrollView(child: content)
                  : content;
            },
          ),
        ),
      ),
    ),
  );
}

/// Thành phần _PickerImage dùng cho tìm thuốc, chọn đơn vị và số lượng gửi trong hội thoại.
class _PickerImage extends StatelessWidget {
  /// Khởi tạo _PickerImage với các dữ liệu và phụ thuộc được truyền vào.
  const _PickerImage({required this.url, required this.name, this.size = 72});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String url, name;
  final double size;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tìm thuốc, chọn đơn vị và số lượng gửi trong hội thoại.
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);
    final fallback = Icon(
      Icons.medication_outlined,
      size: 28,
      // Biểu tượng khi thiếu ảnh sản phẩm.
      color: AppColors.resolve(context, ChatPickerColors.imagePlaceholder),
    );
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        // Nền ảnh sản phẩm.
        color: AppColors.resolve(context, ChatPickerColors.imageBackground),
        borderRadius: BorderRadius.circular(12),
      ),
      child: uri?.scheme == 'https' && uri!.host.isNotEmpty
          ? Image.network(
              url,
              fit: BoxFit.contain,
              semanticLabel: 'Ảnh $name',
              errorBuilder: (_, _, _) => fallback,
            )
          : Semantics(label: 'Chưa có ảnh $name', child: fallback),
    );
  }
}

/// Thành phần _PickerProductCard dùng cho tìm thuốc, chọn đơn vị và số lượng gửi trong hội thoại.
class _PickerProductCard extends StatelessWidget {
  /// Khởi tạo _PickerProductCard với các dữ liệu và phụ thuộc được truyền vào.
  const _PickerProductCard({required this.product, required this.onAdd});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CatalogProduct product;
  final VoidCallback? onAdd;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tìm thuốc, chọn đơn vị và số lượng gửi trong hội thoại.
  @override
  Widget build(BuildContext context) {
    final available = product.prices.any((u) => u.available);
    final button = OutlinedButton.icon(
      key: ValueKey('chat-add-product-${product.id}'),
      onPressed: onAdd,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 38),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        visualDensity: VisualDensity.compact,
        textStyle: const TextStyle(fontSize: 13),
      ),
      icon: const Icon(Icons.add_rounded, size: 17),
      label: const Text('Thêm'),
    );
    return Container(
      key: ValueKey('chat-picker-product-${product.id}'),
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          // Viền thẻ sản phẩm và khay đã chọn.
          color: AppColors.resolve(context, ChatPickerColors.border),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              constraints.maxWidth < 380 ||
              MediaQuery.textScalerOf(context).scale(16) > 24;
          final information = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PickerImage(url: product.image, name: product.name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.displayName,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        fontWeight: FontWeight.w600,
                        // Tên sản phẩm và nội dung nhập.
                        color: AppColors.resolve(
                          context,
                          // Tên sản phẩm và nội dung nhập.
                          ChatPickerColors.text,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      available ? 'Chọn đơn vị và số lượng' : 'Hết hàng',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: available
                            ? FontWeight.w400
                            : FontWeight.w600,
                        // Nhãn đơn vị, số lượng và mô tả.
                        color: AppColors.resolve(
                          context,
                          available
                              // Nhãn đơn vị, số lượng và mô tả.
                              ? ChatPickerColors.secondary
                              // Chữ báo sản phẩm hết hàng.
                              : ChatPickerColors.outOfStock,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                information,
                const SizedBox(height: 10),
                Align(alignment: Alignment.centerRight, child: button),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: information),
              const SizedBox(width: 12),
              button,
            ],
          );
        },
      ),
    );
  }
}

/// Thành phần _SelectedProducts dùng cho tìm thuốc, chọn đơn vị và số lượng gửi trong hội thoại.
class _SelectedProducts extends StatelessWidget {
  /// Khởi tạo _SelectedProducts với các dữ liệu và phụ thuộc được truyền vào.
  const _SelectedProducts({required this.selected, required this.onRemove});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final Map<int, Map<String, dynamic>> selected;
  final ValueChanged<int> onRemove;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tìm thuốc, chọn đơn vị và số lượng gửi trong hội thoại.
  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('chat-selected-products'),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      // Nền khay sản phẩm đã chọn.
      color: AppColors.resolve(context, ChatPickerColors.selectionBackground),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        // Viền thẻ sản phẩm và khay đã chọn.
        color: AppColors.resolve(context, ChatPickerColors.border),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Sản phẩm đã chọn',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  // Tên sản phẩm và nội dung nhập.
                  color: AppColors.resolve(context, ChatPickerColors.text),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                // Nền huy hiệu số lượng đã chọn.
                color: AppColors.resolve(
                  context,
                  // Nền huy hiệu số lượng đã chọn.
                  ChatPickerColors.selectionBadge,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${selected.length}/30',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  // Biểu tượng thuốc và mục đã chọn.
                  color: AppColors.resolve(context, ChatPickerColors.selected),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (selected.isEmpty)
          Text(
            'Nhấn Thêm để tạo danh sách sản phẩm tư vấn.',
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              // Nhãn đơn vị, số lượng và mô tả.
              color: AppColors.resolve(context, ChatPickerColors.secondary),
            ),
          )
        else
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .22,
            ),
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                for (final entry in selected.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      key: ValueKey('chat-selected-${entry.key}'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _PickerImage(
                          url: entry.value['image'] as String,
                          name: entry.value['name'] as String,
                          size: 52,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.value['name'] as String,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.5,
                                  fontWeight: FontWeight.w600,
                                  // Tên sản phẩm và nội dung nhập.
                                  color: AppColors.resolve(
                                    context,
                                    // Tên sản phẩm và nội dung nhập.
                                    ChatPickerColors.text,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Số lượng: ${entry.value['SoLuong']} ${entry.value['unit']}',
                                style: TextStyle(
                                  fontSize: 12,
                                  // Nhãn đơn vị, số lượng và mô tả.
                                  color: AppColors.resolve(
                                    context,
                                    // Nhãn đơn vị, số lượng và mô tả.
                                    ChatPickerColors.secondary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${formatVnd(entry.value['price'] as BigInt)} / ${entry.value['unit']}',
                                style: TextStyle(
                                  fontSize: 12,
                                  // Giá tham khảo trong khay đã chọn.
                                  color: AppColors.resolve(
                                    context,
                                    // Giá tham khảo trong khay đã chọn.
                                    ChatPickerColors.selectionPrice,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: ValueKey('chat-remove-selected-${entry.key}'),
                          tooltip: 'Bỏ chọn ${entry.value['name']}',
                          onPressed: () => onRemove(entry.key),
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// Thành phần _ProductSelectionDialog dùng cho tìm thuốc, chọn đơn vị và số lượng gửi trong hội thoại.
class _ProductSelectionDialog extends StatefulWidget {
  /// Khởi tạo _ProductSelectionDialog với các dữ liệu và phụ thuộc được truyền vào.
  const _ProductSelectionDialog({required this.product, required this.units});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CatalogProduct product;
  final List<CatalogPrice> units;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<_ProductSelectionDialog> createState() =>
      _ProductSelectionDialogState();
}

/// Trạng thái và vòng đời của widget ProductSelectionDialog.
class _ProductSelectionDialogState extends State<_ProductSelectionDialog> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late CatalogPrice unit = widget.units.first;
  final quantity = TextEditingController(text: '1');
  final form = GlobalKey<FormState>();
  bool submitted = false;
  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    quantity.dispose();
    super.dispose();
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tìm thuốc, chọn đơn vị và số lượng gửi trong hội thoại.
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.product.displayName),
    content: SingleChildScrollView(
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              initialValue: unit.id,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Đơn vị'),
              items: [
                for (final u in widget.units)
                  DropdownMenuItem(value: u.id, child: Text(u.unit)),
              ],
              onChanged: (id) => setState(
                () => unit = widget.units.firstWhere((u) => u.id == id),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: quantity,
              keyboardType: TextInputType.number,
              maxLength: 10,
              decoration: const InputDecoration(
                labelText: 'Số lượng',
                counterText: '',
              ),
              validator: (text) {
                final count = int.tryParse(text ?? '');
                return count == null || count < 1 || count > 2147483647
                    ? 'Nhập số nguyên từ 1 đến 2147483647.'
                    : null;
              },
            ),
            const SizedBox(height: 12),
            Text(
              'Đơn giá tham khảo: ${formatVnd(unit.original)}',
              style: TextStyle(
                // Nhãn đơn vị, số lượng và mô tả.
                color: AppColors.resolve(context, ChatPickerColors.secondary),
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Quay lại'),
      ),
      FilledButton(
        onPressed: () {
          if (submitted || !form.currentState!.validate()) return;
          submitted = true;
          Navigator.pop(context, <String, dynamic>{
            'MaThuoc': widget.product.id,
            'MaDonGia': unit.id,
            'SoLuong': int.parse(quantity.text),
            'name': widget.product.name,
            'unit': unit.unit,
            'image': widget.product.image,
            'price': unit.original,
          });
        },
        child: const Text('Chọn'),
      ),
    ],
  );
}
