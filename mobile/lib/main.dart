// main.dart — Điểm chạy Flutter: khởi tạo binding và mở PharmacyApp.
import 'package:flutter/material.dart';

import 'app/app.dart';

// Khởi chạy ứng dụng và khôi phục phiên JWT khi mở.
/// main: Khởi tạo Flutter binding và chạy ứng dụng gốc.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PharmacyApp());
}
