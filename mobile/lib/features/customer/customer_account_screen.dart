// customer_account_screen.dart — Điểm vào trang tài khoản từ khu vực khách hàng.
import 'package:flutter/material.dart';

import '../auth/auth_controller.dart';
import '../account/account_screen.dart';

/// Thành phần CustomerAccountScreen dùng cho điểm vào trang tài khoản từ khu vực khách hàng.
class CustomerAccountScreen extends StatelessWidget {
  /// Khởi tạo CustomerAccountScreen với các dữ liệu và phụ thuộc được truyền vào.
  const CustomerAccountScreen({
    super.key,
    required this.controller,
    this.onOrders,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController controller;
  final ValueChanged<String>? onOrders;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Điểm vào trang tài khoản từ khu vực khách hàng.
  @override
  Widget build(BuildContext context) => controller.user == null
      ? const SizedBox.shrink()
      : AccountScreen(auth: controller, onOrders: onOrders);
}
