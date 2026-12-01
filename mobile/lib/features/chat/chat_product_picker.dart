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
          child: Column(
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
                    onPressed: load,
                    icon: const Icon(Icons.search),
                  ),
                ),
              ),
              if (loading) const LinearProgressIndicator(),
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(
                    color: AppColors.resolve(context, ChatPickerColors.error),
                  ),
                ),
              Expanded(
                child: ListView(
                  children: [
                    for (final item in items)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 6),
                        leading: Icon(
                          Icons.medication_outlined,
                          color: AppColors.resolve(
                            context,
                            ChatPickerColors.selected,
                          ),
                        ),
                        title: Text(item.displayName),
                        subtitle: Text(
                          item.prices.any((u) => u.available)
                              ? 'Chọn đơn vị và số lượng'
                              : 'Hiện không đủ hàng',
                        ),
                        trailing: const Icon(Icons.add_circle_outline),
                        onTap:
                            item.prices.any((u) => u.available) &&
                                selected.length < 30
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
                ),
              ),
              if (selected.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 140),
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 6,
                      children: [
                        for (final entry in selected.entries)
                          InputChip(
                            label: Text(
                              '${entry.value['name']} · ${entry.value['SoLuong']} ${entry.value['unit']}',
                            ),
                            onDeleted: () =>
                                setState(() => selected.remove(entry.key)),
                          ),
                      ],
                    ),
                  ),
                ),
              Text(
                'Backend sẽ kiểm tra lại giá và tồn kho trước khi gửi.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.resolve(context, ChatPickerColors.secondary),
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
          ),
        ),
      ),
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
          });
        },
        child: const Text('Chọn'),
      ),
    ],
  );
}
