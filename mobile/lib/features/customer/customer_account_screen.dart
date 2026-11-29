import 'package:flutter/material.dart';

import '../auth/auth_controller.dart';
import '../account/account_screen.dart';

class CustomerAccountScreen extends StatelessWidget {
  const CustomerAccountScreen({
    super.key,
    required this.controller,
    this.onOrders,
  });
  final AuthController controller;
  final ValueChanged<String>? onOrders;
  @override
  Widget build(BuildContext context) => controller.user == null
      ? const SizedBox.shrink()
      : AccountScreen(auth: controller, onOrders: onOrders);
}
