import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/manager_promotion.dart';
import '../../models/manager_dashboard.dart';
import '../auth/auth_controller.dart';
import 'manager_promotions_controller.dart';

class PromotionColors {
  PromotionColors._();
  // Nền các trang chương trình khuyến mãi.
  static const background = AppColors.background;
  // Bề mặt thẻ và bảng cấu hình.
  static const surface = AppColors.surface;
  // Tiêu đề và tên thuốc.
  static const title = AppColors.textPrimary;
  // Chú thích, khoảng ngày và đơn vị tồn.
  static const caption = AppColors.textSecondary;
  // Đường viền các vùng nội dung.
  static const border = AppColors.border;
  // Nhãn chương trình đang diễn ra và thao tác chính.
  static const active = AppColors.primaryDark;
  // Nền nhãn chương trình đang diễn ra.
  static const activeBackground = AppColors.primaryLight;
  // Nhãn chương trình sắp diễn ra hoặc lô cần theo dõi.
  static const upcoming = AppColors.warning;
  // Nền nhãn chương trình sắp diễn ra.
  static const upcomingBackground = AppColors.warningBackground;
  // Nhãn chương trình đã kết thúc.
  static const ended = AppColors.textSecondary;
  // Nền nhãn chương trình đã kết thúc.
  static const endedBackground = AppColors.background;
  // Nền khung ảnh thuốc.
  static const imageBackground = AppColors.background;
  // Biểu tượng ảnh chưa khả dụng.
  static const imagePlaceholder = AppColors.textSecondary;
  // Thông báo lỗi và input không hợp lệ.
  static const error = AppColors.error;
  // Tiến trình đọc và ghi dữ liệu.
  static const progress = AppColors.primary;
  // Nền thanh tiêu đề.
  static const headerBackground = AppColors.appBarBackground;
  // Nội dung thanh tiêu đề.
  static const headerText = AppColors.appBarForeground;
}

Color _c(BuildContext context, Color value) =>
    AppColors.resolve(context, value);
const _round = ButtonStyle(
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
  ),
);
EdgeInsets _padding(BuildContext context) => EdgeInsets.symmetric(
  horizontal: ((MediaQuery.sizeOf(context).width - 760) / 2).clamp(
    20.0,
    double.infinity,
  ),
  vertical: 24,
);

class ManagerPromotionsScreen extends StatefulWidget {
  const ManagerPromotionsScreen({super.key, required this.auth});
  final AuthController auth;
  @override
  State<ManagerPromotionsScreen> createState() =>
      _ManagerPromotionsScreenState();
}

class _ManagerPromotionsScreenState extends State<ManagerPromotionsScreen> {
  late final controller = ManagerPromotionsController(widget.auth);
  @override
  void initState() {
    super.initState();
    controller.list(reset: true);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> open(ManagerPromotion program) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            ManagerPromotionDetailScreen(auth: widget.auth, id: program.id),
      ),
    );
    if (mounted) controller.list(reset: true);
  }

  Future<void> create() async {
    final program = await _programForm(context, controller);
    if (!mounted) return;
    await controller.list(reset: true);
    if (program != null && mounted) await open(program);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (!controller.active) return const SizedBox.shrink();
      return Scaffold(
        backgroundColor: _c(context, PromotionColors.background),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Chương trình khuyến mãi'),
          backgroundColor: AppColors.resolveHeader(
            context,
            PromotionColors.headerBackground,
          ),
          foregroundColor: AppColors.resolveHeader(
            context,
            PromotionColors.headerText,
          ),
          actions: [
            IconButton(
              tooltip: 'Tạo chương trình khuyến mãi',
              onPressed: controller.writing ? null : create,
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () => controller.list(reset: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: _padding(context),
            children: [
              const _Title('Ưu đãi tại nhà thuốc'),
              const SizedBox(height: 8),
              const _Note(
                'Theo dõi thời gian và cấu hình thuốc trong từng chương trình.',
              ),
              const SizedBox(height: 20),
              _RequestState(
                controller: controller,
                name: 'list',
                onRetry: () =>
                    controller.list(reset: controller.programs.isEmpty),
              ),
              if (controller.programs.isEmpty &&
                  !controller.loading.contains('list') &&
                  controller.errors['list'] == null)
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Note('Chưa có chương trình khuyến mãi.'),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        style: _round,
                        onPressed: create,
                        icon: const Icon(Icons.add),
                        label: const Text('Tạo chương trình đầu tiên'),
                      ),
                    ],
                  ),
                ),
              for (final program in controller.programs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _Card(
                    onTap: () => open(program),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Status(program: program),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _Title(program.name, small: true)),
                            const SizedBox(width: 8),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _Dates(program: program),
                      ],
                    ),
                  ),
                ),
              if (controller.programPage < controller.programPages)
                OutlinedButton(
                  style: _round,
                  onPressed: controller.loading.contains('list')
                      ? null
                      : () => controller.list(),
                  child: const Text('Tải thêm chương trình'),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class ManagerPromotionDetailScreen extends StatefulWidget {
  const ManagerPromotionDetailScreen({
    super.key,
    required this.auth,
    required this.id,
  });
  final AuthController auth;
  final int id;
  @override
  State<ManagerPromotionDetailScreen> createState() =>
      _ManagerPromotionDetailScreenState();
}

class _ManagerPromotionDetailScreenState
    extends State<ManagerPromotionDetailScreen> {
  late final controller = ManagerPromotionsController(
    widget.auth,
    id: widget.id,
  );
  final search = TextEditingController();
  bool selected = false;
  @override
  void initState() {
    super.initState();
    controller.load();
  }

  @override
  void dispose() {
    search.dispose();
    controller.dispose();
    super.dispose();
  }

  Future<void> configure(PromotionProduct item) async {
    final target = await controller.configuration(item);
    if (!mounted || target == null) return;
    controller.errors.remove('save');
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => _ProductForm(
        controller: controller,
        product: target.$1,
        updating: target.$2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (!controller.active) return const SizedBox.shrink();
      final program = controller.program;
      final busy =
          controller.writing || controller.loading.contains('configuration');
      return PopScope(
        canPop: !controller.writing,
        child: Scaffold(
          backgroundColor: _c(context, PromotionColors.background),
          appBar: AppBar(
            title: const Text('Cấu hình khuyến mãi'),
            backgroundColor: AppColors.resolveHeader(
              context,
              PromotionColors.headerBackground,
            ),
            foregroundColor: AppColors.resolveHeader(
              context,
              PromotionColors.headerText,
            ),
            actions: [
              IconButton(
                tooltip: 'Tải lại chương trình',
                onPressed: busy ? null : controller.load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: _padding(context),
              children: [
                _RequestState(
                  controller: controller,
                  name: 'detail',
                  onRetry: controller.detail,
                ),
                if (program != null) ...[
                  _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Status(program: program),
                        const SizedBox(height: 12),
                        _Title(program.name, small: true),
                        const SizedBox(height: 16),
                        _Dates(program: program),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          style: _round,
                          onPressed: busy
                              ? null
                              : () => _programForm(
                                  context,
                                  controller,
                                  existing: program,
                                ),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Sửa thông tin chương trình'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: _round,
                          onPressed: busy
                              ? null
                              : () => setState(() => selected = false),
                          child: Text(
                            '${selected ? '' : '✓ '}Chọn thuốc',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          style: _round,
                          onPressed: busy
                              ? null
                              : () => setState(() => selected = true),
                          child: Text(
                            '${selected ? '✓ ' : ''}Đã chọn (${controller.chosenTotal})',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _Title(
                    selected
                        ? 'Thuốc trong chương trình'
                        : 'Chọn thuốc khuyến mãi',
                    small: true,
                  ),
                  const SizedBox(height: 8),
                  _Note(
                    selected
                        ? 'Mức giảm và số lượng còn áp dụng đã lưu trên hệ thống.'
                        : 'Nhấn dấu cộng để cấu hình mức giảm và số lượng cho từng thuốc.',
                  ),
                  const SizedBox(height: 16),
                  if (!selected) ...[
                    TextField(
                      controller: search,
                      maxLength: 255,
                      textInputAction: TextInputAction.search,
                      enabled: !controller.loading.contains('catalog') && !busy,
                      onSubmitted: (value) =>
                          controller.catalog(reset: true, query: value.trim()),
                      decoration: InputDecoration(
                        labelText: 'Tên thuốc / mã thuốc',
                        counterText: '',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: IconButton(
                          tooltip: 'Tìm thuốc',
                          onPressed:
                              busy || controller.loading.contains('catalog')
                              ? null
                              : () => controller.catalog(
                                  reset: true,
                                  query: search.text.trim(),
                                ),
                          icon: const Icon(Icons.arrow_forward),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  _RequestState(
                    controller: controller,
                    name: selected ? 'chosen' : 'catalog',
                    onRetry: () => selected
                        ? controller.selected(reset: true)
                        : controller.catalog(reset: true),
                  ),
                  _RequestState(controller: controller, name: 'configuration'),
                  if ((selected ? controller.chosen : controller.products)
                          .isEmpty &&
                      !controller.loading.contains(
                        selected ? 'chosen' : 'catalog',
                      ))
                    _Card(
                      child: _Note(
                        selected
                            ? 'Chưa có thuốc trong chương trình. Chuyển sang Chọn thuốc để thêm.'
                            : 'Không có thuốc phù hợp. Hãy thử tìm tên hoặc mã khác.',
                      ),
                    ),
                  for (final item
                      in selected ? controller.chosen : controller.products)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _DrugInfo(product: item),
                            const SizedBox(height: 12),
                            if (selected) ...[
                              Text(
                                item.discountLabel,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: _c(context, PromotionColors.active),
                                ),
                              ),
                              const SizedBox(height: 4),
                              _Note('Số lượng khuyến mãi: ${item.quota}'),
                              const SizedBox(height: 12),
                            ],
                            Align(
                              alignment: Alignment.centerRight,
                              child: IconButton.filledTonal(
                                key: ValueKey('promotion-configure-${item.id}'),
                                tooltip: selected
                                    ? 'Sửa cấu hình thuốc'
                                    : 'Thêm thuốc khuyến mãi',
                                onPressed: busy ? null : () => configure(item),
                                icon: Icon(
                                  selected
                                      ? Icons.tune_rounded
                                      : Icons.add_rounded,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (selected
                      ? controller.chosenPage < controller.chosenPages
                      : controller.productPage < controller.productPages)
                    OutlinedButton(
                      style: _round,
                      onPressed:
                          controller.loading.contains(
                            selected ? 'chosen' : 'catalog',
                          )
                          ? null
                          : () => selected
                                ? controller.selected()
                                : controller.catalog(),
                      child: const Text('Tải thêm thuốc'),
                    ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}

Future<ManagerPromotion?> _programForm(
  BuildContext context,
  ManagerPromotionsController controller, {
  ManagerPromotion? existing,
}) {
  controller.errors.remove('save');
  return showModalBottomSheet<ManagerPromotion>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    builder: (_) => _ProgramForm(controller: controller, existing: existing),
  );
}

class _ProgramForm extends StatefulWidget {
  const _ProgramForm({required this.controller, this.existing});
  final ManagerPromotionsController controller;
  final ManagerPromotion? existing;
  @override
  State<_ProgramForm> createState() => _ProgramFormState();
}

class _ProgramFormState extends State<_ProgramForm> {
  late final name = TextEditingController(text: widget.existing?.name ?? '');
  late DateTime start =
      widget.existing?.start ??
      DateTime.now().toUtc().add(const Duration(hours: 7));
  late DateTime end = widget.existing?.end ?? start;
  final form = GlobalKey<FormState>();
  String? error;
  bool uncertain = false;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> pick(bool first) async {
    final value = await showDatePicker(
      context: context,
      initialDate: first ? start : end,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (value != null && mounted) {
      setState(() {
        if (first) {
          start = value;
        } else {
          end = value;
        }
      });
    }
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    if (promotionIso(end).compareTo(promotionIso(start)) < 0) {
      setState(() => error = 'Ngày kết thúc phải từ ngày bắt đầu trở đi.');
      return;
    }
    final result = await widget.controller.saveProgram({
      'TenChuongTrinh': name.text.trim(),
      'NgayBatDau': promotionIso(start),
      'NgayKetThuc': promotionIso(end),
    }, existing: widget.existing);
    if (!mounted) return;
    if (result != null) {
      Navigator.pop(context, result);
    } else {
      setState(() => uncertain = true);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      if (!widget.controller.active) return const SizedBox.shrink();
      final busy = widget.controller.writing;
      return PopScope(
        canPop: !busy,
        child: _Sheet(
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SheetTitle(
                  title: widget.existing == null
                      ? 'Tạo chương trình khuyến mãi'
                      : 'Sửa chương trình khuyến mãi',
                  busy: busy,
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: name,
                  enabled: !busy && !uncertain,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Tên chương trình',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nhập tên chương trình.'
                      : null,
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  style: _round,
                  onPressed: busy || uncertain ? null : () => pick(true),
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text('Bắt đầu: ${managerDateLabel(start)}'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: _round,
                  onPressed: busy || uncertain ? null : () => pick(false),
                  icon: const Icon(Icons.event_available_outlined),
                  label: Text('Kết thúc: ${managerDateLabel(end)}'),
                ),
                const SizedBox(height: 16),
                if (error != null) _Error(error!),
                if (widget.controller.errors['save'] != null)
                  _Error(widget.controller.errors['save']!),
                if (uncertain)
                  const _Note(
                    'Chưa xác nhận được kết quả lưu. Đóng bảng và kiểm tra lại chương trình trước khi gửi tiếp.',
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  style: _round,
                  onPressed: busy || uncertain ? null : save,
                  child: Text(busy ? 'Đang lưu…' : 'Lưu chương trình'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ProductForm extends StatefulWidget {
  const _ProductForm({
    required this.controller,
    required this.product,
    required this.updating,
  });
  final ManagerPromotionsController controller;
  final PromotionProduct product;
  final bool updating;
  @override
  State<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<_ProductForm> {
  late bool percent = widget.product.percent ?? false;
  late final discount = TextEditingController(
    text: widget.product.discount?.replaceFirst(RegExp(r'\.00$'), '') ?? '',
  );
  late final quota = TextEditingController(
    text: '${widget.product.quota ?? 0}',
  );
  final form = GlobalKey<FormState>();
  bool uncertain = false;
  @override
  void dispose() {
    discount.dispose();
    quota.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final ok = await widget.controller.saveItem(widget.product, {
      'LoaiGiamGia': percent,
      'GiaTriGiam': num.parse(discount.text.trim().replaceAll(',', '.')),
      'SoLuong': int.parse(quota.text),
    }, updating: widget.updating);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => uncertain = true);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      if (!widget.controller.active) return const SizedBox.shrink();
      final busy = widget.controller.writing;
      return PopScope(
        canPop: !busy,
        child: _Sheet(
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SheetTitle(
                  title: widget.updating
                      ? 'Chỉnh cấu hình thuốc'
                      : 'Thêm thuốc khuyến mãi',
                  busy: busy,
                ),
                const SizedBox(height: 20),
                _DrugInfo(product: widget.product),
                const SizedBox(height: 24),
                const _Title('Hình thức giảm giá', small: true),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Giảm trực tiếp'),
                      selected: !percent,
                      onSelected: busy || uncertain
                          ? null
                          : (_) => setState(() => percent = false),
                    ),
                    ChoiceChip(
                      label: const Text('Giảm phần trăm'),
                      selected: percent,
                      onSelected: busy || uncertain
                          ? null
                          : (_) => setState(() => percent = true),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: discount,
                  enabled: !busy && !uncertain,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: percent
                        ? 'Phần trăm giảm (%)'
                        : 'Số tiền giảm (VND)',
                    helperText: percent
                        ? 'Số nguyên từ 1 đến 100.'
                        : 'Tối đa 2 chữ số sau dấu thập phân.',
                    helperMaxLines: 3,
                    errorMaxLines: 3,
                  ),
                  validator: (value) {
                    final text = (value ?? '').trim().replaceAll(',', '.');
                    if (percent) {
                      final amount = int.tryParse(text);
                      return amount == null || amount < 1 || amount > 100
                          ? 'Nhập số nguyên từ 1 đến 100.'
                          : null;
                    }
                    return !RegExp(r'^(0|[1-9]\d{0,9})(\.\d{1,2})?$')
                            .hasMatch(text)
                        ? 'Nhập số tiền không âm, tối đa 2 số thập phân.'
                        : null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: quota,
                  enabled: !busy && !uncertain,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số lượng khuyến mãi',
                    helperText:
                        'Số lượng còn áp dụng; nhập 0 khi chưa mở số lượng.',
                    helperMaxLines: 3,
                    errorMaxLines: 3,
                  ),
                  validator: (value) {
                    final quantity = int.tryParse(value ?? '');
                    return quantity == null ||
                            quantity < 0 ||
                            quantity > 2147483647
                        ? 'Nhập số nguyên từ 0 đến 2147483647.'
                        : null;
                  },
                ),
                const SizedBox(height: 16),
                const _Note(
                  'Tồn còn hạn được kiểm tra theo ngày hiện hành của hệ thống. Đây là thông tin kho, không phải số lượng khuyến mãi đã lưu.',
                ),
                if (widget.controller.errors['save'] != null)
                  _Error(widget.controller.errors['save']!),
                if (uncertain)
                  const _Note(
                    'Chưa xác nhận kết quả lưu. Đóng bảng, tải lại danh sách và kiểm tra cấu hình trước khi gửi tiếp.',
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  style: _round,
                  onPressed: busy || uncertain ? null : save,
                  child: Text(busy ? 'Đang lưu…' : 'Lưu cấu hình khuyến mãi'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _DrugInfo extends StatelessWidget {
  const _DrugInfo({required this.product});
  final PromotionProduct product;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            height: 72,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _c(context, PromotionColors.imageBackground),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Uri.tryParse(product.image)?.scheme == 'https'
                ? Image.network(
                    product.image,
                    fit: BoxFit.contain,
                    semanticLabel: 'Ảnh ${product.name}',
                    errorBuilder: (_, _, _) => Icon(
                      Icons.medication_outlined,
                      color: _c(context, PromotionColors.imagePlaceholder),
                    ),
                  )
                : Icon(
                    Icons.medication_outlined,
                    color: _c(context, PromotionColors.imagePlaceholder),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                    color: _c(context, PromotionColors.title),
                  ),
                ),
                const SizedBox(height: 6),
                _Note('Mã thuốc #${product.id}'),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          _Note('Tổng tồn: ${product.total}'),
          Text(
            'Tồn còn hạn: ${product.usable}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _c(
                context,
                product.usable > 0
                    ? PromotionColors.active
                    : PromotionColors.upcoming,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      _Note(
        product.expiry == null
            ? 'Không có lô còn hạn và còn tồn.'
            : 'HSD gần nhất còn tồn: ${managerDateLabel(product.expiry!)}',
      ),
    ],
  );
}

class _Status extends StatelessWidget {
  const _Status({required this.program});
  final ManagerPromotion program;
  @override
  Widget build(BuildContext context) {
    final foreground = switch (program.status) {
      'active' => PromotionColors.active,
      'upcoming' => PromotionColors.upcoming,
      _ => PromotionColors.ended,
    };
    final background = switch (program.status) {
      'active' => PromotionColors.activeBackground,
      'upcoming' => PromotionColors.upcomingBackground,
      _ => PromotionColors.endedBackground,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _c(context, background),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            switch (program.status) {
              'active' => Icons.play_circle_outline,
              'upcoming' => Icons.schedule,
              _ => Icons.event_busy_outlined,
            },
            size: 18,
            color: _c(context, foreground),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              program.statusLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _c(context, foreground),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dates extends StatelessWidget {
  const _Dates({required this.program});
  final ManagerPromotion program;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Note('Bắt đầu  ${managerDateLabel(program.start)}'),
      const SizedBox(height: 4),
      _Note('Kết thúc  ${managerDateLabel(program.end)}'),
    ],
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: _c(context, PromotionColors.surface),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: _c(context, PromotionColors.border)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );
}

class _Title extends StatelessWidget {
  const _Title(this.text, {this.small = false});
  final String text;
  final bool small;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: TextStyle(
        fontSize: small ? 20 : 24,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: _c(context, PromotionColors.title),
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 14,
      height: 1.5,
      color: _c(context, PromotionColors.caption),
    ),
  );
}

class _Error extends StatelessWidget {
  const _Error(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        text,
        style: TextStyle(color: _c(context, PromotionColors.error)),
      ),
    ),
  );
}

class _RequestState extends StatelessWidget {
  const _RequestState({
    required this.controller,
    required this.name,
    this.onRetry,
  });
  final ManagerPromotionsController controller;
  final String name;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (controller.loading.contains(name)) ...[
        LinearProgressIndicator(color: _c(context, PromotionColors.progress)),
        const SizedBox(height: 12),
      ],
      if (controller.errors[name] != null) ...[
        _Error(controller.errors[name]!),
        if (onRetry != null)
          TextButton(onPressed: () => onRetry!(), child: const Text('Tải lại')),
      ],
    ],
  );
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .9,
    ),
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: child,
    ),
  );
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle({required this.title, required this.busy});
  final String title;
  final bool busy;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: _Title(title, small: true)),
      IconButton(
        tooltip: 'Đóng cấu hình',
        onPressed: busy ? null : () => Navigator.pop(context),
        icon: const Icon(Icons.close),
      ),
    ],
  );
}
