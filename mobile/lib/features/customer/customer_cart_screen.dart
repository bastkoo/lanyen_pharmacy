// customer_cart_screen.dart — Giỏ thuốc, đổi đơn vị, sửa số lượng và tổng tiền.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/theme/app_colors.dart';
import '../../models/catalog.dart';
import '../../models/customer_cart.dart';
import 'customer_components.dart';
import 'customer_home_controller.dart';
import 'customer_cart_controller.dart';
import 'customer_messages.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Giỏ thuốc, đổi đơn vị, sửa số lượng và tổng tiền; giữ nguyên các slot và chú thích màu hiện có.
class CustomerCartColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  CustomerCartColors._();
  // Nền toàn trang giỏ hàng.
  static const page = AppColors.background;
  // Nền thanh tiêu đề Giỏ hàng.
  static const headerBackground = AppColors.appBarBackground;
  // Chữ Giỏ hàng trên thanh tiêu đề.
  static const headerTitle = AppColors.appBarForeground;
  // Mũi tên quay lại mua sắm.
  static const backIcon = AppColors.appBarForeground;
  // Nền thẻ sản phẩm.
  static const card = AppColors.surface;
  // Tên sản phẩm trong thẻ.
  static const productName = AppColors.textPrimary;
  // Nền vùng ảnh sản phẩm.
  static const imageBackground = AppColors.background;
  // Icon thay thế ảnh thuốc.
  static const imagePlaceholder = AppColors.textSecondary;
  // Giá hiện tại của sản phẩm.
  static const productPrice = AppColors.primaryDark;
  // Giá gốc gạch ngang.
  static const originalPrice = AppColors.textSecondary;
  // Icon tăng giảm số lượng.
  static const quantityIcon = AppColors.textPrimary;
  // Chữ số lượng sản phẩm.
  static const quantityText = AppColors.textPrimary;
  // Hai vạch ngăn cách nút trừ, số lượng và nút cộng trong ô số lượng.
  static const quantityDivider = AppColors.border;
  // Nền ô số lượng chia ba ngăn.
  static const quantityBackground = AppColors.surface;
  // Viền ô số lượng và đơn vị.
  static const controlBorder = AppColors.border;
  // Chữ đơn vị bán đang chọn.
  static const unitText = AppColors.textPrimary;
  // Nền nhãn Đang ưu đãi.
  static const offerBackground = AppColors.primaryLight;
  // Chữ Đang ưu đãi.
  static const offerText = AppColors.primaryDark;
  // Nền khối chương trình khuyến mãi dưới thẻ.
  static const promotionBackground = AppColors.background;
  // Icon giảm giá bên cạnh chương trình khuyến mãi.
  static const promotionIcon = AppColors.primaryDark;
  // Nội dung chương trình khuyến mãi.
  static const promotionText = AppColors.textSecondary;
  // Tiêu đề Giảm ...% / Chương trình khuyến mãi ở dưới thẻ sản phẩm.
  static const promotionTitle = AppColors.primaryDark;
  // Nền đỏ của nút xóa khi vuốt thẻ.
  static const deleteBackground = AppColors.error;
  // Icon thùng rác trong vùng xóa.
  static const deleteForeground = AppColors.surface;
  // Ô chọn sản phẩm đã chọn.
  static const selection = AppColors.primaryDark;
  // Dấu tích của ô chọn.
  static const selectionCheck = AppColors.surface;
  // Ẩn dấu tích mặc định để dùng dấu tích nhỏ hơn ở chính giữa ô tròn.
  static const selectionNativeCheck = Color(0x00000000);
  // Nhãn Chọn tất cả và số sản phẩm.
  static const selectionLabel = AppColors.textPrimary;
  // Chữ Tiếp tục mua sắm.
  static const continueText = AppColors.primaryDark;
  // Cảnh báo tồn kho hoặc điều kiện tư vấn.
  static const warning = AppColors.error;
  // Nền thanh tổng tiền cố định.
  static const summaryBackground = AppColors.surface;
  // Viền phía trên thanh tổng tiền.
  static const summaryBorder = AppColors.border;
  // Nhãn Thành tiền.
  static const totalLabel = AppColors.textPrimary;
  // Số tiền thanh toán dự kiến.
  static const totalAmount = AppColors.primaryDark;
  // Tổng giá gốc gạch ngang, nhỏ hơn giá hiện tại, dưới dòng Thành tiền.
  static const totalOriginalAmount = AppColors.textSecondary;
  // Nhãn Tiết kiệm được.
  static const savingLabel = AppColors.textSecondary;
  // Số tiền tiết kiệm được.
  static const savingAmount = AppColors.primaryDark;
  // Số xu dự kiến được nhận.
  static const earnedCoins = AppColors.warning;
  // Nền vàng của đồng xu giống --AppColors.resolve(context, warning)-color trên Website.
  static const coinBackground = Color(0xFFFFC107);
  // Viền và ký hiệu đồng xu giống --coin-edge trên Website.
  static const coinEdge = Color(0xFF9B6800);
  // Nền nút Mua hàng.
  static const buyBackground = AppColors.primaryDark;
  // Chữ nút Mua hàng.
  static const buyText = AppColors.surface;
  // Vòng tải khi kéo cập nhật giỏ.
  static const refresh = AppColors.primaryDark;
  // Chữ snackbar; null giữ Theme hiện tại.
  static const Color? snackbarText = null;
  // Lời nhắc ở giữa màn hình khi giỏ hàng trống.
  static const emptyMessage = AppColors.textSecondary;
  // Chữ nút Tiếp tục mua sắm ở trạng thái giỏ trống.
  static const emptyAction = AppColors.primaryDark;
  // Nền hộp thoại xác nhận xóa sản phẩm.
  static const confirmBackground = AppColors.surface;
  // Tiêu đề Xóa sản phẩm trong hộp thoại.
  static const confirmTitle = AppColors.textPrimary;
  // Câu hỏi có tên sản phẩm trong hộp thoại xác nhận.
  static const confirmDescription = AppColors.textSecondary;
  // Biểu tượng thùng rác trong hộp thoại xác nhận.
  static const confirmIcon = AppColors.error;
  // Nền tròn nhạt sau icon thùng rác.
  static const confirmIconBackground = AppColors.errorBackground;
  // Biểu tượng đóng hộp thoại xác nhận xóa.
  static const confirmCloseIcon = AppColors.textPrimary;
  // Nền nút Giữ lại sản phẩm.
  static const confirmCancelBackground = AppColors.background;
  // Chữ nút Giữ lại sản phẩm.
  static const confirmCancelText = AppColors.primaryDark;
  // Nền nút xác nhận Xóa sản phẩm.
  static const confirmDeleteBackground = AppColors.error;
  // Chữ nút xác nhận Xóa sản phẩm.
  static const confirmDeleteText = AppColors.surface;
  // Lớp phủ sau hộp thoại; null giữ màu Theme hiện tại.
  static const Color? confirmBarrier = null;
}

// Trang giỏ giữ lựa chọn và báo giá, dùng chung dữ liệu lưu giỏ với shell.
/// Thành phần CustomerCartScreen dùng cho giỏ thuốc, đổi đơn vị, sửa số lượng và tổng tiền.
class CustomerCartScreen extends StatefulWidget {
  /// Khởi tạo CustomerCartScreen với các dữ liệu và phụ thuộc được truyền vào.
  const CustomerCartScreen({
    super.key,
    required this.home,
    required this.onContinue,
    required this.onCheckout,
    this.onBack,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CustomerHomeController home;
  final VoidCallback onContinue;
  final ValueChanged<List<int>> onCheckout;
  final VoidCallback? onBack;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<CustomerCartScreen> createState() => _CustomerCartScreenState();
}

/// Trạng thái và vòng đời của widget CustomerCartScreen.
class _CustomerCartScreenState extends State<CustomerCartScreen> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final CustomerCartController controller;
  bool confirmingRemoval = false;

  /// empty: Dựng trạng thái giỏ trống và thao tác tiếp tục xem thuốc.
  bool get empty =>
      !widget.home.cartLoading &&
      widget.home.cartError == null &&
      widget.home.cart != null &&
      widget.home.cart!.items.isEmpty;
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    controller = CustomerCartController(widget.home);
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  /// edit: Mở trình chỉnh sửa dòng giỏ hoặc địa chỉ đang chọn.
  Future<void> edit(CartLine line, int quantity, {int? unitId}) async {
    if (quantity == 0) {
      if (confirmingRemoval || controller.busy) return;
      final owner = widget.home.customerId;
      confirmingRemoval = true;
      final confirmed = await showDialog<bool>(
        context: context,
        // Màu này thể hiện lớp phủ phía sau hộp thoại.
        barrierColor: CustomerCartColors.confirmBarrier,
        builder: (_) => _ConfirmCartRemoval(name: line.name),
      );
      confirmingRemoval = false;
      if (!mounted || confirmed != true || owner != widget.home.customerId) {
        return;
      }
    }
    final ok = await widget.home.editCart(
      line,
      quantity,
      destinationId: unitId,
    );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.home.purchaseMessage ?? 'Chưa thể cập nhật giỏ.',
            // Màu này thể hiện nội dung chữ.
            style: const TextStyle(color: CustomerCartColors.snackbarText),
          ),
        ),
      );
    }
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giỏ thuốc, đổi đơn vị, sửa số lượng và tổng tiền.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Scaffold(
      // Nền toàn trang giỏ hàng.
      backgroundColor: AppColors.resolve(context, CustomerCartColors.page),
      appBar: AppBar(
        // Nền thanh tiêu đề Giỏ hàng.
        backgroundColor: AppColors.resolveHeader(
          context,
          // Nền thanh tiêu đề Giỏ hàng.
          CustomerCartColors.headerBackground,
        ),
        leading: IconButton(
          key: const ValueKey('cart-back'),
          tooltip: 'Quay lại',
          onPressed: widget.onBack ?? () => Navigator.of(context).maybePop(),
          icon: Icon(
            Icons.arrow_back,
            // Mũi tên quay lại mua sắm.
            color: AppColors.resolveHeader(
              context,
              // Mũi tên quay lại mua sắm.
              CustomerCartColors.backIcon,
            ),
          ),
        ),
        title: Text(
          'Giỏ hàng',
          style: TextStyle(
            // Chữ Giỏ hàng trên thanh tiêu đề.
            color: AppColors.resolveHeader(
              context,
              // Chữ Giỏ hàng trên thanh tiêu đề.
              CustomerCartColors.headerTitle,
            ),
          ),
        ),
      ),
      bottomNavigationBar: empty
          ? null
          : _CartSummary(
              controller: controller,
              onCheckout: () =>
                  widget.onCheckout(controller.selected.toList()..sort()),
            ),
      body: empty
          ? _EmptyCart(onContinue: widget.onContinue)
          : RefreshIndicator(
              // Vòng tải khi kéo cập nhật giỏ.
              color: AppColors.resolve(context, CustomerCartColors.refresh),
              onRefresh: () async {
                await widget.home.loadCart();
                await controller.refresh();
              },
              child: ListView(
                key: const ValueKey('customer-cart'),
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  _CartSelection(
                    controller: controller,
                    onContinue: widget.onContinue,
                  ),
                  if (widget.home.cartLoading && widget.home.cart == null)
                    const CustomerStatus(loading: true),
                  if (widget.home.cartError != null)
                    CustomerStatus(
                      message: widget.home.cartError!,
                      onRetry: widget.home.loadCart,
                    ),
                  if (controller.lines.isEmpty &&
                      widget.home.cartError == null &&
                      !widget.home.cartLoading)
                    const CustomerStatus(message: 'Giỏ hàng chưa có sản phẩm.')
                  else if (controller.lines.isNotEmpty) ...[
                    Text(
                      '${widget.home.cart?.productCount ?? 0} sản phẩm',
                      style: TextStyle(
                        // Nhãn Chọn tất cả và số sản phẩm.
                        color: AppColors.resolve(
                          context,
                          // Nhãn Chọn tất cả và số sản phẩm.
                          CustomerCartColors.selectionLabel,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (controller.loading)
                      LinearProgressIndicator(
                        // Vòng tải khi kéo cập nhật giỏ.
                        color: AppColors.resolve(
                          context,
                          // Vòng tải khi kéo cập nhật giỏ.
                          CustomerCartColors.refresh,
                        ),
                      ),
                    if (controller.error != null)
                      CustomerStatus(
                        message: controller.error!,
                        onRetry: controller.refresh,
                      ),
                    for (final line in controller.lines)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _SwipeCartLine(
                          key: ValueKey('cart-line-${line.unitId}'),
                          unitId: line.unitId,
                          disabled: controller.busy,
                          onDelete: () => edit(line, 0),
                          child: _CartProductCard(
                            line: line,
                            selected: controller.selected.contains(line.unitId),
                            busy: controller.busy,
                            onToggle: () => controller.toggle(line.unitId),
                            onQuantity: (q) => edit(line, q),
                            onUnit: (id) =>
                                edit(line, line.quantity, unitId: id),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
    ),
  );
}

// Giỏ trống chỉ hiện lời nhắc và đường dẫn tiếp tục mua sắm ở giữa màn hình.
/// Trạng thái giỏ trống và điều hướng tiếp tục xem thuốc.
class _EmptyCart extends StatelessWidget {
  /// Khởi tạo _EmptyCart với các dữ liệu và phụ thuộc được truyền vào.
  const _EmptyCart({required this.onContinue});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final VoidCallback onContinue;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Trạng thái giỏ trống và điều hướng tiếp tục xem thuốc.
  @override
  Widget build(BuildContext context) => Center(
    key: const ValueKey('cart-empty'),
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Giỏ hàng hiện tại đang trống',
            textAlign: TextAlign.center,
            style: TextStyle(
              // Lời nhắc ở giữa màn hình khi giỏ hàng trống.
              color: AppColors.resolve(
                context,
                // Lời nhắc ở giữa màn hình khi giỏ hàng trống.
                CustomerCartColors.emptyMessage,
              ),
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const ValueKey('cart-empty-continue'),
            onPressed: onContinue,
            style: TextButton.styleFrom(
              // Chữ nút Tiếp tục mua sắm ở trạng thái giỏ trống.
              foregroundColor: AppColors.resolve(
                context,
                // Chữ nút Tiếp tục mua sắm ở trạng thái giỏ trống.
                CustomerCartColors.emptyAction,
              ),
            ),
            child: const Text('Tiếp tục mua sắm'),
          ),
        ],
      ),
    ),
  );
}

// Hộp xác nhận cùng kiểu bo góc với thông báo đăng nhập, chỉ xóa sau khi xác nhận.
/// Hộp thoại xác nhận xóa thuốc khỏi giỏ.
class _ConfirmCartRemoval extends StatelessWidget {
  /// Khởi tạo _ConfirmCartRemoval với các dữ liệu và phụ thuộc được truyền vào.
  const _ConfirmCartRemoval({required this.name});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String name;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Hộp thoại xác nhận xóa thuốc khỏi giỏ.
  @override
  Widget build(BuildContext context) => Dialog(
    key: const ValueKey('cart-delete-dialog'),
    // Nền hộp thoại xác nhận xóa sản phẩm.
    backgroundColor: AppColors.resolve(
      context,
      // Nền hộp thoại xác nhận xóa sản phẩm.
      CustomerCartColors.confirmBackground,
    ),
    insetPadding: const EdgeInsets.all(20),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Đóng',
                onPressed: () => Navigator.pop(context, false),
                icon: Icon(
                  Icons.close,
                  // Biểu tượng đóng hộp thoại xác nhận xóa.
                  color: AppColors.resolve(
                    context,
                    // Biểu tượng đóng hộp thoại xác nhận xóa.
                    CustomerCartColors.confirmCloseIcon,
                  ),
                ),
              ),
            ),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // Nền tròn nhạt sau icon thùng rác.
                color: AppColors.resolve(
                  context,
                  // Nền tròn nhạt sau icon thùng rác.
                  CustomerCartColors.confirmIconBackground,
                ),
              ),
              child: Icon(
                Icons.delete_outline,
                size: 36,
                // Biểu tượng thùng rác trong hộp thoại xác nhận.
                color: AppColors.resolve(
                  context,
                  // Biểu tượng thùng rác trong hộp thoại xác nhận.
                  CustomerCartColors.confirmIcon,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Xóa sản phẩm?',
              textAlign: TextAlign.center,
              style: TextStyle(
                // Tiêu đề Xóa sản phẩm trong hộp thoại.
                color: AppColors.resolve(
                  context,
                  // Tiêu đề Xóa sản phẩm trong hộp thoại.
                  CustomerCartColors.confirmTitle,
                ),
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Bạn có muốn xóa “$name” khỏi giỏ hàng không?',
              textAlign: TextAlign.center,
              style: TextStyle(
                // Câu hỏi có tên sản phẩm trong hộp thoại xác nhận.
                color: AppColors.resolve(
                  context,
                  // Câu hỏi có tên sản phẩm trong hộp thoại xác nhận.
                  CustomerCartColors.confirmDescription,
                ),
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                TextButton(
                  key: const ValueKey('cart-delete-cancel'),
                  onPressed: () => Navigator.pop(context, false),
                  style: TextButton.styleFrom(
                    // Nền nút Giữ lại sản phẩm.
                    backgroundColor: AppColors.resolve(
                      context,
                      // Nền nút Giữ lại sản phẩm.
                      CustomerCartColors.confirmCancelBackground,
                    ),
                    // Chữ nút Giữ lại sản phẩm.
                    foregroundColor: AppColors.resolve(
                      context,
                      // Chữ nút Giữ lại sản phẩm.
                      CustomerCartColors.confirmCancelText,
                    ),
                    minimumSize: const Size(120, 48),
                  ),
                  child: const Text('Giữ lại'),
                ),
                FilledButton(
                  key: const ValueKey('cart-delete-confirm'),
                  onPressed: () => Navigator.pop(context, true),
                  style: FilledButton.styleFrom(
                    // Nền nút xác nhận Xóa sản phẩm.
                    backgroundColor: AppColors.resolve(
                      context,
                      // Nền nút xác nhận Xóa sản phẩm.
                      CustomerCartColors.confirmDeleteBackground,
                    ),
                    // Chữ nút xác nhận Xóa sản phẩm.
                    foregroundColor: AppColors.resolve(
                      context,
                      // Chữ nút xác nhận Xóa sản phẩm.
                      CustomerCartColors.confirmDeleteText,
                    ),
                    minimumSize: const Size(120, 48),
                  ),
                  child: const Text('Xóa sản phẩm'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

// Chọn tất cả và tiếp tục mua sắm tự xuống hàng trên màn nhỏ.
/// Điều khiển chọn các dòng giỏ cần thanh toán.
class _CartSelection extends StatelessWidget {
  /// Khởi tạo _CartSelection với các dữ liệu và phụ thuộc được truyền vào.
  const _CartSelection({required this.controller, required this.onContinue});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CustomerCartController controller;
  final VoidCallback onContinue;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Điều khiển chọn các dòng giỏ cần thanh toán.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CartCheck(
              value: controller.allSelected,
              onChanged: controller.busy || controller.selectable.isEmpty
                  ? null
                  : (_) => controller.selectAll(),
            ),
            Flexible(
              child: Text(
                'Chọn tất cả',
                style: TextStyle(
                  // Nhãn Chọn tất cả và số sản phẩm.
                  color: AppColors.resolve(
                    context,
                    // Nhãn Chọn tất cả và số sản phẩm.
                    CustomerCartColors.selectionLabel,
                  ),
                ),
              ),
            ),
          ],
        ),
        TextButton(
          onPressed: onContinue,
          style: TextButton.styleFrom(
            // Chữ Tiếp tục mua sắm.
            foregroundColor: AppColors.resolve(
              context,
              // Chữ Tiếp tục mua sắm.
              CustomerCartColors.continueText,
            ),
          ),
          child: const Text('Tiếp tục mua sắm'),
        ),
      ],
    ),
  );
}

// Ô chọn tròn giữ hành vi bàn phím của Checkbox, dấu tích nhỏ 11px ở chính giữa.
/// Ô đánh dấu dòng thuốc được chọn.
class _CartCheck extends StatelessWidget {
  /// Khởi tạo _CartCheck với các dữ liệu và phụ thuộc được truyền vào.
  const _CartCheck({
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final bool value;
  final ValueChanged<bool?>? onChanged;
  final String? semanticLabel;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Ô đánh dấu dòng thuốc được chọn.
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 40,
    height: 40,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Checkbox(
          value: value,
          onChanged: onChanged,
          semanticLabel: semanticLabel,
          shape: const CircleBorder(),
          // Ô chọn sản phẩm đã chọn.
          activeColor: AppColors.resolve(context, CustomerCartColors.selection),
          // Ẩn dấu tích mặc định để dùng dấu tích nhỏ hơn ở chính giữa ô tròn.
          checkColor: AppColors.resolve(
            context,
            // Ẩn dấu tích mặc định để dùng dấu tích nhỏ hơn ở chính giữa ô tròn.
            CustomerCartColors.selectionNativeCheck,
          ),
        ),
        if (value)
          IgnorePointer(
            child: ExcludeSemantics(
              child: Icon(
                Icons.check,
                size: 11,
                // Dấu tích của ô chọn.
                color: AppColors.resolve(
                  context,
                  // Dấu tích của ô chọn.
                  CustomerCartColors.selectionCheck,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

// Vuốt phải sang trái chỉ mở nút xóa đỏ, phải bấm nút mới thực sự xóa.
/// Dòng giỏ hỗ trợ vuốt để mở thao tác xóa.
class _SwipeCartLine extends StatefulWidget {
  /// Khởi tạo _SwipeCartLine với các dữ liệu và phụ thuộc được truyền vào.
  const _SwipeCartLine({
    super.key,
    required this.unitId,
    required this.child,
    required this.onDelete,
    required this.disabled,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int unitId;
  final Widget child;
  final VoidCallback onDelete;
  final bool disabled;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<_SwipeCartLine> createState() => _SwipeCartLineState();
}

/// Trạng thái và vòng đời của widget SwipeCartLine.
class _SwipeCartLineState extends State<_SwipeCartLine> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  double reveal = 0;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giỏ thuốc, đổi đơn vị, sửa số lượng và tổng tiền.
  @override
  Widget build(BuildContext context) => Semantics(
    customSemanticsActions: widget.disabled
        ? null
        : {
            const CustomSemanticsAction(label: 'Xóa khỏi giỏ hàng'):
                widget.onDelete,
          },
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(
              color: reveal == 0
                  // Nền thẻ sản phẩm.
                  ? AppColors.resolve(context, CustomerCartColors.card)
                  // Nền đỏ của nút xóa khi vuốt thẻ.
                  : AppColors.resolve(
                      context,
                      // Nền đỏ của nút xóa khi vuốt thẻ.
                      CustomerCartColors.deleteBackground,
                    ),
              child: Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: 80,
                  child: IconButton(
                    key: ValueKey('cart-delete-${widget.unitId}'),
                    tooltip: 'Xóa sản phẩm',
                    onPressed: widget.disabled || reveal == 0
                        ? null
                        : widget.onDelete,
                    // Icon thùng rác trong vùng xóa.
                    color: AppColors.resolve(
                      context,
                      // Icon thùng rác trong vùng xóa.
                      CustomerCartColors.deleteForeground,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 30),
                  ),
                ),
              ),
            ),
          ),
          GestureDetector(
            onHorizontalDragUpdate: widget.disabled
                ? null
                : (e) => setState(
                    () => reveal = (reveal - e.delta.dx).clamp(0.0, 80.0),
                  ),
            onHorizontalDragEnd: widget.disabled
                ? null
                : (_) => setState(() => reveal = reveal > 32 ? 80 : 0),
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              transform: Matrix4.translationValues(-reveal, 0, 0),
              child: widget.child,
            ),
          ),
        ],
      ),
    ),
  );
}

// Thẻ sản phẩm gồm ảnh, giá, số lượng, đơn vị và chương trình ưu đãi.
/// Thẻ thuốc trong giỏ với thông tin giá và thao tác chỉnh sửa.
class _CartProductCard extends StatelessWidget {
  /// Khởi tạo _CartProductCard với các dữ liệu và phụ thuộc được truyền vào.
  const _CartProductCard({
    required this.line,
    required this.selected,
    required this.busy,
    required this.onToggle,
    required this.onQuantity,
    required this.onUnit,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CartLine line;
  final bool selected, busy;
  final VoidCallback onToggle;
  final ValueChanged<int> onQuantity, onUnit;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thẻ thuốc trong giỏ với thông tin giá và thao tác chỉnh sửa.
  @override
  Widget build(BuildContext context) => Container(
    // Nền thẻ sản phẩm.
    color: AppColors.resolve(context, CustomerCartColors.card),
    padding: const EdgeInsets.fromLTRB(4, 12, 12, 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CartCheck(
          value: selected,
          onChanged: busy || !line.canSelect ? null : (_) => onToggle(),
          semanticLabel: 'Chọn ${line.name}',
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CartImage(line: line),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (line.discounted)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              // Nền nhãn Đang ưu đãi.
                              color: AppColors.resolve(
                                context,
                                // Nền nhãn Đang ưu đãi.
                                CustomerCartColors.offerBackground,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              line.discountPercent == null
                                  ? 'Đang ưu đãi'
                                  : 'Đang ưu đãi · -${line.discountPercent}%',
                              style: TextStyle(
                                // Chữ Đang ưu đãi.
                                color: AppColors.resolve(
                                  context,
                                  // Chữ Đang ưu đãi.
                                  CustomerCartColors.offerText,
                                ),
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        Text(
                          line.packaging.isEmpty
                              ? line.name
                              : '${line.name} (${line.packaging})',
                          style: TextStyle(
                            // Tên sản phẩm trong thẻ.
                            color: AppColors.resolve(
                              context,
                              // Tên sản phẩm trong thẻ.
                              CustomerCartColors.productName,
                            ),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              line.price == null
                                  ? 'Chưa tính được giá'
                                  : formatVnd(line.price!),
                              key: ValueKey('cart-price-${line.unitId}'),
                              style: TextStyle(
                                // Giá hiện tại của sản phẩm.
                                color: AppColors.resolve(
                                  context,
                                  // Giá hiện tại của sản phẩm.
                                  CustomerCartColors.productPrice,
                                ),
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (line.discounted)
                              Text(
                                formatVnd(line.original!),
                                key: ValueKey('cart-original-${line.unitId}'),
                                style: TextStyle(
                                  // Giá gốc gạch ngang.
                                  color: AppColors.resolve(
                                    context,
                                    // Giá gốc gạch ngang.
                                    CustomerCartColors.originalPrice,
                                  ),
                                  fontSize: 11,
                                  // Giá gốc gạch ngang.
                                  decorationColor: AppColors.resolve(
                                    context,
                                    // Giá gốc gạch ngang.
                                    CustomerCartColors.originalPrice,
                                  ),
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                          ],
                        ),
                        if (!line.available)
                          Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Text(
                              outOfStockMessage,
                              style: TextStyle(
                                // Cảnh báo tồn kho hoặc điều kiện tư vấn.
                                color: AppColors.resolve(
                                  context,
                                  // Cảnh báo tồn kho hoặc điều kiện tư vấn.
                                  CustomerCartColors.warning,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _QuantityControl(
                              line: line,
                              busy: busy,
                              onChanged: onQuantity,
                            ),
                            _UnitSelector(
                              line: line,
                              busy: busy,
                              onSelected: onUnit,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (line.discounted)
                Container(
                  margin: const EdgeInsets.only(top: 14),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    // Nền khối chương trình khuyến mãi dưới thẻ.
                    color: AppColors.resolve(
                      context,
                      // Nền khối chương trình khuyến mãi dưới thẻ.
                      CustomerCartColors.promotionBackground,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.sell_outlined,
                        // Icon giảm giá bên cạnh chương trình khuyến mãi.
                        color: AppColors.resolve(
                          context,
                          // Icon giảm giá bên cạnh chương trình khuyến mãi.
                          CustomerCartColors.promotionIcon,
                        ),
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              line.discountPercent == null
                                  ? 'Chương trình khuyến mãi'
                                  : 'Giảm ${line.discountPercent}% · Chương trình khuyến mãi',
                              style: TextStyle(
                                // Tiêu đề Giảm ...% / Chương trình khuyến mãi ở dưới thẻ sản phẩm.
                                color: AppColors.resolve(
                                  context,
                                  // Tiêu đề Giảm ...% / Chương trình khuyến mãi ở dưới thẻ sản phẩm.
                                  CustomerCartColors.promotionTitle,
                                ),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (line.promotionName.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                line.promotionName,
                                style: TextStyle(
                                  // Nội dung chương trình khuyến mãi.
                                  color: AppColors.resolve(
                                    context,
                                    // Nội dung chương trình khuyến mãi.
                                    CustomerCartColors.promotionText,
                                  ),
                                  fontSize: 11,
                                  height: 1.45,
                                ),
                              ),
                            ],
                            if (line.promotionalQuantity > 0 &&
                                line.promotionalQuantity < line.quantity)
                              Text(
                                'Áp dụng ${line.promotionalQuantity}/${line.quantity} ${line.unit}',
                                style: TextStyle(
                                  // Nội dung chương trình khuyến mãi.
                                  color: AppColors.resolve(
                                    context,
                                    // Nội dung chương trình khuyến mãi.
                                    CustomerCartColors.promotionText,
                                  ),
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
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

// Ảnh thuốc có icon dự phòng và chỉ dùng ảnh HTTPS.
/// Ảnh thuốc trong giỏ hoặc danh sách đã chọn.
class _CartImage extends StatelessWidget {
  /// Khởi tạo _CartImage với các dữ liệu và phụ thuộc được truyền vào.
  const _CartImage({required this.line});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CartLine line;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Ảnh thuốc trong giỏ hoặc danh sách đã chọn.
  @override
  Widget build(BuildContext context) {
    final placeholder = Icon(
      Icons.medication_outlined,
      // Icon thay thế ảnh thuốc.
      color: AppColors.resolve(context, CustomerCartColors.imagePlaceholder),
      size: 32,
    );
    final uri = Uri.tryParse(line.image);
    return Container(
      width: 48,
      height: 56,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        // Nền vùng ảnh sản phẩm.
        color: AppColors.resolve(context, CustomerCartColors.imageBackground),
        borderRadius: BorderRadius.circular(10),
      ),
      child: uri?.scheme == 'https' && uri!.host.isNotEmpty
          ? Image.network(
              line.image,
              fit: BoxFit.contain,
              semanticLabel: line.name,
              errorBuilder: (_, _, _) => placeholder,
            )
          : placeholder,
    );
  }
}

// Giảm từ một về không sẽ xóa sản phẩm khỏi giỏ.
/// Điều khiển tăng giảm số lượng thuốc.
class _QuantityControl extends StatelessWidget {
  /// Khởi tạo _QuantityControl với các dữ liệu và phụ thuộc được truyền vào.
  const _QuantityControl({
    required this.line,
    required this.busy,
    required this.onChanged,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CartLine line;
  final bool busy;
  final ValueChanged<int> onChanged;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Điều khiển tăng giảm số lượng thuốc.
  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey('cart-quantity-control-${line.unitId}'),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      // Nền ô số lượng chia ba ngăn.
      color: AppColors.resolve(context, CustomerCartColors.quantityBackground),
      border: Border.all(
        // Viền ô số lượng và đơn vị.
        color: AppColors.resolve(context, CustomerCartColors.controlBorder),
      ),
      borderRadius: BorderRadius.circular(24),
    ),
    child: SizedBox(
      height: (MediaQuery.textScalerOf(context).scale(12) * 1.5)
          .clamp(34.0, double.infinity)
          .toDouble(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: IconButton(
              key: ValueKey('cart-minus-${line.unitId}'),
              padding: EdgeInsets.zero,
              iconSize: 17,
              tooltip: line.quantity == 1
                  ? 'Xóa ${line.name}'
                  : 'Giảm số lượng',
              onPressed: busy ? null : () => onChanged(line.quantity - 1),
              icon: Icon(
                Icons.remove,
                // Icon tăng giảm số lượng.
                color: AppColors.resolve(
                  context,
                  // Icon tăng giảm số lượng.
                  CustomerCartColors.quantityIcon,
                ),
              ),
            ),
          ),
          VerticalDivider(
            width: 1,
            thickness: 1,
            // Hai vạch ngăn cách nút trừ, số lượng và nút cộng trong ô số lượng.
            color: AppColors.resolve(
              context,
              // Hai vạch ngăn cách nút trừ, số lượng và nút cộng trong ô số lượng.
              CustomerCartColors.quantityDivider,
            ),
          ),
          SizedBox(
            width: 30,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${line.quantity}',
                    key: ValueKey('cart-quantity-${line.unitId}'),
                    style: TextStyle(
                      // Chữ số lượng sản phẩm.
                      color: AppColors.resolve(
                        context,
                        // Chữ số lượng sản phẩm.
                        CustomerCartColors.quantityText,
                      ),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
          VerticalDivider(
            width: 1,
            thickness: 1,
            // Hai vạch ngăn cách nút trừ, số lượng và nút cộng trong ô số lượng.
            color: AppColors.resolve(
              context,
              // Hai vạch ngăn cách nút trừ, số lượng và nút cộng trong ô số lượng.
              CustomerCartColors.quantityDivider,
            ),
          ),
          SizedBox(
            width: 34,
            child: IconButton(
              key: ValueKey('cart-plus-${line.unitId}'),
              padding: EdgeInsets.zero,
              iconSize: 17,
              tooltip: 'Tăng số lượng',
              onPressed: busy || !line.available
                  ? null
                  : () => onChanged(line.quantity + 1),
              icon: Icon(
                Icons.add,
                // Icon tăng giảm số lượng.
                color: AppColors.resolve(
                  context,
                  // Icon tăng giảm số lượng.
                  CustomerCartColors.quantityIcon,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

// Đơn vị bán chỉ lấy từ Backend, không tự suy ra hệ số quy đổi.
/// Điều khiển chọn đơn vị bán cho dòng giỏ.
class _UnitSelector extends StatelessWidget {
  /// Khởi tạo _UnitSelector với các dữ liệu và phụ thuộc được truyền vào.
  const _UnitSelector({
    required this.line,
    required this.busy,
    required this.onSelected,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CartLine line;
  final bool busy;
  final ValueChanged<int> onSelected;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Điều khiển chọn đơn vị bán cho dòng giỏ.
  @override
  Widget build(BuildContext context) {
    final units = {
      for (final i in line.units)
        i['MaDonGia'] as int: i['DonViTinh'] as String,
      line.unitId: line.unit,
    };
    return Container(
      width: MediaQuery.textScalerOf(context).scale(12) > 18 ? 104 : 76,
      height: (MediaQuery.textScalerOf(context).scale(12) * 1.5)
          .clamp(36.0, double.infinity)
          .toDouble(),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        border: Border.all(
          // Viền ô số lượng và đơn vị.
          color: AppColors.resolve(context, CustomerCartColors.controlBorder),
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          key: ValueKey('cart-unit-${line.unitId}'),
          value: line.unitId,
          isExpanded: true,
          isDense: true,
          iconSize: 16,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            // Chữ đơn vị bán đang chọn.
            color: AppColors.resolve(context, CustomerCartColors.unitText),
            fontSize: 12,
          ),
          onChanged: busy || units.length < 2
              ? null
              : (id) {
                  if (id != null && id != line.unitId) onSelected(id);
                },
          items: units.entries
              .map(
                (i) => DropdownMenuItem(
                  value: i.key,
                  child: Text(
                    i.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

// Hai mức giá luôn cùng một hàng; giá gốc nhỏ hơn và gạch ngang.
/// Các dòng tiền hàng và ưu đãi của giỏ.
class _CartTotal extends StatelessWidget {
  /// Khởi tạo _CartTotal với các dữ liệu và phụ thuộc được truyền vào.
  const _CartTotal({required this.controller});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CustomerCartController controller;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Các dòng tiền hàng và ưu đãi của giỏ.
  @override
  Widget build(BuildContext context) {
    final summary = controller.summary;
    final label = Text(
      'Thành tiền',
      style: TextStyle(
        // Nhãn Thành tiền.
        color: AppColors.resolve(context, CustomerCartColors.totalLabel),
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
    final prices = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          if (!controller.loading &&
              controller.error == null &&
              summary?.total != null &&
              summary!.savings > BigInt.zero) ...[
            Text(
              formatVnd(summary.originalTotal),
              key: const ValueKey('cart-original-total'),
              semanticsLabel:
                  'Tổng giá gốc ${formatVnd(summary.originalTotal)}',
              style: TextStyle(
                // Tổng giá gốc gạch ngang, nhỏ hơn giá hiện tại, dưới dòng Thành tiền.
                color: AppColors.resolve(
                  context,
                  // Tổng giá gốc gạch ngang, nhỏ hơn giá hiện tại, dưới dòng Thành tiền.
                  CustomerCartColors.totalOriginalAmount,
                ),
                fontSize: 11,
                decoration: TextDecoration.lineThrough,
                // Tổng giá gốc gạch ngang, nhỏ hơn giá hiện tại, dưới dòng Thành tiền.
                decorationColor: AppColors.resolve(
                  context,
                  // Tổng giá gốc gạch ngang, nhỏ hơn giá hiện tại, dưới dòng Thành tiền.
                  CustomerCartColors.totalOriginalAmount,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            controller.loading
                ? 'Đang tính…'
                : summary?.total == null || controller.error != null
                ? 'Chưa tính được'
                : formatVnd(summary!.total!),
            key: const ValueKey('cart-total'),
            style: TextStyle(
              // Số tiền thanh toán dự kiến.
              color: AppColors.resolve(context, CustomerCartColors.totalAmount),
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
    if (MediaQuery.textScalerOf(context).scale(14) > 21) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          label,
          const SizedBox(height: 4),
          Align(alignment: Alignment.centerRight, child: prices),
        ],
      );
    }
    return Row(
      children: [
        label,
        const SizedBox(width: 12),
        Expanded(child: prices),
      ],
    );
  }
}

// Thanh cố định: thành tiền, tiết kiệm, xu sẽ nhận và Mua hàng; không đổi xu.
/// Tóm tắt tổng tiền và thao tác thanh toán của giỏ.
class _CartSummary extends StatelessWidget {
  /// Khởi tạo _CartSummary với các dữ liệu và phụ thuộc được truyền vào.
  const _CartSummary({required this.controller, required this.onCheckout});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CustomerCartController controller;
  final VoidCallback onCheckout;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Tóm tắt tổng tiền và thao tác thanh toán của giỏ.
  @override
  Widget build(BuildContext context) {
    final summary = controller.summary;
    return Container(
      key: const ValueKey('cart-summary'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        // Nền thanh tổng tiền cố định.
        color: AppColors.resolve(context, CustomerCartColors.summaryBackground),
        border: Border(
          top: BorderSide(
            // Viền phía trên thanh tổng tiền.
            color: AppColors.resolve(context, CustomerCartColors.summaryBorder),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CartTotal(controller: controller),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (summary?.total != null &&
                        summary!.savings > BigInt.zero)
                      Text.rich(
                        TextSpan(
                          text: 'Tiết kiệm được ',
                          children: [
                            TextSpan(
                              text: formatVnd(summary.savings),
                              style: TextStyle(
                                // Số tiền tiết kiệm được.
                                color: AppColors.resolve(
                                  context,
                                  // Số tiền tiết kiệm được.
                                  CustomerCartColors.savingAmount,
                                ),
                              ),
                            ),
                          ],
                        ),
                        style: TextStyle(
                          // Nhãn Tiết kiệm được.
                          color: AppColors.resolve(
                            context,
                            // Nhãn Tiết kiệm được.
                            CustomerCartColors.savingLabel,
                          ),
                          fontSize: 13,
                        ),
                      ),
                    if (summary?.total != null &&
                        summary!.savings > BigInt.zero)
                      const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _RewardCoin(),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            summary?.estimatedPoints == null ||
                                    controller.loading
                                ? 'Xu dự kiến: —'
                                : 'Dự kiến +${summary!.estimatedPoints} xu',
                            style: TextStyle(
                              // Số xu dự kiến được nhận.
                              color: AppColors.resolve(
                                context,
                                // Số xu dự kiến được nhận.
                                CustomerCartColors.earnedCoins,
                              ),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                FilledButton(
                  key: const ValueKey('cart-buy'),
                  onPressed: controller.canBuy ? onCheckout : null,
                  style: FilledButton.styleFrom(
                    // Nền nút Mua hàng.
                    backgroundColor: AppColors.resolve(
                      context,
                      // Nền nút Mua hàng.
                      CustomerCartColors.buyBackground,
                    ),
                    // Chữ nút Mua hàng.
                    foregroundColor: AppColors.resolve(
                      context,
                      // Chữ nút Mua hàng.
                      CustomerCartColors.buyText,
                    ),
                    minimumSize: const Size(130, 48),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Mua hàng'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Đồng xu Website: nền vàng, hai viền nâu và ký hiệu ₫ ở giữa.
/// Biểu tượng xu theo thiết kế đang dùng của ứng dụng.
class _RewardCoin extends StatelessWidget {
  /// Khởi tạo _RewardCoin với các dữ liệu và phụ thuộc được truyền vào.
  const _RewardCoin();
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Biểu tượng xu theo thiết kế đang dùng của ứng dụng.
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Xu',
    image: true,
    child: Container(
      width: 24,
      height: 24,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Nền vàng của đồng xu giống --AppColors.resolve(context, warning)-color trên Website.
        color: AppColors.resolve(context, CustomerCartColors.coinBackground),
        border: Border.all(
          // Viền và ký hiệu đồng xu giống --coin-edge trên Website.
          color: AppColors.resolve(context, CustomerCartColors.coinEdge),
          width: 1.4,
        ),
      ),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            // Viền và ký hiệu đồng xu giống --coin-edge trên Website.
            color: AppColors.resolve(context, CustomerCartColors.coinEdge),
            width: .8,
          ),
        ),
        child: Text(
          '₫',
          style: TextStyle(
            // Viền và ký hiệu đồng xu giống --coin-edge trên Website.
            color: AppColors.resolve(context, CustomerCartColors.coinEdge),
            fontSize: 13,
            fontWeight: FontWeight.w700,
            height: 1,
          ),
        ),
      ),
    ),
  );
}
