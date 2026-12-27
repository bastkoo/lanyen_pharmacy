// customer_product_detail_screen.dart — Chi tiết thuốc, thông tin sử dụng và thao tác mua.
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/catalog.dart';
import 'customer_home_controller.dart';
import 'customer_components.dart';
import 'customer_product_widgets.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Chi tiết thuốc, thông tin sử dụng và thao tác mua; giữ nguyên các slot và chú thích màu hiện có.
class CustomerDetailColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  CustomerDetailColors._();
  // Nền toàn trang thông tin thuốc.
  static const background = AppColors.background;
  // Nền vùng chứa ảnh thuốc ở đầu trang.
  static const imageBackground = AppColors.surface;
  // Tên thuốc và tên các phần thông tin bên dưới.
  static const heading = AppColors.textPrimary;
  // Nhãn ở cột trái: Danh mục, Nhà sản xuất, Nước sản xuất...
  static const fieldLabel = AppColors.textSecondary;
  // Giá trị thông tin ở cột phải và nội dung cách dùng/chống chỉ định/bảo quản.
  static const fieldValue = AppColors.textPrimary;
  // Đường phân cách giữa từng dòng thông tin thuốc.
  static const divider = AppColors.border;
  // Biểu tượng mục lưu ý và điều kiện cần dược sĩ tư vấn.
  static const advice = AppColors.primaryDark;
  // Nền Appbar trang chi tiết.
  static const headerBackground = AppColors.appBarBackground;
  // Chữ Chi tiết sản phẩm trên Appbar.
  static const headerTitle = AppColors.appBarForeground;
  // Mũi tên quay lại trên Appbar.
  static const headerBackIcon = AppColors.appBarForeground;
  // Biểu tượng giỏ hàng góc trên bên phải.
  static const cartIcon = AppColors.appBarForeground;
  // Nền huy hiệu số sản phẩm của giỏ hàng.
  static const cartBadgeBackground = AppColors.error;
  // Số sản phẩm/dấu cảnh báo trong huy hiệu giỏ hàng.
  static const cartBadgeText = AppColors.surface;
  // Nền khối tên sản phẩm, giá và đơn vị tính.
  static const summaryBackground = AppColors.surface;
  // Nền khối các thuộc tính thuốc.
  static const factsBackground = AppColors.surface;
  // Nền các phần Mô tả, Cách dùng, Chống chỉ định và Bảo quản.
  static const informationBackground = AppColors.surface;
  // Nền thanh mua/nhắn tin cố định phía dưới.
  static const bottomBackground = AppColors.surface;
  // Đường phân cách phía trên thanh mua cố định.
  static const bottomBorder = AppColors.border;
  // Nền nút liên hệ hỗ trợ tròn bên phải nút mua.
  static const supportBackground = AppColors.primaryDark;
  // Biểu tượng tai nghe trên nút liên hệ hỗ trợ.
  static const supportIcon = AppColors.surface;
}

// Trang chi tiết độc lập trên Navigator; nhận đúng ngữ cảnh chương trình khi mở từ ưu đãi.
/// Thành phần CustomerProductDetailScreen dùng cho chi tiết thuốc, thông tin sử dụng và thao tác mua.
class CustomerProductDetailScreen extends StatefulWidget {
  /// Khởi tạo CustomerProductDetailScreen với các dữ liệu và phụ thuộc được truyền vào.
  const CustomerProductDetailScreen({
    super.key,
    required this.home,
    required this.productId,
    required this.onConsult,
    required this.onCart,
    this.promotionId,
    this.onProductConsult,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CustomerHomeController home;
  final int productId;
  final ValueChanged<CatalogProduct>? onProductConsult;
  final int? promotionId;
  final VoidCallback onConsult;
  final VoidCallback onCart;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<CustomerProductDetailScreen> createState() =>
      _CustomerProductDetailScreenState();
}

// Chỉ giữ request đọc chi tiết; HTTP/endpoint vẫn tập trung trong api.dart.
/// Trạng thái và vòng đời của widget CustomerProductDetailScreen.
class _CustomerProductDetailScreenState
    extends State<CustomerProductDetailScreen> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late Future<CatalogProduct> request;
  int? selectedUnitId;
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    request = _read();
  }

  /// _read: Đọc dữ liệu theo nguồn hoặc API của thành phần.
  Future<CatalogProduct> _read() => widget.home.api.product(
    widget.productId,
    promotionId: widget.promotionId,
  );
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Chi tiết thuốc, thông tin sử dụng và thao tác mua.
  @override
  Widget build(BuildContext context) => FutureBuilder<CatalogProduct>(
    future: request,
    builder: (context, snapshot) => Scaffold(
      // Nền toàn trang thông tin thuốc.
      backgroundColor: AppColors.resolve(
        context,
        // Nền toàn trang thông tin thuốc.
        CustomerDetailColors.background,
      ),
      appBar: AppBar(
        // Nền Appbar trang chi tiết.
        backgroundColor: AppColors.resolveHeader(
          context,
          // Nền Appbar trang chi tiết.
          CustomerDetailColors.headerBackground,
        ),
        iconTheme: IconThemeData(
          // Mũi tên quay lại trên Appbar.
          color: AppColors.resolveHeader(
            context,
            // Mũi tên quay lại trên Appbar.
            CustomerDetailColors.headerBackIcon,
          ),
        ),
        title: Text(
          'Chi tiết sản phẩm',
          style: TextStyle(
            // Chữ Chi tiết sản phẩm trên Appbar.
            color: AppColors.resolveHeader(
              context,
              // Chữ Chi tiết sản phẩm trên Appbar.
              CustomerDetailColors.headerTitle,
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _DetailCartAction(
              home: widget.home,
              onPressed: widget.onCart,
            ),
          ),
        ],
      ),
      bottomNavigationBar: snapshot.hasData
          ? _DetailBottomBar(
              home: widget.home,
              product: snapshot.data!,
              selectedUnitId: selectedUnitId,
              onConsult: () {
                if (widget.onProductConsult != null) {
                  widget.onProductConsult!(snapshot.data!);
                } else {
                  widget.onConsult();
                }
              },
            )
          : null,
      body: Builder(
        builder: (context) {
          if (snapshot.hasError) {
            return CustomerStatus(
              message: 'Chưa tải được thông tin sản phẩm.',
              onRetry: () => setState(() => request = _read()),
            );
          }
          final product = snapshot.data;
          if (product == null) return const CustomerStatus(loading: true);
          return _ProductDetailContent(
            product: product,
            home: widget.home,
            onConsult: () {
              if (widget.onProductConsult != null) {
                widget.onProductConsult!(snapshot.data!);
              } else {
                widget.onConsult();
              }
            },
            selectedUnitId: selectedUnitId,
            onUnitChanged: (id) => setState(() => selectedUnitId = id),
          );
        },
      ),
    ),
  );
}

// Giỏ hàng ở Appbar: đếm thuốc riêng biệt và cập nhật sau mỗi lần thêm.
/// Thành phần _DetailCartAction dùng cho chi tiết thuốc, thông tin sử dụng và thao tác mua.
class _DetailCartAction extends StatelessWidget {
  /// Khởi tạo _DetailCartAction với các dữ liệu và phụ thuộc được truyền vào.
  const _DetailCartAction({required this.home, required this.onPressed});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CustomerHomeController home;
  final VoidCallback onPressed;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Chi tiết thuốc, thông tin sử dụng và thao tác mua.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: home,
    builder: (context, _) {
      final failed = home.cartError != null;
      final count = home.cart?.productCount;
      return IconButton(
        key: const ValueKey('detail-cart'),
        tooltip: 'Giỏ hàng',
        onPressed: onPressed,
        icon: Semantics(
          label: failed
              ? 'Giỏ hàng chưa tải được'
              : 'Giỏ hàng, ${count ?? 0} sản phẩm',
          child: Badge(
            isLabelVisible: failed || (count ?? 0) > 0,
            // Nền huy hiệu số sản phẩm của giỏ hàng.
            backgroundColor: AppColors.resolve(
              context,
              // Nền huy hiệu số sản phẩm của giỏ hàng.
              CustomerDetailColors.cartBadgeBackground,
            ),
            // Số sản phẩm/dấu cảnh báo trong huy hiệu giỏ hàng.
            textColor: AppColors.resolve(
              context,
              // Số sản phẩm/dấu cảnh báo trong huy hiệu giỏ hàng.
              CustomerDetailColors.cartBadgeText,
            ),
            label: Text(failed ? '!' : '$count'),
            child: Icon(
              Icons.shopping_cart_outlined,
              // Biểu tượng giỏ hàng góc trên bên phải.
              color: AppColors.resolveHeader(
                context,
                // Biểu tượng giỏ hàng góc trên bên phải.
                CustomerDetailColors.cartIcon,
              ),
            ),
          ),
        ),
      );
    },
  );
}

// Thanh cố định luôn giữ nút mua/nhắn tin/hết hàng và nút hỗ trợ tròn trong vùng an toàn.
/// Thành phần _DetailBottomBar dùng cho chi tiết thuốc, thông tin sử dụng và thao tác mua.
class _DetailBottomBar extends StatelessWidget {
  /// Khởi tạo _DetailBottomBar với các dữ liệu và phụ thuộc được truyền vào.
  const _DetailBottomBar({
    required this.home,
    required this.product,
    required this.selectedUnitId,
    required this.onConsult,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CustomerHomeController home;
  final CatalogProduct product;
  final int? selectedUnitId;
  final VoidCallback onConsult;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Chi tiết thuốc, thông tin sử dụng và thao tác mua.
  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('detail-bottom-bar'),
    decoration: BoxDecoration(
      // Nền thanh mua/nhắn tin cố định phía dưới.
      color: AppColors.resolve(context, CustomerDetailColors.bottomBackground),
      border: Border(
        top: BorderSide(
          // Đường phân cách phía trên thanh mua cố định.
          color: AppColors.resolve(context, CustomerDetailColors.bottomBorder),
        ),
      ),
    ),
    child: SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 792),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: CustomerPurchaseControls(
                    home: home,
                    product: product,
                    onConsult: onConsult,
                    showDetails: false,
                    selectedUnitId: selectedUnitId,
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filled(
                  key: const ValueKey('detail-support'),
                  tooltip: 'Liên hệ hỗ trợ',
                  onPressed: onConsult,
                  style: IconButton.styleFrom(
                    // Nền nút liên hệ hỗ trợ tròn bên phải nút mua.
                    backgroundColor: AppColors.resolve(
                      context,
                      // Nền nút liên hệ hỗ trợ tròn bên phải nút mua.
                      CustomerDetailColors.supportBackground,
                    ),
                    // Biểu tượng tai nghe trên nút liên hệ hỗ trợ.
                    foregroundColor: AppColors.resolve(
                      context,
                      // Biểu tượng tai nghe trên nút liên hệ hỗ trợ.
                      CustomerDetailColors.supportIcon,
                    ),
                    minimumSize: const Size(52, 52),
                    shape: const CircleBorder(),
                  ),
                  icon: const Icon(Icons.support_agent),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

// Toàn bộ phần có thể cuộn: ảnh, tên, giá/đơn vị và dữ liệu đầy đủ từ Backend.
/// Thành phần _ProductDetailContent dùng cho chi tiết thuốc, thông tin sử dụng và thao tác mua.
class _ProductDetailContent extends StatelessWidget {
  /// Khởi tạo _ProductDetailContent với các dữ liệu và phụ thuộc được truyền vào.
  const _ProductDetailContent({
    required this.product,
    required this.home,
    required this.onConsult,
    required this.selectedUnitId,
    required this.onUnitChanged,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CatalogProduct product;
  final CustomerHomeController home;
  final VoidCallback onConsult;
  final int? selectedUnitId;
  final ValueChanged<int> onUnitChanged;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Chi tiết thuốc, thông tin sử dụng và thao tác mua.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: home,
    builder: (context, _) => SingleChildScrollView(
      key: const ValueKey('product-detail-scroll'),
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ColoredBox(
                  // Nền vùng chứa ảnh thuốc ở đầu trang.
                  color: AppColors.resolve(
                    context,
                    // Nền vùng chứa ảnh thuốc ở đầu trang.
                    CustomerDetailColors.imageBackground,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 340),
                        child: CustomerProductImage(
                          product: product,
                          showOffer: product.prices.any(
                            (unit) => unit.quota > 0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  // Nền khối tên sản phẩm, giá và đơn vị tính.
                  color: AppColors.resolve(
                    context,
                    // Nền khối tên sản phẩm, giá và đơn vị tính.
                    CustomerDetailColors.summaryBackground,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CustomerHeading(
                      product.displayName,
                      // Tên thuốc và tên các phần thông tin bên dưới.
                      color: AppColors.resolve(
                        context,
                        // Tên thuốc và tên các phần thông tin bên dưới.
                        CustomerDetailColors.heading,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomerPurchaseControls(
                      home: home,
                      product: product,
                      onConsult: onConsult,
                      showEmptyQuota: false,
                      showAction: false,
                      selectedUnitId: selectedUnitId,
                      onUnitChanged: onUnitChanged,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  // Nền khối các thuộc tính thuốc.
                  color: AppColors.resolve(
                    context,
                    // Nền khối các thuộc tính thuốc.
                    CustomerDetailColors.factsBackground,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CustomerHeading(
                      'Thông tin sản phẩm',
                      // Tên thuốc và tên các phần thông tin bên dưới.
                      color: AppColors.resolve(
                        context,
                        // Tên thuốc và tên các phần thông tin bên dưới.
                        CustomerDetailColors.heading,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _ProductFacts(product: product),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _InformationSection(title: 'Mô tả', content: product.description),
              _InformationSection(title: 'Cách dùng', content: product.usage),
              _InformationSection(
                title: 'Chống chỉ định',
                content: product.contraindications,
              ),
              _InformationSection(title: 'Bảo quản', content: product.storage),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    ),
  );
}

// Các thuộc tính của thuốc; dữ liệu thiếu được ghi rõ, không tự suy ra từ tên thuốc.
/// Các thông tin sử dụng và đặc điểm của thuốc.
class _ProductFacts extends StatelessWidget {
  /// Khởi tạo _ProductFacts với các dữ liệu và phụ thuộc được truyền vào.
  const _ProductFacts({required this.product});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final CatalogProduct product;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Các thông tin sử dụng và đặc điểm của thuốc.
  @override
  Widget build(BuildContext context) => Column(
    children: [
      ...<(String, String)>[
        ('Danh mục', product.categoryName),
        ('Quy cách đóng gói', product.packaging),
        ('Loại kê đơn', product.prescription ? 'Thuốc kê đơn' : 'Không kê đơn'),
        ('Cần dược sĩ tư vấn?', product.consultation ? 'Có' : 'Không'),
        ('Dạng bào chế', product.dosageForm),
        ('Nhà sản xuất', product.manufacturer),
        ('Nước sản xuất', product.origin),
        ('Số đăng ký', product.registrationNumber),
        ('Mã dược', product.drugCode),
        ('Mã vạch', product.barcode),
      ].map((entry) => _FactRow(label: entry.$1, value: entry.$2)),
    ],
  );
}

// Một dòng nhãn/giá trị, chuyển xuống dòng trên màn nhỏ hoặc khi phóng lớn chữ.
/// Một dòng nhãn và nội dung thông tin thuốc.
class _FactRow extends StatelessWidget {
  /// Khởi tạo _FactRow với các dữ liệu và phụ thuộc được truyền vào.
  const _FactRow({required this.label, required this.value});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String label, value;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Một dòng nhãn và nội dung thông tin thuốc.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final labelWidget = Text(
              label,
              style: TextStyle(
                // Nhãn ở cột trái: Danh mục, Nhà sản xuất, Nước sản xuất...
                color: AppColors.resolve(
                  context,
                  // Nhãn ở cột trái: Danh mục, Nhà sản xuất, Nước sản xuất...
                  CustomerDetailColors.fieldLabel,
                ),
                fontSize: 14,
              ),
            );
            final valueWidget = SelectableText(
              value.isEmpty ? 'Chưa cập nhật' : value,
              style: TextStyle(
                // Giá trị thông tin ở cột phải và nội dung cách dùng/chống chỉ định/bảo quản.
                color: AppColors.resolve(
                  context,
                  // Giá trị thông tin ở cột phải và nội dung cách dùng/chống chỉ định/bảo quản.
                  CustomerDetailColors.fieldValue,
                ),
              ),
            );
            if (constraints.maxWidth < 300 ||
                MediaQuery.textScalerOf(context).scale(16) > 20) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [labelWidget, const SizedBox(height: 4), valueWidget],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: constraints.maxWidth * .38, child: labelWidget),
                const SizedBox(width: 12),
                Expanded(child: valueWidget),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        Divider(
          // Đường phân cách giữa từng dòng thông tin thuốc.
          color: AppColors.resolve(context, CustomerDetailColors.divider),
          height: 1,
        ),
      ],
    ),
  );
}

// Nội dung dài luôn hiển thị và cuộn được, không giấu chống chỉ định sau nút mở rộng.
/// Khung thông tin bổ sung về sản phẩm.
class _InformationSection extends StatelessWidget {
  /// Khởi tạo _InformationSection với các dữ liệu và phụ thuộc được truyền vào.
  const _InformationSection({required this.title, required this.content});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String title, content;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Khung thông tin bổ sung về sản phẩm.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        // Nền các phần Mô tả, Cách dùng, Chống chỉ định và Bảo quản.
        color: AppColors.resolve(
          context,
          // Nền các phần Mô tả, Cách dùng, Chống chỉ định và Bảo quản.
          CustomerDetailColors.informationBackground,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomerHeading(
            title,
            // Tên thuốc và tên các phần thông tin bên dưới.
            color: AppColors.resolve(context, CustomerDetailColors.heading),
          ),
          const SizedBox(height: 8),
          SelectableText(
            content.isEmpty ? 'Chưa cập nhật' : content,
            style: TextStyle(
              // Giá trị thông tin ở cột phải và nội dung cách dùng/chống chỉ định/bảo quản.
              color: AppColors.resolve(
                context,
                // Giá trị thông tin ở cột phải và nội dung cách dùng/chống chỉ định/bảo quản.
                CustomerDetailColors.fieldValue,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
