import 'package:flutter/widgets.dart';

import '../../core/network/api_client.dart';

// Native tiếp tục dùng file_selector trong ProfileScreen.
class BrowserAvatarPicker extends StatelessWidget {
  const BrowserAvatarPicker({
    super.key,
    required this.disabled,
    required this.onSelected,
    required this.onError,
    required this.onBusy,
  });
  final bool disabled;
  final Future<void> Function(UploadImage) onSelected;
  final ValueChanged<String> onError;
  final ValueChanged<bool> onBusy;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
