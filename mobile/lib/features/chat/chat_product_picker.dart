import 'package:flutter/material.dart';

import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../models/catalog.dart';

class ChatPickerColors {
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

class ChatProductPicker extends StatefulWidget {
  const ChatProductPicker({super.key, required this.api});
  final CatalogApi api;
  @override
  State<ChatProductPicker> createState() => _ChatProductPickerState();
}

class _ChatProductPickerState extends State<ChatProductPicker> {
  final search = TextEditingController();
  final selected = <int, Map<String, dynamic>>{};
  List<CatalogProduct> items = [];
  int page = 0, pages = 0, version = 0;
  bool loading = false;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    version++;
    search.dispose();
    super.dispose();
  }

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
  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .88,
    child: Material(
      color: AppColors.resolve(context, ChatPickerColors.background),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 12,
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
                            color: AppColors.resolve(
                              context,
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
                    controller: search,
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
                        onPressed: () {
                          FocusScope.of(context).unfocus();
                          load();
                        },
                        icon: const Icon(Icons.search),
                      ),
                    ),
                  ),
                  if (loading) const LinearProgressIndicator(),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(
                        color: AppColors.resolve(
                          context,
                          ChatPickerColors.error,
                        ),
                      ),
                    ),
                  if (scrollable)
                    _products(false)
                  else
                    Expanded(child: _products(true)),
                  if (MediaQuery.viewInsetsOf(context).bottom == 0) ...[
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
                        color: AppColors.resolve(
                          context,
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

class _PickerImage extends StatelessWidget {
  const _PickerImage({required this.url, required this.name, this.size = 72});
  final String url, name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);
    final fallback = Icon(
      Icons.medication_outlined,
      size: 28,
      color: AppColors.resolve(context, ChatPickerColors.imagePlaceholder),
    );
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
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

class _PickerProductCard extends StatelessWidget {
  const _PickerProductCard({required this.product, required this.onAdd});
  final CatalogProduct product;
  final VoidCallback? onAdd;
  @override
  Widget build(BuildContext context) {
    final available = product.prices.any((u) => u.available);
    final button = OutlinedButton.icon(
      key: ValueKey('chat-add-product-${product.id}'),
      onPressed: onAdd,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text('Thêm'),
    );
    return Container(
      key: ValueKey('chat-picker-product-${product.id}'),
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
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
                        color: AppColors.resolve(
                          context,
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
                        color: AppColors.resolve(
                          context,
                          available
                              ? ChatPickerColors.secondary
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

class _SelectedProducts extends StatelessWidget {
  const _SelectedProducts({required this.selected, required this.onRemove});
  final Map<int, Map<String, dynamic>> selected;
  final ValueChanged<int> onRemove;
  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('chat-selected-products'),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.resolve(context, ChatPickerColors.selectionBackground),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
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
                  color: AppColors.resolve(context, ChatPickerColors.text),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.resolve(
                  context,
                  ChatPickerColors.selectionBadge,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${selected.length}/30',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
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
                                  color: AppColors.resolve(
                                    context,
                                    ChatPickerColors.text,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Số lượng: ${entry.value['SoLuong']} ${entry.value['unit']}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.resolve(
                                    context,
                                    ChatPickerColors.secondary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${formatVnd(entry.value['price'] as BigInt)} / ${entry.value['unit']}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.resolve(
                                    context,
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

class _ProductSelectionDialog extends StatefulWidget {
  const _ProductSelectionDialog({required this.product, required this.units});
  final CatalogProduct product;
  final List<CatalogPrice> units;
  @override
  State<_ProductSelectionDialog> createState() =>
      _ProductSelectionDialogState();
}

class _ProductSelectionDialogState extends State<_ProductSelectionDialog> {
  late CatalogPrice unit = widget.units.first;
  final quantity = TextEditingController(text: '1');
  final form = GlobalKey<FormState>();
  bool submitted = false;
  @override
  void dispose() {
    quantity.dispose();
    super.dispose();
  }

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
