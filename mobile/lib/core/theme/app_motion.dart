// app_motion.dart — Thời lượng chuyển động và tùy chọn giảm hiệu ứng.
import 'package:flutter/widgets.dart';

// Giảm chuyển động theo cài đặt hệ thống, không thêm hiệu ứng trang trí.
/// Lớp AppMotion phục vụ thời lượng chuyển động và tùy chọn giảm hiệu ứng.
abstract final class AppMotion {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  static const fast = Duration(milliseconds: 200);
  static const normal = Duration(milliseconds: 300);

  /// duration: Chọn thời lượng hiệu ứng theo tùy chọn giảm chuyển động.
  static Duration duration(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : fast;
}
