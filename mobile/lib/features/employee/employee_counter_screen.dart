// employee_counter_screen.dart — Giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
import 'package:flutter/material.dart';

import 'dart:async';

import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../models/catalog.dart';
import '../../models/counter_sale.dart';
import '../../shared/payment_qr_card.dart';
import '../auth/auth_controller.dart';
import '../account/account_widgets.dart';
import 'employee_counter_controller.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán; giữ nguyên các slot và chú thích màu hiện có.
class CounterColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  CounterColors._();
  // Nền không gian bán hàng tại quầy.
  static const background = AppColors.background;
  // Bề mặt các vùng thông tin và sản phẩm.
  static const panel = AppColors.surface;
  // Tiêu đề và thông tin chính.
  static const title = AppColors.textPrimary;
  // Chú thích, đơn vị và thông tin phụ.
  static const caption = AppColors.textSecondary;
  // Viền phân chia nội dung.
  static const border = AppColors.border;
  // Nền bước đang chọn và thông báo nhận trực tiếp.
  static const stepBackground = AppColors.primaryLight;
  // Nhãn bước đang chọn.
  static const stepText = AppColors.primaryDark;
  // Giá và tổng tiền cần thu.
  static const amount = AppColors.primaryDark;
  // Thông báo lỗi thao tác.
  static const error = AppColors.error;
  // Thanh tiến trình tải dữ liệu.
  static const progress = AppColors.primary;
  // Nền thanh tiêu đề.
  static const header = AppColors.appBarBackground;
  // Chữ và biểu tượng thanh tiêu đề.
  static const headerText = AppColors.appBarForeground;
  // Biểu tượng khi ảnh thuốc thiếu hoặc tải lỗi.
  static const imagePlaceholder = AppColors.textSecondary;
  // Nền nhạt của khối xu tích lũy.
  static const coinBackground = AppColors.warningBackground;
  // Biểu tượng và con số xu có độ tương phản rõ trên nền nhạt.
  static const coinForeground = AppColors.warning;
  // Nền khung ảnh và thông tin quy cách.
  static const productBackground = AppColors.background;
  // Nền tổng tiền cần thu sau khi áp dụng ưu đãi và xu.
  static const paymentTotalBackground = AppColors.primaryLight;
  // Nhãn tổng tiền cần thanh toán.
  static const paymentTotalLabel = AppColors.primaryDark;
  // Số tiền cuối cùng cần thu.
  static const paymentTotalValue = AppColors.primaryDark;
}

/// _c: Ánh xạ slot màu màn hình theo Theme hiện tại.
Color _c(BuildContext context, Color color) =>
    // Màu này thể hiện thành phần giao diện này.
    AppColors.resolve(context, color);

/// Thành phần EmployeeCounterScreen dùng cho giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
class EmployeeCounterScreen extends StatefulWidget {
  /// Khởi tạo EmployeeCounterScreen với các dữ liệu và phụ thuộc được truyền vào.
  const EmployeeCounterScreen({
    super.key,
    required this.auth,
    this.controller,
    this.onExit,
    this.openPayment,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final VoidCallback? onExit;
  final Future<bool> Function(Uri)? openPayment;
  final AuthController auth;
  final EmployeeCounterController? controller;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<EmployeeCounterScreen> createState() => _EmployeeCounterScreenState();
}

/// Trạng thái và vòng đời của widget EmployeeCounterScreen.
class _EmployeeCounterScreenState extends State<EmployeeCounterScreen>
    with WidgetsBindingObserver {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final EmployeeCounterController controller;
  final phone = TextEditingController();
  final search = TextEditingController();
  String? inputError;
  Timer? paymentWatch;

  /// editPhone: Quay về bước khách hàng để kiểm tra và sửa số điện thoại.
  void editPhone() {
    final value = controller.customer?.phone ?? phone.text;
    phone.text = value.startsWith('+84') ? '0${value.substring(3)}' : value;
    setState(() => inputError = null);
    controller.changeCustomer();
  }

  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    controller = widget.controller ?? EmployeeCounterController(widget.auth);
    WidgetsBinding.instance.addObserver(this);
    paymentWatch = Timer.periodic(
      const Duration(seconds: 5),
      (_) => syncPayment(),
    );
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    paymentWatch?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    if (widget.controller == null) controller.dispose();
    phone.dispose();
    search.dispose();
    super.dispose();
  }

  /// syncPayment: Đọc lại trạng thái đơn khi quay về từ cổng thanh toán.
  void syncPayment() {
    if (controller.active &&
        !controller.busy &&
        controller.order?.paymentMethod == 1 &&
        controller.order?.paymentStatus == 0 &&
        [0, 1].contains(controller.order?.status)) {
      controller.syncOrderSilently();
    }
  }

  /// didChangeAppLifecycleState: Xử lý đổi vòng đời ứng dụng để dừng hoặc làm mới dữ liệu phù hợp.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) syncPayment();
  }

  /// launchPaymentUri: Mở liên kết thanh toán dự phòng khi máy chủ chưa trả ảnh QR trực tiếp.
  Future<void> launchPaymentUri(Uri uri) async {
    try {
      final opened =
          await (widget.openPayment?.call(uri) ??
              launchUrl(
                uri,
                mode: LaunchMode.externalApplication,
                webOnlyWindowName: '_blank',
              ));
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa mở được liên kết. Vui lòng thử lại.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa mở được liên kết. Vui lòng thử lại.'),
          ),
        );
      }
    }
  }

  /// openQr: Chuẩn bị QR thanh toán trong ứng dụng hoặc mở liên kết dự phòng nếu chưa có QR.
  Future<void> openQr() async {
    await controller.preparePayment();
    final uri = controller.payment;
    if (!mounted || uri == null || controller.paymentInfo?.qr != null) return;
    await launchPaymentUri(uri);
  }

  /// confirmCounterTransfer: Kiểm tra lại trạng thái thanh toán thật từ Backend cho đơn tại quầy.
  Future<void> confirmCounterTransfer() async {
    await controller.readOrder();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (controller.order?.paymentStatus == 1) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Đã xác nhận thanh toán thành công!')),
      );
    } else if (controller.error == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Chưa ghi nhận tiền về từ ngân hàng/SePay. Vui lòng kiểm tra lại sau.',
          ),
        ),
      );
    }
  }

  /// newOrder: Đặt lại bản nháp để bắt đầu đơn tại quầy mới.
  Future<void> newOrder() async {
    if (controller.busy ||
        controller.submitted != null && controller.order == null) {
      return;
    }
    if (controller.cart.isNotEmpty && controller.order == null) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Tạo đơn mới từ đầu?'),
          content: const Text(
            'Thông tin và thuốc đang chọn sẽ được xóa khỏi bản nháp.',
          ),
          actions: [
            TextButton(
              style: const ButtonStyle(
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(24)),
                  ),
                ),
              ),
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Giữ bản nháp'),
            ),
            FilledButton(
              style: const ButtonStyle(
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(24)),
                  ),
                ),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Tạo đơn mới'),
            ),
          ],
        ),
      );
      if (yes != true || !mounted) return;
    }
    controller.reset();
    phone.clear();
    search.clear();
    setState(() => inputError = null);
  }

  /// create: Tạo đơn hoặc chương trình theo dữ liệu đã được xác nhận.
  Future<void> create() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Text(
          controller.method == 0
              ? 'Xác nhận đã thu tiền mặt?'
              : 'Tạo đơn chuyển khoản?',
        ),
        content: Text(
          controller.method == 0
              ? 'Chỉ xác nhận khi đã nhận đủ ${formatVnd(controller.quote!.total)}. Đơn được hoàn thành và giao trực tiếp tại nhà thuốc.'
              : 'Đơn được lưu ở trạng thái chờ thanh toán. Chỉ giao thuốc sau khi máy chủ xác nhận thanh toán và hoàn thành đơn.',
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  style: const ButtonStyle(
                    padding: WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    ),
                    textStyle: WidgetStatePropertyAll(
                      TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    shape: WidgetStatePropertyAll(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(24)),
                      ),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Quay lại', textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  style: const ButtonStyle(
                    minimumSize: WidgetStatePropertyAll(Size(0, 48)),
                    padding: WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    ),
                    textStyle: WidgetStatePropertyAll(
                      TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    shape: WidgetStatePropertyAll(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(24)),
                      ),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Xác nhận', textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      await controller.create();
      if (mounted &&
          controller.order?.status == 0 &&
          controller.order?.paymentMethod == 1) {
        await openQr();
      }
    }
  }

  /// checkout: Chuyển tới thanh toán theo lựa chọn thuốc hiện tại.
  void checkout() {
    controller.go(2);
    controller.pricing();
  }

  /// openCart: Mở sheet danh sách thuốc đã chọn.
  void openCart() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: .7,
          minChildSize: .35,
          maxChildSize: .95,
          builder: (context, scroll) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Expanded(child: Icon(Icons.drag_handle)),
                    IconButton(
                      tooltip: 'Đóng giỏ thuốc',
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scroll,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    const _Title('Thuốc đã chọn'),
                    if (controller.cart.isEmpty)
                      const _Note('Chưa có thuốc trong đơn.'),
                    ...cart(context),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: const ButtonStyle(
                        shape: WidgetStatePropertyAll(
                          RoundedRectangleBorder(
                            borderRadius: BorderRadius.all(Radius.circular(24)),
                          ),
                        ),
                      ),
                      onPressed:
                          controller.editable && controller.cart.isNotEmpty
                          ? () {
                              Navigator.pop(sheetContext);
                              checkout();
                            }
                          : null,
                      child: const Text('Tiếp tục thanh toán'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final state = controller;
      if (!state.active) return const SizedBox.shrink();
      final width = MediaQuery.sizeOf(context).width;
      return PopScope(
        canPop: !state.busy,
        child: Scaffold(
          bottomNavigationBar: state.order == null && state.step == 1
              ? SafeArea(
                  top: false,
                  child: Material(
                    // Bề mặt các vùng thông tin và sản phẩm.
                    color: _c(context, CounterColors.panel),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          GestureDetector(
                            onVerticalDragEnd: (details) {
                              if ((details.primaryVelocity ?? 0) < 0) {
                                openCart();
                              }
                            },
                            child: TextButton.icon(
                              style: const ButtonStyle(
                                shape: WidgetStatePropertyAll(
                                  RoundedRectangleBorder(
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(24),
                                    ),
                                  ),
                                ),
                              ),
                              onPressed: openCart,
                              icon: const Icon(Icons.keyboard_arrow_up),
                              label: Text(
                                'Thuốc đã chọn · ${state.cart.length} món',
                              ),
                            ),
                          ),
                          FilledButton(
                            style: const ButtonStyle(
                              shape: WidgetStatePropertyAll(
                                RoundedRectangleBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(24),
                                  ),
                                ),
                              ),
                            ),
                            onPressed: state.editable && state.cart.isNotEmpty
                                ? checkout
                                : null,
                            child: const Text('Tiếp tục thanh toán'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : null,
          // Nền không gian bán hàng tại quầy.
          backgroundColor: _c(context, CounterColors.background),
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: state.order == null
                ? IconButton(
                    tooltip: 'Quay lại bước trước',
                    onPressed: state.editable
                        ? () {
                            if (state.stepHistory.isNotEmpty) {
                              state.back();
                            } else {
                              widget.onExit?.call();
                            }
                          }
                        : null,
                    icon: const Icon(Icons.arrow_back),
                  )
                : IconButton(
                    tooltip: 'Quay lại',
                    onPressed: state.busy
                        ? null
                        : () {
                            if (widget.onExit != null) {
                              widget.onExit!();
                            } else {
                              Navigator.maybePop(context);
                            }
                          },
                    icon: const Icon(Icons.arrow_back),
                  ),
            title: const Text('Bán hàng tại quầy'),
            // Nền thanh tiêu đề.
            backgroundColor: AppColors.resolveHeader(
              context,
              // Nền thanh tiêu đề.
              CounterColors.header,
            ),
            // Chữ và biểu tượng thanh tiêu đề.
            foregroundColor: AppColors.resolveHeader(
              context,
              // Chữ và biểu tượng thanh tiêu đề.
              CounterColors.headerText,
            ),
            actions: [
              IconButton(
                tooltip: 'Tạo đơn mới',
                onPressed:
                    state.busy || state.submitted != null && state.order == null
                    ? null
                    : newOrder,
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              key: ValueKey('counter-step-${state.order?.id ?? state.step}'),
              padding: EdgeInsets.symmetric(
                horizontal: ((width - 760) / 2).clamp(24.0, double.infinity),
                vertical: 24,
              ),
              children: [
                if (state.busy) ...[
                  LinearProgressIndicator(
                    // Thanh tiến trình tải dữ liệu.
                    color: _c(context, CounterColors.progress),
                  ),
                  const SizedBox(height: 8),
                  const _Note('Đang xử lý…'),
                  const SizedBox(height: 16),
                ],
                if (state.error != null)
                  Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        state.error!,
                        style: TextStyle(
                          // Thông báo lỗi thao tác.
                          color: _c(context, CounterColors.error),
                        ),
                      ),
                    ),
                  ),
                if (state.order != null)
                  ...result(context)
                else ...[
                  Row(
                    children: [
                      for (final entry in const {
                        0: 'Khách hàng',
                        1: 'Chọn thuốc',
                        2: 'Thanh toán',
                      }.entries)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: InkWell(
                              onTap: state.editable && entry.key < state.step
                                  ? () => state.go(entry.key)
                                  : null,
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: _c(
                                    context,
                                    state.step == entry.key
                                        // Nền bước đang chọn và thông báo nhận trực tiếp.
                                        ? CounterColors.stepBackground
                                        // Bề mặt các vùng thông tin và sản phẩm.
                                        : CounterColors.panel,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${entry.key + 1}. ${entry.value}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _c(
                                      context,
                                      state.step == entry.key
                                          // Nhãn bước đang chọn.
                                          ? CounterColors.stepText
                                          // Chú thích, đơn vị và thông tin phụ.
                                          : CounterColors.caption,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (state.step == 0) ...customer(context),
                  if (state.step == 1) ...products(context),
                  if (state.step == 2) ...payment(context),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );

  /// customer: Dựng bước xác định khách hàng và thông tin xu.
  List<Widget> customer(BuildContext context) {
    final state = controller;
    final customer = state.customer;
    return [
      const _Title('Khách mua hàng'),
      const SizedBox(height: 8),
      const _Note(
        'Tra cứu bằng số điện thoại để ghi nhận đơn và xu đúng người mua.',
      ),
      const SizedBox(height: 24),
      if (customer == null)
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: phone,
                enabled: state.editable,
                keyboardType: TextInputType.phone,
                maxLength: 24,
                onSubmitted: (_) => state.lookup(phone.text),
                decoration: const InputDecoration(
                  labelText: 'Số điện thoại khách hàng',
                  counterText: '',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: const ButtonStyle(
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(24)),
                    ),
                  ),
                ),
                onPressed: state.editable
                    ? () => state.lookup(phone.text)
                    : null,
                child: const Text('Kiểm tra khách hàng'),
              ),
            ],
          ),
        )
      else
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AccountAvatar(url: customer.avatar, size: 72),
                  IconButton(
                    tooltip: 'Kiểm tra / sửa số điện thoại',
                    onPressed: state.editable ? editPhone : null,
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _CustomerIdentity(
                name: customer.exists ? customer.name : 'Khách hàng mới',
                phone: customer.phone,
              ),
              const SizedBox(height: 16),
              if (customer.exists)
                _CoinBalance(points: customer.points)
              else
                TextFormField(
                  initialValue: state.name,
                  enabled: state.editable,
                  onChanged: (value) => state.name = value,
                  decoration: InputDecoration(
                    labelText: 'Họ tên khách hàng',
                    helperText: 'Tạo tài khoản cùng lúc khi lưu đơn.',
                    errorText: inputError,
                  ),
                ),
              const SizedBox(height: 16),
              const SizedBox(height: 12),
              FilledButton(
                style: const ButtonStyle(
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(24)),
                    ),
                  ),
                ),
                onPressed: state.editable
                    ? () {
                        if (!customer.exists && state.name.trim().isEmpty) {
                          setState(() => inputError = 'Vui lòng nhập họ tên.');
                          return;
                        }
                        setState(() => inputError = null);
                        state.go(1);
                        state.catalog();
                      }
                    : null,
                child: const Text('Tiếp tục chọn thuốc'),
              ),
            ],
          ),
        ),
    ];
  }

  /// products: Mở danh sách thuốc hoặc dựng vùng chọn thuốc của chức năng.
  List<Widget> products(BuildContext context) {
    final state = controller;
    return [
      const _Title('Chọn thuốc & quy cách'),
      const SizedBox(height: 16),
      TextField(
        controller: search,
        enabled: state.editable,
        textInputAction: TextInputAction.search,
        onSubmitted: (value) => state.catalog(query: value.trim()),
        decoration: InputDecoration(
          labelText: 'Tìm thuốc',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            tooltip: 'Tìm thuốc',
            onPressed: state.editable
                ? () => state.catalog(query: search.text.trim())
                : null,
            icon: const Icon(Icons.arrow_forward),
          ),
        ),
      ),
      const SizedBox(height: 16),
      if (state.products.isEmpty && !state.busy)
        const _Note('Chưa có thuốc phù hợp. Thử tìm kiếm tên khác.'),
      for (final product in state.products)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _DrugCard(
            key: ValueKey(product.id),
            product: product,
            enabled: state.editable,
            onAdd: (unit) => state.add(product, unit),
          ),
        ),
      if (state.products.length < state.total)
        OutlinedButton(
          style: const ButtonStyle(
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(24)),
              ),
            ),
          ),
          onPressed: state.editable ? () => state.catalog(more: true) : null,
          child: const Text('Tải thêm thuốc'),
        ),
      const SizedBox(height: 24),
    ];
  }

  /// cart: Mở giỏ thuốc hoặc dựng danh sách thuốc đã chọn theo chức năng.
  List<Widget> cart(BuildContext context) => [
    for (final line in controller.cart)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: _SelectedLine(
          line: line,
          enabled: controller.editable,
          onQuantity: (value) => controller.quantity(line, value),
        ),
      ),
  ];

  /// payment: Dựng bước thanh toán hoặc chuẩn bị liên kết thanh toán của đơn.
  List<Widget> payment(BuildContext context) {
    final state = controller;
    final quote = state.quote;
    return [
      const _Title('Kiểm tra & thanh toán'),
      const SizedBox(height: 8),
      _Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CustomerIdentity(
              avatar: state.customer!.avatar,
              compact: true,
              name: state.customer!.name.isEmpty
                  ? state.name
                  : state.customer!.name,
              phone: state.customer!.phone,
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              style: const ButtonStyle(
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(24)),
                  ),
                ),
              ),
              onPressed: state.editable ? () => state.go(0) : null,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Kiểm tra lại khách hàng'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      const _Title('Chi tiết thuốc đã chọn'),
      ...cart(context),
      const SizedBox(height: 16),
      if (state.customer!.exists)
        _Panel(
          child: Column(
            children: [
              _CoinBalance(points: state.customer!.points),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Dùng xu tích lũy'),
                subtitle: const Text('Áp dụng xu vào đơn hàng này'),
                value: state.redeem,
                onChanged: state.editable
                    ? (value) {
                        state.usePoints(value);
                        state.pricing();
                      }
                    : null,
              ),
            ],
          ),
        ),
      const SizedBox(height: 16),
      const _Title('Phương thức thanh toán'),
      const SizedBox(height: 12),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _PaymentChoice(
                selected: state.method == 0,
                method: 0,
                onTap: state.editable ? () => state.paymentMethod(0) : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _PaymentChoice(
                selected: state.method == 1,
                method: 1,
                onTap: state.editable ? () => state.paymentMethod(1) : null,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      if (quote != null) _PaymentSummary(quote: quote),
      if (quote == null && state.submitted == null)
        OutlinedButton(
          style: const ButtonStyle(
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(24)),
              ),
            ),
          ),
          onPressed: state.editable && state.cart.isNotEmpty
              ? state.pricing
              : null,
          child: const Text('Lấy báo giá mới nhất'),
        ),
      const SizedBox(height: 24),
      if (state.submitted != null) ...[
        const _Info(
          'Chưa xác nhận được kết quả tạo đơn',
          'Giữ nguyên yêu cầu để kiểm tra lại an toàn, không tạo một đơn mới.',
        ),
        const SizedBox(height: 16),
        FilledButton(
          style: const ButtonStyle(
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(24)),
              ),
            ),
          ),
          onPressed: state.busy ? null : state.create,
          child: const Text('Kiểm tra lại yêu cầu tạo đơn'),
        ),
      ] else
        FilledButton(
          style: const ButtonStyle(
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(24)),
              ),
            ),
          ),
          onPressed: quote != null && state.editable ? create : null,
          child: Text(
            state.method == 0
                ? 'Đã thu tiền · Hoàn thành đơn'
                : 'Tạo đơn chờ chuyển khoản',
          ),
        ),
      TextButton(
        style: const ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(24)),
            ),
          ),
        ),
        onPressed: state.editable ? () => state.go(1) : null,
        child: const Text('Quay lại chọn thuốc'),
      ),
    ];
  }

  /// cancelOrder: Yêu cầu hủy đơn và cập nhật lại trạng thái liên quan.
  Future<void> cancelOrder() async {
    final order = controller.order;
    if (order == null ||
        !order.canCancel ||
        controller.busy ||
        controller.verifyRequired) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hủy đơn ${order.reference}?'),
        content: Text(
          'Bạn muốn hủy đơn có tổng thanh toán ${formatVnd(order.total!)}? Hệ thống sẽ kiểm tra trạng thái mới nhất trước khi xử lý.',
        ),
        actions: [
          TextButton(
            style: const ButtonStyle(
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(24)),
                ),
              ),
            ),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Giữ đơn'),
          ),
          FilledButton(
            style: const ButtonStyle(
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(24)),
                ),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xác nhận hủy đơn'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await controller.cancel();
  }

  /// result: Dựng kết quả đơn tại quầy sau khi tạo hoặc thanh toán.
  List<Widget> result(BuildContext context) {
    final state = controller;
    final order = state.order!;
    final blocked = state.busy || state.verifyRequired;
    return [
      _Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  order.status == 3
                      ? Icons.check_circle_outline
                      : order.status == 4
                      ? Icons.cancel_outlined
                      : Icons.schedule,
                  size: 32,
                  color: _c(
                    context,
                    order.status == 4
                        // Thông báo lỗi thao tác.
                        ? CounterColors.error
                        // Giá và tổng tiền cần thu.
                        : CounterColors.amount,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Note(
                        order.status == 3
                            ? 'Đã hoàn thành'
                            : order.status == 4
                            ? 'Đã hủy đơn'
                            : 'Đơn tại quầy đã lưu',
                      ),
                      Text(
                        'Đơn ${order.reference}',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          // Tiêu đề và thông tin chính.
                          color: _c(context, CounterColors.title),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _CustomerIdentity(
              name: order.customerName,
              phone: order.customerPhone ?? '',
              compact: true,
              avatar: state.customer?.avatar,
            ),
            const SizedBox(height: 20),
            // Viền phân chia nội dung.
            Divider(height: 1, color: _c(context, CounterColors.border)),
            const SizedBox(height: 16),
            const _Note('Tổng thanh toán'),
            const SizedBox(height: 4),
            Text(
              formatVnd(order.total!),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w600,
                // Giá và tổng tiền cần thu.
                color: _c(context, CounterColors.amount),
              ),
            ),
            const SizedBox(height: 12),
            _Note('${order.paymentLabel} · ${order.paymentStatusLabel}'),
            const SizedBox(height: 8),
            const _Note('Nhận trực tiếp tại nhà thuốc'),
          ],
        ),
      ),
      const SizedBox(height: 24),
      const _Title('Thuốc trong đơn'),
      for (final item in order.items ?? [])
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: _CompactPanel(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 56,
                  height: 64,
                  child: Uri.tryParse(item.image)?.scheme == 'https'
                      ? Image.network(
                          item.image,
                          fit: BoxFit.contain,
                          semanticLabel: 'Ảnh ${item.name}',
                          errorBuilder: (_, _, _) => Icon(
                            Icons.medication_outlined,
                            // Biểu tượng khi ảnh thuốc thiếu hoặc tải lỗi.
                            color: _c(context, CounterColors.imagePlaceholder),
                          ),
                        )
                      : Icon(
                          Icons.medication_outlined,
                          // Biểu tượng khi ảnh thuốc thiếu hoặc tải lỗi.
                          color: _c(context, CounterColors.imagePlaceholder),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      _Note('${item.quantity} ${item.unit}'),
                      if (item.recordedPrice != null)
                        _Note('Đơn giá: ${formatVnd(item.recordedPrice!)}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 24),
      if (state.verifyRequired) ...[
        const _Info(
          'Cần kiểm tra kết quả hủy',
          'Chưa xác nhận được trạng thái mới nhất. Hãy kiểm tra trạng thái đơn trước khi thao tác tiếp.',
        ),
        const SizedBox(height: 16),
      ],
      if (order.status == 0 &&
          order.paymentStatus == 0 &&
          order.paymentMethod == 1) ...[
        PaymentQrCard(
          orderId: order.id ?? '',
          payment: state.paymentInfo,
          preparing: state.busy && state.paymentInfo == null,
          checking: state.busy,
          onConfirmTransfer: confirmCounterTransfer,
          onReload: blocked
              ? null
              : () => controller.preparePayment(reload: true),
          onOpenFallback: blocked ? null : launchPaymentUri,
        ),
      ],
      if (order.status == 1 && order.paymentStatus == 1)
        FilledButton.icon(
          style: const ButtonStyle(
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(24)),
              ),
            ),
          ),
          onPressed: blocked ? null : state.complete,
          icon: const Icon(Icons.task_alt),
          label: const Text('Hoàn thành & giao thuốc'),
        ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        style: const ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(24)),
            ),
          ),
        ),
        onPressed: state.busy ? null : state.readOrder,
        icon: const Icon(Icons.refresh),
        label: const Text('Kiểm tra trạng thái đơn'),
      ),
      if (order.canCancel) ...[
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(24)),
            ),
            // Thông báo lỗi thao tác.
            foregroundColor: _c(context, CounterColors.error),
          ),
          onPressed: blocked ? null : cancelOrder,
          icon: const Icon(Icons.cancel_outlined),
          label: const Text('Hủy đơn'),
        ),
      ],
    ];
  }
}

/// Ảnh thuốc trong giỏ hoặc danh sách đã chọn.
class _CartImage extends StatelessWidget {
  /// Khởi tạo _CartImage với các dữ liệu và phụ thuộc được truyền vào.
  const _CartImage({required this.product});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CatalogProduct product;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Ảnh thuốc trong giỏ hoặc danh sách đã chọn.
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: Container(
      width: 88,
      height: 88,
      padding: const EdgeInsets.all(8),
      // Nền khung ảnh và thông tin quy cách.
      color: _c(context, CounterColors.productBackground),
      child: Uri.tryParse(product.image)?.scheme == 'https'
          ? Image.network(
              product.image,
              fit: BoxFit.contain,
              semanticLabel: 'Ảnh ${product.name}',
              errorBuilder: (_, _, _) => Icon(
                Icons.medication_outlined,
                // Biểu tượng khi ảnh thuốc thiếu hoặc tải lỗi.
                color: _c(context, CounterColors.imagePlaceholder),
              ),
            )
          : Icon(
              Icons.medication_outlined,
              // Biểu tượng khi ảnh thuốc thiếu hoặc tải lỗi.
              color: _c(context, CounterColors.imagePlaceholder),
            ),
    ),
  );
}

// Thẻ nhỏ phục vụ chọn nhanh: ảnh và tên cùng hàng, chỉ một quy cách được chọn.
/// Thành phần _DrugCard dùng cho giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
class _DrugCard extends StatefulWidget {
  /// Khởi tạo _DrugCard với các dữ liệu và phụ thuộc được truyền vào.
  const _DrugCard({
    super.key,
    required this.product,
    required this.enabled,
    required this.onAdd,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CatalogProduct product;
  final bool enabled;
  final ValueChanged<CatalogPrice> onAdd;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<_DrugCard> createState() => _DrugCardState();
}

/// Trạng thái và vòng đời của widget DrugCard.
class _DrugCardState extends State<_DrugCard> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  int? selectedId;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
  @override
  Widget build(BuildContext context) {
    final units = widget.product.prices;
    final unit =
        units.where((v) => v.id == selectedId).firstOrNull ??
        units.where((v) => v.available).firstOrNull ??
        units.firstOrNull;
    return _CompactPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CompactProduct(product: widget.product),
          if (widget.product.prescription) ...[
            const SizedBox(height: 8),
            const _Note('Thuốc kê đơn · Kiểm tra đơn thuốc'),
          ],
          const SizedBox(height: 12),
          if (unit != null) ...[
            DropdownButtonFormField<int>(
              initialValue: unit.id,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Đơn vị tính',
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              items: [
                for (final value in units)
                  DropdownMenuItem(value: value.id, child: Text(value.unit)),
              ],
              onChanged: widget.enabled
                  ? (value) => setState(() => selectedId = value)
                  : null,
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  formatVnd(unit.original),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    // Giá và tổng tiền cần thu.
                    color: _c(context, CounterColors.amount),
                  ),
                ),
                FilledButton.icon(
                  style: const ButtonStyle(
                    shape: WidgetStatePropertyAll(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(24)),
                      ),
                    ),
                  ),
                  onPressed: widget.enabled && unit.available
                      ? () => widget.onAdd(unit)
                      : null,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(unit.available ? 'Thêm' : 'Hết hàng'),
                ),
              ],
            ),
          ] else
            const _Note('Chưa có quy cách bán.'),
        ],
      ),
    );
  }
}

/// Thành phần _CompactProduct dùng cho giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
class _CompactProduct extends StatelessWidget {
  /// Khởi tạo _CompactProduct với các dữ liệu và phụ thuộc được truyền vào.
  const _CompactProduct({required this.product, this.subtitle});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CatalogProduct product;
  final String? subtitle;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(width: 56, height: 64, child: _CartImage(product: product)),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.displayName,
              style: TextStyle(
                fontSize: 15,
                height: 1.4,
                fontWeight: FontWeight.w600,
                // Tiêu đề và thông tin chính.
                color: _c(context, CounterColors.title),
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              _Note(subtitle!),
            ],
          ],
        ),
      ),
    ],
  );
}

/// Thành phần _SelectedLine dùng cho giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
class _SelectedLine extends StatelessWidget {
  /// Khởi tạo _SelectedLine với các dữ liệu và phụ thuộc được truyền vào.
  const _SelectedLine({
    required this.line,
    required this.enabled,
    required this.onQuantity,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CounterSelection line;
  final bool enabled;
  final ValueChanged<int> onQuantity;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
  @override
  Widget build(BuildContext context) => _CompactPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CompactProduct(
          product: line.product,
          subtitle: '${line.unit.unit} · ${formatVnd(line.unit.original)}',
        ),
        const SizedBox(height: 8),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          runSpacing: 4,
          children: [
            IconButton(
              tooltip: 'Giảm số lượng',
              onPressed: enabled ? () => onQuantity(line.quantity - 1) : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '${line.quantity}',
                semanticsLabel: 'Số lượng ${line.quantity}',
              ),
            ),
            IconButton(
              tooltip: 'Tăng số lượng',
              onPressed: enabled ? () => onQuantity(line.quantity + 1) : null,
              icon: const Icon(Icons.add_circle_outline),
            ),
            TextButton(
              style: const ButtonStyle(
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(24)),
                  ),
                ),
              ),
              onPressed: enabled ? () => onQuantity(0) : null,
              child: const Text('Bỏ món'),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Thành phần _CompactPanel dùng cho giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
class _CompactPanel extends StatelessWidget {
  /// Khởi tạo _CompactPanel với các dữ liệu và phụ thuộc được truyền vào.
  const _CompactPanel({required this.child});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final Widget child;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
  @override
  Widget build(BuildContext context) => Material(
    // Bề mặt các vùng thông tin và sản phẩm.
    color: _c(context, CounterColors.panel),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      // Viền phân chia nội dung.
      side: BorderSide(color: _c(context, CounterColors.border)),
    ),
    child: Padding(padding: const EdgeInsets.all(12), child: child),
  );
}

/// Thành phần _CustomerIdentity dùng cho giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
class _CustomerIdentity extends StatelessWidget {
  /// Khởi tạo _CustomerIdentity với các dữ liệu và phụ thuộc được truyền vào.
  const _CustomerIdentity({
    required this.name,
    required this.phone,
    this.compact = false,
    this.avatar,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String name, phone;
  final bool compact;
  final String? avatar;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
  @override
  Widget build(BuildContext context) => compact
      ? Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AccountAvatar(url: avatar, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      // Tiêu đề và thông tin chính.
                      color: _c(context, CounterColors.title),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _Note(
                    phone.startsWith('+84') ? '0${phone.substring(3)}' : phone,
                  ),
                ],
              ),
            ),
          ],
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Note('Khách mua tại quầy'),
            const SizedBox(height: 4),
            Text(
              name,
              style: TextStyle(
                fontSize: 22,
                height: 1.4,
                fontWeight: FontWeight.w600,
                // Tiêu đề và thông tin chính.
                color: _c(context, CounterColors.title),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.phone_outlined,
                  size: 18,
                  // Chú thích, đơn vị và thông tin phụ.
                  color: _c(context, CounterColors.caption),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Note(
                    phone.startsWith('+84') ? '0${phone.substring(3)}' : phone,
                  ),
                ),
              ],
            ),
          ],
        );
}

// Tách tiền thuốc, tổng giảm và xu để nhân viên đối chiếu trước khi thu tiền.
/// Thành phần _PaymentSummary dùng cho giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
class _PaymentSummary extends StatelessWidget {
  /// Khởi tạo _PaymentSummary với các dữ liệu và phụ thuộc được truyền vào.
  const _PaymentSummary({required this.quote});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CounterQuote quote;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
  @override
  Widget build(BuildContext context) => _Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Title('Tóm tắt thanh toán'),
        const SizedBox(height: 16),
        _PaymentAmountLine(
          label: 'Tiền thuốc',
          value: formatVnd(quote.original),
        ),
        const SizedBox(height: 8),
        _PaymentAmountLine(
          label: 'Tổng giảm',
          value: formatVnd(quote.original - quote.total),
        ),
        const SizedBox(height: 16),
        // Viền phân chia nội dung.
        Divider(height: 1, color: _c(context, CounterColors.border)),
        const SizedBox(height: 16),
        _PaymentCoinLine(label: 'Xu sử dụng', value: quote.used),
        const SizedBox(height: 12),
        _PaymentCoinLine(label: 'Xu sẽ nhận', value: quote.earned),
        const SizedBox(height: 20),
        Container(
          key: const ValueKey('counter-payment-total'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            // Nền tổng tiền cần thu sau khi áp dụng ưu đãi và xu.
            color: _c(context, CounterColors.paymentTotalBackground),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tổng cần thanh toán',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  // Nhãn tổng tiền cần thanh toán.
                  color: _c(context, CounterColors.paymentTotalLabel),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                formatVnd(quote.total),
                style: TextStyle(
                  fontSize: 28,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  // Số tiền cuối cùng cần thu.
                  color: _c(context, CounterColors.paymentTotalValue),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const _Note('Giá, ưu đãi và xu được kiểm tra lại khi tạo đơn.'),
      ],
    ),
  );
}

/// Thành phần _PaymentAmountLine dùng cho giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
class _PaymentAmountLine extends StatelessWidget {
  /// Khởi tạo _PaymentAmountLine với các dữ liệu và phụ thuộc được truyền vào.
  const _PaymentAmountLine({required this.label, required this.value});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String label, value;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    spacing: 12,
    runSpacing: 4,
    children: [
      _Note(label),
      Text(
        value,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          // Tiêu đề và thông tin chính.
          color: _c(context, CounterColors.title),
        ),
      ),
    ],
  );
}

/// Thành phần _PaymentCoinLine dùng cho giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
class _PaymentCoinLine extends StatelessWidget {
  /// Khởi tạo _PaymentCoinLine với các dữ liệu và phụ thuộc được truyền vào.
  const _PaymentCoinLine({required this.label, required this.value});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String label;
  final BigInt value;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(
        width: 24,
        height: 24,
        child: FittedBox(child: AccountCoin()),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _PaymentAmountLine(label: label, value: '$value xu'),
      ),
    ],
  );
}

/// Thành phần _CoinBalance dùng cho giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
class _CoinBalance extends StatelessWidget {
  /// Khởi tạo _CoinBalance với các dữ liệu và phụ thuộc được truyền vào.
  const _CoinBalance({required this.points});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final BigInt points;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      // Nền nhạt của khối xu tích lũy.
      color: _c(context, CounterColors.coinBackground),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          width: 36,
          height: 36,
          child: FittedBox(child: AccountCoin()),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Xu tích lũy',
                style: TextStyle(
                  fontSize: 14,
                  // Biểu tượng và con số xu có độ tương phản rõ trên nền nhạt.
                  color: _c(context, CounterColors.coinForeground),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$points xu',
                style: TextStyle(
                  fontSize: 24,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  // Biểu tượng và con số xu có độ tương phản rõ trên nền nhạt.
                  color: _c(context, CounterColors.coinForeground),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Thành phần _PaymentChoice dùng cho giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
class _PaymentChoice extends StatelessWidget {
  /// Khởi tạo _PaymentChoice với các dữ liệu và phụ thuộc được truyền vào.
  const _PaymentChoice({
    required this.selected,
    required this.method,
    required this.onTap,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final bool selected;
  final int method;
  final VoidCallback? onTap;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tạo đơn tại quầy, giỏ đã chọn và kết quả thanh toán.
  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(16),
      backgroundColor: selected
          // Nền bước đang chọn và thông báo nhận trực tiếp.
          ? _c(context, CounterColors.stepBackground)
          // Bề mặt các vùng thông tin và sản phẩm.
          : _c(context, CounterColors.panel),
    ),
    onPressed: onTap,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          method == 0 ? Icons.payments_outlined : Icons.qr_code_rounded,
          size: 28,
        ),
        const SizedBox(height: 12),
        Text(
          method == 0 ? 'Tiền mặt' : 'Chuyển khoản (QR)',
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
          size: 20,
        ),
      ],
    ),
  );
}

/// Khung nhóm nội dung theo thiết kế của màn hình.
class _Panel extends StatelessWidget {
  /// Khởi tạo _Panel với các dữ liệu và phụ thuộc được truyền vào.
  const _Panel({required this.child});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final Widget child;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung nhóm nội dung theo thiết kế của màn hình.
  @override
  Widget build(BuildContext context) => Material(
    // Bề mặt các vùng thông tin và sản phẩm.
    color: _c(context, CounterColors.panel),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      // Viền phân chia nội dung.
      side: BorderSide(color: _c(context, CounterColors.border)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: const EdgeInsets.all(20), child: child),
  );
}

/// Tiêu đề dùng trong các thẻ và biểu mẫu.
class _Title extends StatelessWidget {
  /// Khởi tạo _Title với các dữ liệu và phụ thuộc được truyền vào.
  const _Title(this.text);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String text;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tiêu đề dùng trong các thẻ và biểu mẫu.
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: TextStyle(
        fontSize: 20,
        height: 1.4,
        fontWeight: FontWeight.w600,
        // Tiêu đề và thông tin chính.
        color: _c(context, CounterColors.title),
      ),
    ),
  );
}

/// Chú thích hỗ trợ người dùng trong luồng thao tác.
class _Note extends StatelessWidget {
  /// Khởi tạo _Note với các dữ liệu và phụ thuộc được truyền vào.
  const _Note(this.text);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String text;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Chú thích hỗ trợ người dùng trong luồng thao tác.
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 14,
      height: 1.5,
      // Chú thích, đơn vị và thông tin phụ.
      color: _c(context, CounterColors.caption),
    ),
  );
}

/// Dòng thông tin trong quy trình bán tại quầy.
class _Info extends StatelessWidget {
  /// Khởi tạo _Info với các dữ liệu và phụ thuộc được truyền vào.
  const _Info(this.title, this.text);
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String title, text;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Dòng thông tin trong quy trình bán tại quầy.
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      // Nền bước đang chọn và thông báo nhận trực tiếp.
      color: _c(context, CounterColors.stepBackground),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            // Nhãn bước đang chọn.
            color: _c(context, CounterColors.stepText),
          ),
        ),
        const SizedBox(height: 8),
        _Note(text),
      ],
    ),
  );
}
