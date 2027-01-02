// pharmacy_information_screen.dart — Các trang thông tin, hướng dẫn và chính sách nhà thuốc.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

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
    'Lan Yen Pharmacy · Quyền riêng tư và cách yêu cầu xóa tài khoản.',
    [
      (
        '1. Phạm vi và đơn vị phụ trách',
        'Lan Yen Pharmacy (Nhà thuốc Lan Yến) phát hành ứng dụng Android Lan Yến và vận hành website Lan Yến Pharmacy. Chính sách này áp dụng khi bạn duyệt sản phẩm, tạo tài khoản, đặt hàng, trao đổi với nhà thuốc hoặc dùng tài khoản được cấp để xử lý công việc. Bạn có thể đọc chính sách và gửi yêu cầu về dữ liệu mà không cần đăng nhập.',
      ),
      (
        '2. Tài khoản và xác thực',
        'Khi đăng nhập, hệ thống dùng số điện thoại, mã xác thực một lần (OTP), mã tài khoản và thông tin phiên để xác minh người dùng, hạn chế yêu cầu lặp và kiểm soát quyền truy cập. Họ tên giúp nhận diện bạn khi phục vụ. Ảnh đại diện là tùy chọn. Với nhân viên và quản lý, vai trò và trạng thái tài khoản quyết định nghiệp vụ được phép thực hiện.',
      ),
      (
        '3. Mua hàng và giao nhận',
        'Giỏ hàng, sản phẩm, đơn vị bán, số lượng, giá, ưu đãi, lịch sử điểm và đơn hàng giúp nhà thuốc tính tiền, chuẩn bị hàng, hỗ trợ mua lại và giải quyết sai lệch. Phương thức, mã và trạng thái giao dịch được dùng để đối soát thanh toán, hủy hoặc hoàn tiền khi đủ điều kiện.\n\nKhi giao hàng, nhà thuốc cần tên và số điện thoại người nhận, địa chỉ và ghi chú liên quan. Nếu đặt cho người khác, hãy bảo đảm bạn có quyền cung cấp thông tin của họ. Xóa địa chỉ đã lưu không thay đổi thông tin trên đơn đã lập.',
      ),
      (
        '4. Thông tin sức khỏe và tư vấn',
        'Tên thuốc, lịch sử mua, câu hỏi, ảnh và ghi chú có thể tiết lộ tình trạng sức khỏe của bạn hoặc người khác. Nhà thuốc dùng thông tin bạn gửi để tiếp nhận yêu cầu, hỗ trợ tư vấn và theo dõi cuộc trao đổi. Chỉ chia sẻ phần cần thiết với người phụ trách. Hãy che thông tin của người khác và các chi tiết không liên quan trên ảnh.\n\nKhi dùng trợ lý AI, hệ thống có thể gửi câu hỏi, một phần hội thoại gần đây và dữ liệu sản phẩm liên quan tới Groq để tạo câu trả lời. Nếu bạn nhập thông tin cá nhân hoặc sức khỏe, phần đó cũng có thể được gửi đi. Bạn có thể bỏ qua AI và trao đổi với nhân viên. Không gửi hồ sơ bệnh án, giấy tờ tùy thân, OTP hay thông tin ngân hàng cho AI.',
      ),
      (
        '5. Quyền Android và lưu trên thiết bị',
        'Ứng dụng dùng Internet để kết nối với hệ thống. Khi bạn chọn ảnh đại diện hoặc ảnh trò chuyện, ứng dụng nhận tệp bạn chọn qua trình chọn tệp của thiết bị. Bạn có thể bỏ qua thao tác này. Ứng dụng không yêu cầu quyền đọc danh bạ, SMS hoặc vị trí GPS để đặt hàng.\n\nỨng dụng dùng kho lưu trữ bảo mật của thiết bị cho thông tin xác thực. Website sử dụng cookie để duy trì phiên và bảo vệ thao tác. Giỏ khách có thể được lưu trước khi đăng nhập và đồng bộ khi bạn đăng nhập. Gỡ ứng dụng hoặc xóa dữ liệu trình duyệt không xóa tài khoản trên máy chủ.',
      ),
      (
        '6. Ai có thể nhận dữ liệu?',
        'Nhân viên được phân quyền xử lý đơn, tư vấn và hỗ trợ khách hàng. Người thực hiện giao hàng cần thông tin liên hệ và địa chỉ để giao đúng nơi. Nhà thuốc có thể cung cấp dữ liệu cho cơ quan có thẩm quyền khi có yêu cầu hợp pháp.\n\nKhi gửi OTP qua SMS, hệ thống chuyển số điện thoại và nội dung tin nhắn chứa mã xác thực tới TextBee, điện thoại Android liên kết của nhà thuốc và nhà mạng để chuyển tin đến bạn. Cloudinary lưu ảnh tải lên. Với thanh toán QR, SePay nhận mã khách hàng, mã đơn, mô tả giao dịch, số tiền, loại tiền và phương thức thanh toán. Danh mục địa giới do Province Open API cung cấp theo mã khu vực, không cần gửi tên, số điện thoại hoặc địa chỉ nhà cụ thể.\n\nDịch vụ lưu trữ máy chủ, cơ sở dữ liệu và các nhà cung cấp nêu trên, kể cả Groq khi dùng AI, có thể xử lý dữ liệu ở ngoài Việt Nam. Dịch vụ mạng có thể nhận địa chỉ IP và thông tin kỹ thuật khi thiết bị kết nối trực tiếp. Khi mở trang bên ngoài, chẳng hạn GitHub để tải APK, hãy xem chính sách của dịch vụ đó.',
      ),
      (
        '7. Thời gian lưu và bảo vệ dữ liệu',
        'Mã OTP có hiệu lực tối đa 5 phút. Mã truy cập ứng dụng có hiệu lực tối đa 15 phút mỗi lần cấp và có thể được làm mới trong phiên. Hệ thống kiểm tra quyền truy cập trên máy chủ. Khi sử dụng dịch vụ công khai, chỉ kết nối qua HTTPS và đăng xuất khỏi thiết bị dùng chung.\n\nHồ sơ và sổ địa chỉ phục vụ việc sử dụng tài khoản. Hội thoại và ảnh liên quan được lưu để tiếp tục hỗ trợ hoặc giải quyết phản ánh. Thời gian giữ đơn hàng, chứng từ và giao dịch phụ thuộc nghĩa vụ lưu trữ, đối soát và tranh chấp liên quan. Bạn có thể hỏi về thời hạn áp dụng cho từng hồ sơ qua email bên dưới.',
      ),
      (
        '8. Quyền và lựa chọn của bạn',
        'Trong Tài khoản, bạn có thể xem, sửa hồ sơ và quản lý địa chỉ. Để yêu cầu bản sao, đính chính, xóa dữ liệu cụ thể, hạn chế hoặc phản đối xử lý, rút lại sự đồng ý hoặc khiếu nại, hãy gửi email nêu rõ yêu cầu. Nhà thuốc có thể cần xác minh danh tính trước khi cung cấp hoặc thay đổi dữ liệu.\n\nBạn có thể duyệt danh mục mà không tạo tài khoản. Thiếu số điện thoại có thể khiến bạn không thể đăng nhập. Thiếu địa chỉ sẽ ảnh hưởng đến giao tận nơi. Nếu là cha mẹ hoặc người giám hộ và cho rằng trẻ đã chia sẻ thông tin không phù hợp, hãy liên hệ để yêu cầu kiểm tra và xử lý.',
      ),
      (
        '9. Yêu cầu xóa tài khoản và dữ liệu',
        'Gửi email đến vntrung981@gmail.com với tiêu đề “Xóa tài khoản Lan Yen Pharmacy”. Nêu số điện thoại đăng ký và yêu cầu xóa tài khoản cùng dữ liệu liên quan. Bạn có thể gửi từ bên ngoài ứng dụng, kể cả khi đã gỡ cài đặt. Không gửi OTP, mật khẩu hoặc ảnh giấy tờ trong thư đầu tiên.\n\nNhà thuốc cần xác minh chủ tài khoản và kiểm tra các đơn hàng hoặc khoản hoàn tiền đang xử lý. Hãy yêu cầu xác nhận kết quả qua email. Việc gửi thư không tự động xóa tài khoản.\n\nPhạm vi yêu cầu gồm hồ sơ, ảnh, địa chỉ, giỏ hàng, hội thoại và dữ liệu gắn với tài khoản. Sau khi tài khoản bị xóa, bạn không thể dùng tài khoản đó để truy cập lịch sử và điểm thưởng. Một số chứng từ, giao dịch và hồ sơ tranh chấp có thể phải giữ đến hết thời hạn bắt buộc hoặc khi giải quyết xong vụ việc.',
      ),
      (
        '10. Liên hệ và cập nhật',
        'Nếu nghi ngờ có truy cập trái phép, hãy báo ngay cho Lan Yen Pharmacy qua vntrung981@gmail.com, kèm thời điểm và mô tả sự việc. Chính sách cập nhật được công bố tại trang này với ngày sửa đổi để bạn đối chiếu.',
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
            document == PharmacyDocument.privacy
                ? 'Cập nhật ngày 02/01/2027 · Lan Yen Pharmacy'
                : 'Cập nhật ngày 29/11/2026 · Lan Yến Pharmacy',
            style: TextStyle(
              // Nội dung và ngày cập nhật.
              color: AppColors.resolve(context, PharmacyInformationColors.body),
              fontSize: 12,
            ),
          ),
          if (document == PharmacyDocument.privacy)
            OutlinedButton(
              onPressed: () async {
                final email = Uri(
                  scheme: 'mailto',
                  path: 'vntrung981@gmail.com',
                  query:
                      'subject=${Uri.encodeComponent("Xóa tài khoản Lan Yen Pharmacy")}',
                );
                try {
                  if (await launchUrl(email)) return;
                } on Exception {
                  // Hiển thị địa chỉ nếu thiết bị không mở được email.
                }
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Vui lòng gửi yêu cầu đến vntrung981@gmail.com',
                    ),
                  ),
                );
              },
              child: const Text('Yêu cầu xóa tài khoản qua email'),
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
