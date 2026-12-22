// pharmacy_information_screen.dart — Các trang thông tin, hướng dẫn và chính sách nhà thuốc.
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Các trang thông tin, hướng dẫn và chính sách nhà thuốc; giữ nguyên các slot và chú thích màu hiện có.
class PharmacyInformationColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  PharmacyInformationColors._();
  // Nền trang nội dung nhà thuốc.
  static const background = AppColors.background;
  // Nền và chữ của Appbar.
  static const header = AppColors.appBarBackground;
  // Chữ và nút quay lại trên Appbar.
  static const headerText = AppColors.appBarForeground;
  // Nền nội dung bài viết.
  static const surface = AppColors.surface;
  // Tiêu đề từng mục.
  static const title = AppColors.textPrimary;
  // Nội dung và ngày cập nhật.
  static const body = AppColors.textSecondary;
  // Biểu tượng đầu bài.
  static const icon = AppColors.primaryDark;
  // Nền biểu tượng đầu bài.
  static const iconBackground = AppColors.primaryLight;
  // Đường phân cách các mục.
  static const divider = AppColors.border;
}

/// Các giá trị trạng thái hoặc lựa chọn dùng cho các trang thông tin, hướng dẫn và chính sách nhà thuốc.
enum PharmacyDocument {
  shopping(
    'Hướng dẫn mua hàng',
    Icons.shopping_bag_outlined,
    'Mua sắm thuận tiện, kiểm tra thông tin trước khi xác nhận.',
    [
      (
        '1. Tìm và chọn sản phẩm',
        'Tìm theo tên hoặc duyệt danh mục. Mở chi tiết để xem thông tin sản phẩm, quy cách đóng gói, đơn vị bán và giá đang áp dụng. Chọn đúng đơn vị và số lượng phù hợp trước khi mua.',
      ),
      (
        '2. Sản phẩm cần tư vấn',
        'Với sản phẩm cần dược sĩ tư vấn, không tự suy luận giá hoặc cách sử dụng từ sản phẩm khác. Liên hệ nhà thuốc để được kiểm tra điều kiện cung cấp; thuốc kê đơn cần đơn thuốc hợp lệ. Thông tin trên ứng dụng không thay thế việc khám, chẩn đoán hoặc chỉ định điều trị.',
      ),
      (
        '3. Giỏ hàng và đăng nhập',
        'Bạn có thể chọn sản phẩm vào giỏ trước khi đăng nhập. Khi đăng nhập, giỏ khách được đồng bộ vào tài khoản; dữ liệu khách trên máy được xóa sau khi hệ thống xác nhận đồng bộ thành công. Nếu có lỗi, kiểm tra giỏ và thử lại theo hướng dẫn trên màn hình.',
      ),
      (
        '4. Kiểm tra và xác nhận đơn',
        'Tại trang Xác nhận đơn hàng, chọn giao tận nơi hoặc nhận trực tiếp tại nhà thuốc. Kiểm tra người nhận, số điện thoại, địa chỉ, ghi chú, danh sách sản phẩm và thông tin thanh toán. Giá, ưu đãi và điểm thưởng được tính theo kết quả hệ thống hiển thị tại thời điểm xác nhận.',
      ),
      (
        '5. Thanh toán',
        'Chọn thanh toán tiền mặt khi nhận hàng hoặc thanh toán QR theo các lựa chọn được cung cấp. Với QR, kiểm tra mã đơn và số tiền trên trang thanh toán SePay. Chỉ coi đơn đã thanh toán khi trạng thái được hệ thống xác nhận; tránh chuyển tiền lại khi kết quả đang được kiểm tra.',
      ),
      (
        '6. Theo dõi và nhận hàng',
        'Vào Tài khoản → Đơn của tôi để theo dõi trạng thái và xem chi tiết. Khi nhận hàng, đối chiếu tên sản phẩm, đơn vị, số lượng, bao bì và hạn dùng. Nếu thông tin không khớp hoặc sản phẩm có vấn đề, giữ lại bao bì, chứng từ và liên hệ nhà thuốc để được kiểm tra.',
      ),
      (
        '7. Hủy đơn, mua lại và hỗ trợ',
        'Nút Hủy đơn xuất hiện khi đơn còn đủ điều kiện. Với đơn đã thanh toán, liên hệ nhà thuốc để được hỗ trợ hoàn tiền. Mua lại cho phép chọn từng sản phẩm; giá, tồn kho và điều kiện cung cấp được kiểm tra lại. Đơn có sản phẩm cần tư vấn hoặc không đủ điều kiện mua sẽ được hướng dẫn yêu cầu tư vấn.',
      ),
    ],
  ),
  privacy(
    'Chính sách bảo mật',
    Icons.privacy_tip_outlined,
    'Thông tin rõ ràng về dữ liệu cá nhân khi sử dụng Lan Yến Pharmacy.',
    [
      (
        '1. Phạm vi áp dụng',
        'Chính sách này giải thích việc sử dụng dữ liệu cá nhân trong ứng dụng Lan Yến Pharmacy cho đăng nhập, mua hàng và quản lý tài khoản. Việc xử lý dữ liệu phải phù hợp với mục đích được thông báo và quy định pháp luật Việt Nam về bảo vệ dữ liệu cá nhân.',
      ),
      (
        '2. Dữ liệu được sử dụng',
        'Dữ liệu gồm số điện thoại đăng nhập, họ tên, ảnh đại diện do bạn chọn, địa chỉ nhận hàng, giỏ hàng, nội dung đơn, phương thức và trạng thái thanh toán, lịch sử điểm thưởng. Chỉ cung cấp thông tin cần thiết cho giao dịch; không gửi mã OTP, mật khẩu, thông tin thẻ hoặc tài khoản ngân hàng qua ảnh đại diện hay ghi chú đơn.',
      ),
      (
        '3. Mục đích xử lý',
        'Nhà thuốc sử dụng dữ liệu để xác thực tài khoản, lưu hồ sơ và địa chỉ, xử lý và theo dõi đơn, đối soát thanh toán, tính ưu đãi/điểm thưởng và giải quyết yêu cầu liên quan giao dịch. Không sử dụng dữ liệu cho mục đích khác khi chưa có căn cứ xử lý phù hợp hoặc sự đồng ý cần thiết.',
      ),
      (
        '4. Dịch vụ liên quan',
        'Ảnh bạn chọn được gửi qua Backend để kiểm tra và lưu trên Cloudinary khi lưu hồ sơ. Thanh toán QR được thực hiện qua SePay theo luồng thanh toán của đơn. Province Open API cung cấp danh mục tỉnh/phường/xã công khai; truy vấn danh mục không gửi token tài khoản, họ tên, số điện thoại hay địa chỉ cụ thể của bạn. Các nhà cung cấp có chính sách riêng cho phần dịch vụ do họ vận hành.',
      ),
      (
        '5. Lưu trữ và quyền truy cập',
        'Dữ liệu tài khoản và giao dịch được lưu tại hệ thống Backend. Giỏ khách có thể được giữ trên thiết bị trước khi đăng nhập. Quyền truy cập dữ liệu cá nhân được kiểm tra trên máy chủ; việc lưu giữ dữ liệu gắn với mục đích xử lý, nghĩa vụ giao dịch và thời hạn pháp luật yêu cầu. Các chứng từ thuộc nghĩa vụ lưu trữ được giữ trong thời hạn quy định ngay cả khi có yêu cầu xóa dữ liệu.',
      ),
      (
        '6. Quyền đối với dữ liệu',
        'Bạn có thể xem và sửa tên, ảnh đại diện, thêm/sửa/xóa địa chỉ trong Tài khoản. Với yêu cầu truy cập, cung cấp, chỉnh sửa, xóa, hạn chế hoặc phản đối xử lý, rút lại sự đồng ý hay phản ánh về dữ liệu, liên hệ trực tiếp nhà thuốc để xác minh và xử lý theo pháp luật. Một số yêu cầu có thể ảnh hưởng khả năng tiếp tục thực hiện đơn; dữ liệu phải lưu theo nghĩa vụ pháp lý được xử lý theo quy định tương ứng.',
      ),
      (
        '7. Bảo vệ tài khoản và cập nhật',
        'Không chia sẻ OTP; đăng xuất khi dùng thiết bị chung và kiểm tra thông tin trước khi xác nhận. Nếu nghi ngờ tài khoản bị sử dụng trái phép, liên hệ nhà thuốc sớm và chỉ cung cấp dữ liệu cần cho việc xác minh. Thay đổi chính sách được công bố tại trang này để bạn xem lại.',
      ),
    ],
  ),
  terms(
    'Điều khoản sử dụng',
    Icons.description_outlined,
    'Điều kiện sử dụng ứng dụng và thực hiện giao dịch tại Lan Yến Pharmacy.',
    [
      (
        '1. Phạm vi và tài khoản',
        'Ứng dụng hỗ trợ tra cứu sản phẩm, mua hàng và quản lý thông tin cá nhân. Cung cấp thông tin chính xác và sử dụng số điện thoại bạn có quyền kiểm soát. Giữ bí mật OTP, không cho mượn hoặc sử dụng tài khoản để thực hiện hành vi trái pháp luật, giả mạo hoặc truy cập dữ liệu của người khác.',
      ),
      (
        '2. Thông tin sản phẩm và tư vấn',
        'Đọc kỹ tên, quy cách đóng gói, đơn vị bán và hướng dẫn liên quan trước khi đặt. Nội dung sản phẩm mang tính cung cấp thông tin, không thay thế chỉ định của người hành nghề. Thuốc kê đơn và sản phẩm có điều kiện chỉ được cung cấp sau khi đáp ứng yêu cầu tư vấn, đơn thuốc và quy định áp dụng; yêu cầu mua không tự tạo quyền nhận sản phẩm khi chưa đủ điều kiện.',
      ),
      (
        '3. Giá, ưu đãi và điểm thưởng',
        'Số tiền thanh toán được hiển thị tại bước xác nhận theo báo giá của hệ thống. Ưu đãi có thể phụ thuộc sản phẩm, đơn vị, số lượng và thời điểm. Điểm thưởng sử dụng theo điều kiện hiển thị, không tự quy đổi thành tiền mặt. Khi mua lại, hệ thống kiểm tra và tính lại theo điều kiện hiện tại của sản phẩm.',
      ),
      (
        '4. Đặt hàng và thanh toán',
        'Kiểm tra thông tin trước khi xác nhận. Theo dõi mã đơn và trạng thái để biết tiến trình xử lý. Thanh toán QR phải theo thông tin của đúng đơn; không coi ảnh chụp chuyển khoản hoặc việc quay về ứng dụng là xác nhận thanh toán. Nếu giao dịch chưa rõ kết quả, kiểm tra trạng thái và liên hệ nhà thuốc trước khi thanh toán lại.',
      ),
      (
        '5. Giao nhận và kiểm tra',
        'Chọn hình thức nhận hàng và cung cấp địa chỉ, số điện thoại chính xác. Thông tin thời gian nhận được hiển thị theo khả năng xử lý của đơn; trường hợp phát sinh cần được nhà thuốc kiểm tra. Khi nhận, đối chiếu sản phẩm, số lượng, bao bì và hạn dùng; lưu chứng từ để hỗ trợ giải quyết sai lệch.',
      ),
      (
        '6. Hủy đơn, hoàn tiền và đổi trả',
        'Hủy đơn theo các thao tác được hệ thống cho phép tại trạng thái hiện tại. Đơn đã thanh toán cần liên hệ nhà thuốc để xác minh và hỗ trợ hoàn tiền. Yêu cầu đổi trả được xem xét theo tình trạng sản phẩm, chứng từ và quy định áp dụng; nhà thuốc thông báo điều kiện xử lý cụ thể sau khi tiếp nhận và đối chiếu yêu cầu, bảo đảm quyền lợi của người mua theo pháp luật.',
      ),
      (
        '7. Dữ liệu và trách nhiệm sử dụng',
        'Việc xử lý dữ liệu được trình bày trong Chính sách bảo mật. Không gửi nội dung giả mạo, trái pháp luật hoặc thông tin nhạy cảm không cần thiết; không can thiệp giá, tồn kho, quyền tài khoản hay hoạt động hệ thống. Khi gặp lỗi, giữ mã đơn và thông báo lỗi để nhà thuốc kiểm tra, không thử lặp thao tác thanh toán khi chưa rõ kết quả.',
      ),
      (
        '8. Hỗ trợ và thay đổi điều khoản',
        'Khi có thắc mắc hoặc tranh chấp, liên hệ trực tiếp nhà thuốc và cung cấp thông tin giao dịch cần thiết. Các bên đối chiếu dữ liệu, trao đổi để giải quyết; quyền của người tiêu dùng và quyền yêu cầu cơ quan có thẩm quyền giải quyết được bảo đảm theo pháp luật. Nội dung cập nhật được công bố tại trang này; thay đổi không loại trừ các quyền bắt buộc theo pháp luật.',
      ),
    ],
  );

  /// Khởi tạo PharmacyDocument với các dữ liệu và phụ thuộc được truyền vào.
  const PharmacyDocument(
    this.title,
    this.icon,
    this.description,
    this.sections,
  );
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String title, description;
  final IconData icon;
  final List<(String, String)> sections;
}

/// Thành phần PharmacyInformationScreen dùng cho các trang thông tin, hướng dẫn và chính sách nhà thuốc.
class PharmacyInformationScreen extends StatelessWidget {
  /// Khởi tạo PharmacyInformationScreen với các dữ liệu và phụ thuộc được truyền vào.
  const PharmacyInformationScreen({super.key, required this.document});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final PharmacyDocument document;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Các trang thông tin, hướng dẫn và chính sách nhà thuốc.
  @override
  Widget build(BuildContext context) => Scaffold(
    // Nền trang nội dung nhà thuốc.
    backgroundColor: AppColors.resolve(
      context,
      // Nền trang nội dung nhà thuốc.
      PharmacyInformationColors.background,
    ),
    appBar: AppBar(
      title: Text(document.title),
      // Nền và chữ của Appbar.
      backgroundColor: AppColors.resolveHeader(
        context,
        // Nền và chữ của Appbar.
        PharmacyInformationColors.header,
      ),
      // Chữ và nút quay lại trên Appbar.
      foregroundColor: AppColors.resolveHeader(
        context,
        // Chữ và nút quay lại trên Appbar.
        PharmacyInformationColors.headerText,
      ),
    ),
    body: SelectionArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                // Nền biểu tượng đầu bài.
                color: AppColors.resolve(
                  context,
                  // Nền biểu tượng đầu bài.
                  PharmacyInformationColors.iconBackground,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                document.icon,
                // Biểu tượng đầu bài.
                color: AppColors.resolve(
                  context,
                  // Biểu tượng đầu bài.
                  PharmacyInformationColors.icon,
                ),
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            document.description,
            style: TextStyle(
              // Tiêu đề từng mục.
              color: AppColors.resolve(
                context,
                // Tiêu đề từng mục.
                PharmacyInformationColors.title,
              ),
              fontSize: 18,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Cập nhật ngày 29/11/2026 · Lan Yến Pharmacy',
            style: TextStyle(
              // Nội dung và ngày cập nhật.
              color: AppColors.resolve(context, PharmacyInformationColors.body),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              // Nền nội dung bài viết.
              color: AppColors.resolve(
                context,
                // Nền nội dung bài viết.
                PharmacyInformationColors.surface,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (
                  var index = 0;
                  index < document.sections.length;
                  index++
                ) ...[
                  if (index > 0)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Divider(
                        height: 1,
                        // Đường phân cách các mục.
                        color: AppColors.resolve(
                          context,
                          // Đường phân cách các mục.
                          PharmacyInformationColors.divider,
                        ),
                      ),
                    ),
                  Semantics(
                    header: true,
                    child: Text(
                      document.sections[index].$1,
                      style: TextStyle(
                        // Tiêu đề từng mục.
                        color: AppColors.resolve(
                          context,
                          // Tiêu đề từng mục.
                          PharmacyInformationColors.title,
                        ),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    document.sections[index].$2,
                    style: TextStyle(
                      // Nội dung và ngày cập nhật.
                      color: AppColors.resolve(
                        context,
                        // Nội dung và ngày cập nhật.
                        PharmacyInformationColors.body,
                      ),
                      fontSize: 14,
                      height: 1.7,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
