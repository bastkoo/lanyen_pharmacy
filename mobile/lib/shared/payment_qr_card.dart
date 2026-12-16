// payment_qr_card.dart — Hiển thị mã QR chuyển khoản trong ứng dụng, tải ảnh QR và kiểm tra xác nhận từ Backend.
import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_colors.dart';
import '../models/catalog.dart';
import '../models/checkout.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của thẻ thanh toán QR trong ứng dụng; dùng chung token của app.
class PaymentQrColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  PaymentQrColors._();
  // Nền thẻ hiển thị QR thanh toán.
  static const surface = AppColors.surface;
  // Viền thẻ và khung ảnh QR.
  static const border = AppColors.border;
  // Tiêu đề và giá trị thông tin chuyển khoản.
  static const title = AppColors.textPrimary;
  // Nhãn phụ và hướng dẫn chuyển khoản.
  static const caption = AppColors.textSecondary;
  // Số tiền và nút xác nhận chính.
  static const primary = AppColors.primaryDark;
  // Chữ trên nút xác nhận chính.
  static const onPrimary = AppColors.surface;
  // Nền khung trắng để quét mã QR chính xác cả trong chế độ tối.
  static const qrCanvas = Colors.white;
  // Màu thông báo lỗi tải ảnh QR.
  static const error = AppColors.error;
}

/// Thẻ hiển thị mã QR chuyển khoản ngay trong ứng dụng kèm nút tải xuống và xác nhận đã chuyển khoản.
class PaymentQrCard extends StatefulWidget {
  /// Khởi tạo PaymentQrCard với dữ liệu thanh toán, thao tác kiểm tra trạng thái và liên kết dự phòng.
  const PaymentQrCard({
    super.key,
    required this.orderId,
    required this.payment,
    required this.preparing,
    required this.checking,
    required this.onConfirmTransfer,
    this.onReload,
    this.onOpenFallback,
  });

  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String orderId;
  final MobilePaymentInfo? payment;
  final bool preparing, checking;
  final Future<void> Function() onConfirmTransfer;
  final VoidCallback? onReload;
  final Future<void> Function(Uri uri)? onOpenFallback;

  /// createState: Tạo State quản lý trạng thái tải xuống ảnh QR.
  @override
  State<PaymentQrCard> createState() => _PaymentQrCardState();
}

/// Trạng thái tải ảnh QR về thiết bị của PaymentQrCard.
class _PaymentQrCardState extends State<PaymentQrCard> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  bool downloading = false;

  /// _downloadQr: Tải ảnh mã QR dưới dạng PNG về máy hoặc mở trình duyệt tải xuống.
  Future<void> _downloadQr(PaymentQrInfo qr) async {
    if (downloading) return;
    setState(() => downloading = true);
    final messenger = ScaffoldMessenger.of(context);
    final fileName = 'qr-don-${widget.orderId}.png';
    try {
      final response =
          await Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 15),
            ),
          ).get<List<int>>(
            qr.qrUrl,
            options: Options(responseType: ResponseType.bytes),
          );
      final bytes = Uint8List.fromList(response.data ?? const <int>[]);
      if (bytes.isEmpty) throw Exception('EMPTY_QR');
      if (kIsWeb) {
        final file = XFile.fromData(
          bytes,
          mimeType: 'image/png',
          name: fileName,
        );
        await file.saveTo(fileName);
        if (mounted) {
          messenger.showSnackBar(
            const SnackBar(content: Text('Đã tải mã QR về thiết bị.')),
          );
        }
        return;
      }
      final location = await getSaveLocation(
        suggestedName: fileName,
        acceptedTypeGroups: const [
          XTypeGroup(label: 'Hình ảnh PNG', extensions: ['png']),
        ],
      );
      if (location == null) {
        if (mounted) {
          messenger.showSnackBar(
            const SnackBar(content: Text('Đã hủy lưu mã QR.')),
          );
        }
        return;
      }
      final file = XFile.fromData(bytes, mimeType: 'image/png', name: fileName);
      await file.saveTo(location.path);
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Đã lưu mã QR thành công.')),
        );
      }
    } catch (_) {
      final opened = await launchUrl(
        Uri.parse(qr.qrUrl),
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              opened
                  ? 'Đã mở ảnh mã QR để lưu về máy.'
                  : 'Chưa tải được mã QR. Vui lòng thử lại.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => downloading = false);
    }
  }

  /// _copyText: Sao chép thông tin chuyển khoản vào bộ nhớ tạm.
  Future<void> _copyText(String label, String value) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) {
      messenger.showSnackBar(SnackBar(content: Text('Đã sao chép $label.')));
    }
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng thẻ QR chuyển khoản, thông tin tài khoản, nút tải QR và nút xác nhận.
  @override
  Widget build(BuildContext context) {
    final payment = widget.payment;
    final qr = payment?.qr;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.resolve(context, PaymentQrColors.surface),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.resolve(context, PaymentQrColors.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.qr_code_2_rounded,
                color: AppColors.resolve(context, PaymentQrColors.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Thanh toán chuyển khoản QR',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.resolve(context, PaymentQrColors.title),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            qr != null
                ? 'Quét mã QR hoặc tải ảnh về ứng dụng ngân hàng để chuyển đúng nội dung và số tiền.'
                : 'Mở trang thanh toán SePay để lấy mã QR, sau đó bấm Xác nhận đã chuyển khoản.',
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: AppColors.resolve(context, PaymentQrColors.caption),
            ),
          ),
          const SizedBox(height: 16),
          if (widget.preparing)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (qr != null) ...[
            Center(
              child: Container(
                width: 220,
                height: 220,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: PaymentQrColors.qrCanvas,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.resolve(context, PaymentQrColors.border),
                  ),
                ),
                child: Image.network(
                  qr.qrUrl,
                  key: const ValueKey('payment-qr-image'),
                  fit: BoxFit.contain,
                  semanticLabel: 'Mã QR chuyển khoản đơn ${widget.orderId}',
                  loadingBuilder: (context, child, progress) => progress == null
                      ? child
                      : const Center(child: CircularProgressIndicator()),
                  errorBuilder: (_, _, _) => Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.broken_image_outlined,
                        color: AppColors.resolve(
                          context,
                          PaymentQrColors.error,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Chưa tải được ảnh QR',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.resolve(
                            context,
                            PaymentQrColors.caption,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _QrDetailRow(label: 'Ngân hàng', value: qr.bank),
            _QrDetailRow(
              label: 'Số tài khoản',
              value: qr.account,
              onCopy: () => _copyText('số tài khoản', qr.account),
            ),
            if (qr.holder.isNotEmpty)
              _QrDetailRow(label: 'Chủ tài khoản', value: qr.holder),
            _QrDetailRow(label: 'Số tiền', value: formatVnd(qr.amount)),
            _QrDetailRow(
              label: 'Nội dung CK',
              value: qr.content,
              onCopy: () => _copyText('nội dung chuyển khoản', qr.content),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              key: const ValueKey('order-download-qr'),
              onPressed: downloading ? null : () => _downloadQr(qr),
              icon: const Icon(Icons.download_rounded),
              label: Text(downloading ? 'Đang tải mã QR…' : 'Tải xuống mã QR'),
            ),
          ] else if (payment != null && widget.onOpenFallback != null) ...[
            FilledButton.icon(
              key: const ValueKey('order-open-payment'),
              onPressed: () => widget.onOpenFallback!(payment.uri),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.resolve(
                  context,
                  PaymentQrColors.primary,
                ),
                foregroundColor: AppColors.resolve(
                  context,
                  PaymentQrColors.onPrimary,
                ),
              ),
              icon: const Icon(Icons.qr_code_rounded),
              label: const Text('Mở trang thanh toán QR'),
            ),
          ] else if (widget.onReload != null) ...[
            OutlinedButton.icon(
              onPressed: widget.onReload,
              icon: const Icon(Icons.refresh),
              label: const Text('Tải lại mã QR thanh toán'),
            ),
          ],
          const SizedBox(height: 10),
          FilledButton.icon(
            key: const ValueKey('order-confirm-transfer'),
            onPressed: widget.checking ? null : widget.onConfirmTransfer,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.resolve(
                context,
                PaymentQrColors.primary,
              ),
              foregroundColor: AppColors.resolve(
                context,
                PaymentQrColors.onPrimary,
              ),
            ),
            icon: const Icon(Icons.verified_outlined),
            label: Text(
              widget.checking
                  ? 'Đang kiểm tra thanh toán…'
                  : 'Xác nhận đã chuyển khoản',
            ),
          ),
        ],
      ),
    );
  }
}

/// Dòng thông tin chuyển khoản kèm nút sao chép tùy chọn.
class _QrDetailRow extends StatelessWidget {
  /// Khởi tạo _QrDetailRow với nhãn, giá trị và thao tác sao chép.
  const _QrDetailRow({required this.label, required this.value, this.onCopy});

  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String label, value;
  final VoidCallback? onCopy;

  // ==================== GIAO DIỆN ====================
  /// build: Dựng một dòng thông tin tài khoản hoặc nội dung chuyển khoản.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.resolve(context, PaymentQrColors.caption),
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.resolve(context, PaymentQrColors.title),
            ),
          ),
        ),
        if (onCopy != null) ...[
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Sao chép $label',
            visualDensity: VisualDensity.compact,
            onPressed: onCopy,
            icon: Icon(
              Icons.copy_outlined,
              size: 18,
              color: AppColors.resolve(context, PaymentQrColors.primary),
            ),
          ),
        ],
      ],
    ),
  );
}
