// chat_screen.dart — Giao diện tư vấn AI hoặc dược sĩ, tin chữ, ảnh và đề xuất thuốc.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/api.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../models/catalog.dart';
import '../../models/chat.dart';
import '../account/profile_screen.dart' show pickAccountImage;
import '../auth/auth_controller.dart';
import 'chat_controller.dart';
import 'chat_product_picker.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Giao diện tư vấn AI hoặc dược sĩ, tin chữ, ảnh và đề xuất thuốc; giữ nguyên các slot và chú thích màu hiện có.
class ChatColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  ChatColors._();
  // Nền màn hội thoại và ảnh dự phòng.
  static const background = AppColors.background;
  // Nền tin nhắn nhận và thanh nhập.
  static const surface = AppColors.surface;
  // Nền tin nhắn của người đang đăng nhập.
  static const outgoing = AppColors.primaryLight;
  // Chữ nội dung tin nhắn.
  static const text = AppColors.textPrimary;
  // Thời gian, nhãn người gửi và hướng dẫn.
  static const secondary = AppColors.textSecondary;
  // Biểu tượng tư vấn, đường dẫn và giá.
  static const accent = AppColors.primaryDark;
  // Viền thẻ sản phẩm và thanh nhập.
  static const border = AppColors.border;
  // Lỗi gửi và tải tin nhắn.
  static const error = AppColors.error;
  // Nền thông báo lỗi.
  static const errorBackground = AppColors.errorBackground;
  // Nền nút gửi và tiếp nhận.
  static const sendBackground = AppColors.primaryDark;
  // Biểu tượng trên nút gửi.
  static const sendForeground = AppColors.surface;
  // Nền thanh tiêu đề.
  static const header = AppColors.appBarBackground;
  // Tiêu đề và nút trên thanh tiêu đề.
  static const headerText = AppColors.appBarForeground;
}

/// Thành phần ChatScreen dùng cho giao diện tư vấn AI hoặc dược sĩ, tin chữ, ảnh và đề xuất thuốc.
class ChatScreen extends StatefulWidget {
  /// Khởi tạo ChatScreen với các dữ liệu và phụ thuộc được truyền vào.
  const ChatScreen({
    super.key,
    required this.auth,
    this.employee = false,
    this.initial,
    this.initialAi = false,
    this.onProduct,
    this.onBuyOffer,
    this.onCartChanged,
    this.initialText,
    this.initialProduct,
    this.onProductConsultation,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;
  final bool employee, initialAi;
  final ChatThread? initial;
  final Future<void> Function(int)? onProduct;
  final Future<void> Function(String)? onBuyOffer;
  final Future<void> Function()? onCartChanged;
  final String? initialText;
  final CatalogProduct? initialProduct;
  final Future<String?> Function(int)? onProductConsultation;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

/// Trạng thái và vòng đời của widget ChatScreen.
class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final controller = ChatController(
    widget.auth,
    employee: widget.employee,
    initial: widget.initial,
    ai:
        widget.initialText == null &&
        widget.initialProduct == null &&
        widget.initialAi,
  );
  final draft = TextEditingController();
  final scroll = ScrollController();
  Timer? timer;
  bool foreground = true, picking = false;
  String? offerBusy;
  String? notice;
  final drafts = <bool, String>{};
  final uncertainOffers = <String>{};
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    initialize();
    timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (foreground &&
          (ModalRoute.of(context)?.isCurrent ?? true) &&
          !picking &&
          !controller.busy) {
        controller.load();
      }
    });
  }

  /// initialize: Chuẩn bị dữ liệu và liên kết các thành phần khi bắt đầu chức năng.
  Future<void> initialize() async {
    await controller.load();
    if (!mounted || widget.employee) return;
    if (widget.initialProduct != null) {
      await consultProduct(widget.initialProduct!);
    } else if (widget.initialText != null) {
      await consult(widget.initialText!);
    }
  }

  /// consultProduct: Gửi thẻ sản phẩm cần tư vấn trực tiếp đến kênh dược sĩ.
  Future<void> consultProduct(CatalogProduct product) async {
    if (!mounted || !controller.active) return;
    if (controller.busy || controller.pending != null) {
      controller.showError(
        'Hãy hoàn tất yêu cầu đang gửi trước khi gửi câu hỏi tư vấn mới.',
      );
      return;
    }
    if (controller.ai) {
      drafts[true] = draft.text;
      await controller.switchChannel();
    }
    if (!mounted || !controller.canSend) return;
    final unit = product.displayPrice;
    if (unit == null) {
      await consult('Tôi cần tư vấn thuốc ${product.displayName}.');
      return;
    }
    final ok = await controller.send({
      'kind': 'product',
      'text': 'Tôi cần tư vấn sản phẩm này',
      'items': [
        {'MaThuoc': product.id, 'MaDonGia': unit.id, 'SoLuong': 1},
      ],
    });
    if (!mounted || !ok) return;
    latest();
  }

  /// consult: Mở kênh tư vấn phù hợp với yêu cầu hiện tại.
  Future<void> consult(String text) async {
    if (!mounted || !controller.active) return;
    if (controller.busy || controller.pending != null) {
      controller.showError(
        'Hãy hoàn tất yêu cầu đang gửi trước khi gửi câu hỏi tư vấn mới.',
      );
      return;
    }
    if (controller.ai) {
      drafts[true] = draft.text;
      await controller.switchChannel();
    }
    if (!mounted || !controller.canSend) return;
    draft.text = text;
    await send();
  }

  /// openProduct: Mở chi tiết thuốc được chọn từ hội thoại.
  Future<void> openProduct(int id) async {
    if (widget.onProductConsultation == null) {
      await widget.onProduct?.call(id);
      return;
    }
    final text = await widget.onProductConsultation!(id);
    if (mounted && text != null) await consult(text);
  }

  /// didChangeAppLifecycleState: Xử lý đổi vòng đời ứng dụng để dừng hoặc làm mới dữ liệu phù hợp.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (foreground && (ModalRoute.of(context)?.isCurrent ?? true)) {
      controller.load();
    }
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    draft.dispose();
    scroll.dispose();
    super.dispose();
  }

  /// latest: Đưa danh sách tin nhắn về vị trí mới nhất.
  void latest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) {
        scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// send: Gửi dữ liệu theo giao thức và trạng thái của chức năng hiện tại.
  Future<void> send() async {
    final text = draft.text.trim();
    if (controller.pending == null && text.isEmpty) return;
    final sent = await controller.send(
      controller.ai ? {'text': text} : {'kind': 'text', 'text': text},
    );
    if (!mounted) return;
    if (sent) {
      draft.clear();
      latest();
      await controller.load();
    }
  }

  /// image: Chọn và gửi ảnh vào hội thoại.
  Future<void> image() async {
    if (picking || controller.busy || controller.pending != null) return;
    setState(() => picking = true);
    try {
      final file = await pickAccountImage(label: 'Ảnh tư vấn');
      if (!mounted || file == null || !controller.active) return;
      final approved = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Gửi ảnh cho cuộc trò chuyện?'),
          content: SizedBox(
            width: 300,
            height: 280,
            child: Image.memory(
              file.bytes,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  const Text('Không xem trước được ảnh đã chọn.'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Quay lại'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Gửi ảnh'),
            ),
          ],
        ),
      );
      if (approved == true && mounted && controller.active) {
        if (await controller.sendImage(file)) {
          latest();
          await controller.load();
        }
      }
    } on FormatException catch (error) {
      controller.showError(error.message);
    } on Exception {
      controller.showError('Chưa mở được ảnh. Vui lòng chọn lại.');
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  /// products: Mở danh sách thuốc hoặc dựng vùng chọn thuốc của chức năng.
  Future<void> products({String initialSearch = ''}) async {
    if (picking ||
        controller.busy ||
        !controller.canSend ||
        controller.pending != null) {
      return;
    }
    setState(() => picking = true);
    final values = await showModalBottomSheet<List<Map<String, dynamic>>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ChatProductPicker(
        api: CatalogApi(widget.auth.api.client),
        initialSearch: initialSearch,
      ),
    );
    if (!mounted) return;
    setState(() => picking = false);
    if (values != null && controller.active) {
      if (await controller.send({'kind': 'offer', 'items': values})) {
        latest();
        await controller.load();
      }
    }
  }

  /// finish: Yêu cầu kết thúc hội thoại sau khi nhân viên xác nhận.
  Future<void> finish() async {
    if (controller.busy || controller.pending != null) return;
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kết thúc tư vấn?'),
        content: const Text(
          'Cuộc trò chuyện sẽ được lưu. Khách có thể gửi tin để bắt đầu lượt tư vấn mới.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kết thúc'),
          ),
        ],
      ),
    );
    if (!mounted || approved != true) return;
    if (await controller.claim(finish: true) && mounted) Navigator.pop(context);
  }

  /// offer: Thực hiện thao tác với đề xuất thuốc trong hội thoại.
  Future<void> offer(ChatMessage message, {required bool buy}) async {
    if (offerBusy != null ||
        uncertainOffers.contains(message.id) ||
        !controller.active) {
      return;
    }
    setState(() => offerBusy = message.id);
    try {
      if (buy) {
        await widget.onBuyOffer?.call(message.id);
      } else {
        await controller.api.addOffer(message.id);
        if (!mounted || !controller.active) return;
        await widget.onCartChanged?.call();
        if (mounted && controller.active) {
          setState(() => notice = 'Đã thêm sản phẩm tư vấn vào giỏ hàng.');
        }
      }
    } on ApiException catch (failure) {
      if (!mounted || !controller.active) return;
      if (!buy && (failure.status == null || failure.status! >= 500)) {
        uncertainOffers.add(message.id);
        controller.showError(
          'Chưa xác định được kết quả thêm giỏ. Hãy kiểm tra giỏ hàng trước khi thao tác tiếp.',
        );
      } else {
        controller.showError(chatError(failure));
      }
    } finally {
      if (mounted) setState(() => offerBusy = null);
    }
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tư vấn AI hoặc dược sĩ, tin chữ, ảnh và đề xuất thuốc.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (!controller.active) {
        return Scaffold(
          // Nền này phủ toàn bộ màn hình khi phiên chat không còn khả dụng.
          // Nền màn hội thoại và ảnh dự phòng.
          backgroundColor: AppColors.resolve(context, ChatColors.background),
          appBar: AppBar(
            title: const Text('Tin nhắn'),
            // Nền thanh tiêu đề.
            backgroundColor: AppColors.resolveHeader(
              context,
              // Nền này phân biệt thanh tiêu đề với nội dung chat.
              // Nền thanh tiêu đề.
              ChatColors.header,
            ),
            // Tiêu đề và nút trên thanh tiêu đề.
            foregroundColor: AppColors.resolveHeader(
              context,
              // Màu chữ và biểu tượng này tạo tương phản trên AppBar.
              // Tiêu đề và nút trên thanh tiêu đề.
              ChatColors.headerText,
            ),
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Phiên trò chuyện không còn khả dụng. Vui lòng quay lại và xác thực tài khoản.',
                style: TextStyle(
                  // Màu phụ này giảm nhấn cho thời gian, trạng thái và hướng dẫn.
                  // Thời gian, nhãn người gửi và hướng dẫn.
                  color: AppColors.resolve(context, ChatColors.secondary),
                ),
              ),
            ),
          ),
        );
      }
      final ai = controller.ai;
      final title = widget.employee
          ? widget.initial!.name
          : ai
          ? 'Trợ lý AI'
          : 'Dược sĩ Lan Yến';
      final status = widget.employee
          ? controller.assigned
                ? 'Bạn đang tư vấn'
                : 'Chờ tiếp nhận'
          : ai
          ? 'Thông tin tham khảo từ trợ lý AI'
          : controller.thread?.status == 1
          ? 'Dược sĩ đã tiếp nhận'
          : controller.thread?.status == 2
          ? 'Lượt tư vấn đã kết thúc'
          : 'Kênh tư vấn của nhà thuốc';
      return Scaffold(
        key: const ValueKey('chat-screen'),
        // Nền này phủ toàn bộ màn hình hội thoại.
        // Nền màn hội thoại và ảnh dự phòng.
        backgroundColor: AppColors.resolve(context, ChatColors.background),
        appBar: AppBar(
          // Màu nền này xác định vùng tiêu đề màn hình chat.
          // Nền thanh tiêu đề.
          backgroundColor: AppColors.resolveHeader(context, ChatColors.header),
          // Tiêu đề và nút trên thanh tiêu đề.
          foregroundColor: AppColors.resolveHeader(
            context,
            // Màu chữ và biểu tượng này tạo tương phản trên AppBar.
            // Tiêu đề và nút trên thanh tiêu đề.
            ChatColors.headerText,
          ),
          title: Text(
            title.isEmpty ? 'Khách hàng' : title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: 'Làm mới hội thoại',
              onPressed: controller.loading ? null : controller.load,
              icon: const Icon(Icons.refresh_rounded),
            ),
            if (widget.employee && controller.assigned)
              IconButton(
                tooltip: 'Kết thúc tư vấn',
                onPressed: controller.busy || controller.pending != null
                    ? null
                    : finish,
                icon: const Icon(Icons.task_alt_rounded),
              ),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              // Màu bề mặt này phân tách vùng nội dung, bong bóng nhận và thanh soạn tin.
              // Nền tin nhắn nhận và thanh nhập.
              color: AppColors.resolve(context, ChatColors.surface),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(
                    ai
                        ? Icons.auto_awesome_outlined
                        : Icons.support_agent_rounded,
                    size: 18,
                    // Màu nhấn này làm nổi biểu tượng và trạng thái tư vấn.
                    // Biểu tượng tư vấn, đường dẫn và giá.
                    color: AppColors.resolve(context, ChatColors.accent),
                  ),
                  Text(
                    status,
                    style: TextStyle(
                      fontSize: 12,
                      // Màu phụ này giảm nhấn cho thời gian, trạng thái và hướng dẫn.
                      // Thời gian, nhãn người gửi và hướng dẫn.
                      color: AppColors.resolve(context, ChatColors.secondary),
                    ),
                  ),
                  if (widget.employee && widget.initial!.phone.isNotEmpty)
                    Text(
                      widget.initial!.phone,
                      style: TextStyle(
                        fontSize: 12,
                        // Màu phụ này giảm nhấn cho thời gian, trạng thái và hướng dẫn.
                        // Thời gian, nhãn người gửi và hướng dẫn.
                        color: AppColors.resolve(context, ChatColors.secondary),
                      ),
                    ),
                ],
              ),
            ),
            if (controller.loading || controller.busy)
              const LinearProgressIndicator(minHeight: 2),
            if (controller.error != null)
              Container(
                width: double.infinity,
// Nền lỗi này tách thông báo lỗi khỏi nội dung hội thoại.
                // Nền thông báo lỗi.
                color: AppColors.resolve(context, ChatColors.errorBackground),
                padding: const EdgeInsets.all(12),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    controller.error!,
                    style: TextStyle(
                      fontSize: 13,
                      // Màu lỗi này làm rõ thông báo thao tác thất bại.
                      // Lỗi gửi và tải tin nhắn.
                      color: AppColors.resolve(context, ChatColors.error),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: controller.messages.isEmpty
                  ? _ChatEmpty(
                      ai: ai,
                      employee: widget.employee,
                      loading: controller.loading,
                    )
                  : ListView.builder(
                      key: const ValueKey('chat-messages'),
                      controller: scroll,
                      reverse: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: controller.messages.length + 1,
                      itemBuilder: (context, index) {
                        if (index == controller.messages.length) {
                          return controller.hasMore
                              ? TextButton(
                                  onPressed: controller.loading
                                      ? null
                                      : () => controller.load(older: true),
                                  child: const Text('Xem tin nhắn cũ'),
                                )
                              : const SizedBox(height: 8);
                        }
                        final message = controller
                            .messages[controller.messages.length - index - 1];
                        final own =
                            message.role ==
                            (widget.employee ? 'DUOC_SI' : 'KHACH_HANG');
                        return _MessageBubble(
                          message: message,
                          own: own,
                          onProduct:
                              widget.onProduct == null &&
                                  widget.onProductConsultation == null
                              ? null
                              : openProduct,
                          canPurchase:
                              !widget.employee &&
                              message.role == 'DUOC_SI' &&
                              message.kind == 'offer',
                          canReplyWithProduct: widget.employee &&
                              controller.assigned &&
                              message.role == 'KHACH_HANG' &&
                              message.kind == 'product',
                          onReplyWithProduct: products,
                          busy:
                              offerBusy != null ||
                              uncertainOffers.contains(message.id),
                          onAdd: () => offer(message, buy: false),
                          onBuy: () => offer(message, buy: true),
                        );
                      },
                    ),
            ),
            _composer(context),
          ],
        ),
      );
    },
  );

  /// _composer: Dựng vùng nhập và gửi tin cùng các thao tác đính kèm.
  Widget _composer(BuildContext context) {
    final enabled = controller.canSend && !controller.busy && !picking;
    return Material(
      // Màu bề mặt này phân tách vùng nội dung, bong bóng nhận và thanh soạn tin.
      // Nền tin nhắn nhận và thanh nhập.
      color: AppColors.resolve(context, ChatColors.surface),
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                // Màu viền này phân định thanh nhập với nội dung hội thoại.
                // Viền thẻ sản phẩm và thanh nhập.
                color: AppColors.resolve(context, ChatColors.border),
              ),
            ),
          ),
          child: controller.unavailable
              ? Text(
                  'Cuộc trò chuyện không còn khả dụng.',
                  style: TextStyle(
                    // Màu phụ này giảm nhấn cho thời gian, trạng thái và hướng dẫn.
                    // Thời gian, nhãn người gửi và hướng dẫn.
                    color: AppColors.resolve(context, ChatColors.secondary),
                  ),
                )
              : widget.employee && !controller.assigned
              ? SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('chat-claim'),
                    onPressed: controller.busy
                        ? null
                        : () async {
                            if (await controller.claim()) {
                              await controller.load();
                            }
                          },
                    icon: const Icon(Icons.handshake_outlined),
                    label: const Text('Tiếp nhận tư vấn'),
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (notice != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            notice!,
                            style: TextStyle(
                              fontSize: 12,
                              // Màu nhấn giúp thông báo ngắn nổi trên thanh soạn.
                              // Biểu tượng tư vấn, đường dẫn và giá.
                              color: AppColors.resolve(
                                context,
                                // Biểu tượng tư vấn, đường dẫn và giá.
                                ChatColors.accent,
                              ),
                            ),
                          ),
                        ),
                      ),
                    Wrap(
                      spacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (!widget.employee)
                          TextButton.icon(
                            key: const ValueKey('chat-switch-ai'),
                            onPressed:
                                controller.busy || controller.pending != null
                                ? null
                                : () async {
                                    drafts[controller.ai] = draft.text;
                                    draft.text = drafts[!controller.ai] ?? '';
                                    setState(() => notice = null);
                                    await controller.switchChannel();
                                    latest();
                                  },
                            icon: Icon(
                              controller.ai
                                  ? Icons.support_agent_rounded
                                  : Icons.auto_awesome_outlined,
                              size: 18,
                            ),
                            label: Text(
                              controller.ai ? 'Hỏi dược sĩ' : 'Hỏi AI',
                            ),
                          ),
                        if (!controller.ai)
                          IconButton(
                            tooltip: 'Gửi ảnh',
                            onPressed: enabled && controller.pending == null
                                ? image
                                : null,
                            icon: Icon(
                              Icons.add_photo_alternate_outlined,
                              color: enabled
                                  // Biểu tượng tư vấn, đường dẫn và giá.
                                  ? AppColors.resolve(
                                      // Màu nhấn đánh dấu thao tác gửi ảnh khả dụng.
                                      context,
                                      // Biểu tượng tư vấn, đường dẫn và giá.
                                      ChatColors.accent,
                                    )
                                  : null,
                            ),
                          ),
                        if (widget.employee)
                          TextButton.icon(
                            onPressed: enabled && controller.pending == null
                                ? products
                                : null,
                            icon: const Icon(
                              Icons.medication_outlined,
                              size: 20,
                            ),
                            label: const Text('Gửi sản phẩm'),
                          ),
                      ],
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            key: const ValueKey('chat-draft'),
                            controller: draft,
                            readOnly: !enabled || controller.pending != null,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: controller.ai ? 2000 : 4000,
                            style: TextStyle(
                              // Chữ nội dung tin nhắn.
                              // Chữ nội dung tin nhắn.
                              color: AppColors.resolve(
                                context,
                                // Chữ nội dung tin nhắn.
                                ChatColors.text,
                              ),
                            ),
                            decoration: InputDecoration(
                              hintText: controller.ai
                                  ? 'Hỏi trợ lý AI⬦'
                                  : 'Nhập tin nhắn…',
                              counterText: '',
                              filled: true,
                              // Nền này làm rõ vùng nhập liệu.
                              // Nền màn hội thoại và ảnh dự phòng.
                              fillColor: AppColors.resolve(
                                context,
                                // Nền màn hội thoại và ảnh dự phòng.
                                ChatColors.background,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide(
                                  // Viền nhấn cho biết ô nhập đang được focus.
                                  // Biểu tượng tư vấn, đường dẫn và giá.
                                  color: AppColors.resolve(
                                    context,
                                    // Biểu tượng tư vấn, đường dẫn và giá.
                                    ChatColors.accent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          key: const ValueKey('chat-send'),
                          tooltip: controller.pending != null
                              ? 'Gửi lại cùng yêu cầu'
                              : 'Gửi tin nhắn',
                          style: IconButton.styleFrom(
                            // Nền và biểu tượng tương phản để nhận diện nút gửi.
                            // Nền nút gửi và tiếp nhận.
                            backgroundColor: AppColors.resolve(
                              context,
                              // Nền nút gửi và tiếp nhận.
                              ChatColors.sendBackground,
                            ),
                            // Biểu tượng trên nút gửi.
                            foregroundColor: AppColors.resolve(
                              context,
                              // Biểu tượng trên nút gửi.
                              ChatColors.sendForeground,
                            ),
                            minimumSize: const Size(48, 48),
                          ),
                          onPressed: enabled ? send : null,
                          icon: Icon(
                            controller.pending != null
                                ? Icons.refresh_rounded
                                : Icons.send_rounded,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Thành phần _ChatEmpty dùng cho giao diện tư vấn AI hoặc dược sĩ, tin chữ, ảnh và đề xuất thuốc.
class _ChatEmpty extends StatelessWidget {
  /// Khởi tạo _ChatEmpty với các dữ liệu và phụ thuộc được truyền vào.
  const _ChatEmpty({
    required this.ai,
    required this.employee,
    required this.loading,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final bool ai, employee, loading;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tư vấn AI hoặc dược sĩ, tin chữ, ảnh và đề xuất thuốc.
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(32),
    child: Column(
      children: [
        const SizedBox(height: 24),
        Icon(
          ai ? Icons.auto_awesome_outlined : Icons.forum_outlined,
          size: 48,
          // Màu nhấn này làm nổi biểu tượng và trạng thái tư vấn.
          // Biểu tượng tư vấn, đường dẫn và giá.
          color: AppColors.resolve(context, ChatColors.accent),
        ),
        const SizedBox(height: 16),
        Text(
          loading
              ? 'Đang tải hội thoại…'
              : ai
              ? 'Bạn muốn tìm hiểu sản phẩm nào?'
              : employee
              ? 'Nội dung tư vấn'
              : 'Dược sĩ lắng nghe bạn',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            // Màu chữ này giữ nội dung tin nhắn dễ đọc trên bề mặt tương ứng.
            // Chữ nội dung tin nhắn.
            color: AppColors.resolve(context, ChatColors.text),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          ai
              ? 'AI hỗ trợ tra cứu thông tin sản phẩm. Bạn luôn có thể chuyển sang hỏi dược sĩ.'
              : employee
              ? 'Tiếp nhận để bắt đầu trao đổi với khách hàng.'
              : 'Gửi câu hỏi hoặc ảnh sản phẩm để nhà thuốc hỗ trợ bạn.',
          textAlign: TextAlign.center,
          style: TextStyle(
            height: 1.6,
            // Màu phụ này giảm nhấn cho thời gian, trạng thái và hướng dẫn.
            // Thời gian, nhãn người gửi và hướng dẫn.
            color: AppColors.resolve(context, ChatColors.secondary),
          ),
        ),
      ],
    ),
  );
}

/// Thành phần _MessageBubble dùng cho giao diện tư vấn AI hoặc dược sĩ, tin chữ, ảnh và đề xuất thuốc.
class _MessageBubble extends StatelessWidget {
  /// Khởi tạo _MessageBubble với các dữ liệu và phụ thuộc được truyền vào.
  const _MessageBubble({
    required this.message,
    required this.own,
    required this.canPurchase,
    required this.canReplyWithProduct,
    required this.busy,
    this.onProduct,
    this.onReplyWithProduct,
    required this.onAdd,
    required this.onBuy,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ChatMessage message;
  final bool own, canPurchase, canReplyWithProduct, busy;
  final Future<void> Function(int)? onProduct;
  final Future<void> Function({String initialSearch})? onReplyWithProduct;
  final VoidCallback onAdd, onBuy;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tư vấn AI hoặc dược sĩ, tin chữ, ảnh và đề xuất thuốc.
  @override
  Widget build(BuildContext context) {
    final time = message.at.isUtc
        ? message.at.add(const Duration(hours: 7))
        : message.at;
    final label =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')} Â· ${time.day}/${time.month}';
    return Align(
      alignment: own ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          margin: EdgeInsets.only(
            bottom: 16,
            left: own ? 24 : 0,
            right: own ? 0 : 24,
          ),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            // Nền khác nhau phân biệt tin của mình và tin nhận được.
            // Nền tin nhắn của người đang đăng nhập.
            color: AppColors.resolve(
              context,
              // Nền tin nhắn của người đang đăng nhập.
              own ? ChatColors.outgoing : ChatColors.surface,
            ),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(own ? 18 : 4),
              bottomRight: Radius.circular(own ? 4 : 18),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!own) ...[
                Text(
                  message.role == 'AI'
                      ? 'Trợ lý AI'
                      : message.role == 'DUOC_SI'
                      ? 'Dược sĩ'
                      : 'Khách hàng',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    // Màu nhấn này làm nổi biểu tượng và trạng thái tư vấn.
                    // Biểu tượng tư vấn, đường dẫn và giá.
                    color: AppColors.resolve(context, ChatColors.accent),
                  ),
                ),
                const SizedBox(height: 6),
              ],
              if (message.text.isNotEmpty)
                SelectableText(
                  message.text,
                  style: TextStyle(
                    height: 1.6,
                    // Màu chữ này giữ nội dung tin nhắn dễ đọc trên bề mặt tương ứng.
                    // Chữ nội dung tin nhắn.
                    color: AppColors.resolve(context, ChatColors.text),
                  ),
                ),
              if (message.text.isNotEmpty && message.products.isNotEmpty)
                const SizedBox(height: 8),
              if (message.kind == 'image')
                InkWell(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (context) => Dialog(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Align(
                            alignment: Alignment.centerRight,
                            child: IconButton(
                              tooltip: 'Đóng ảnh',
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                          Flexible(
                            child: InteractiveViewer(
                              child: ChatImage(
                                url: message.image,
                                height: MediaQuery.sizeOf(context).height * .65,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  child: ChatImage(url: message.image, height: 220),
                ),
              for (final product in message.products)
                _CompactChatProduct(
                  product: product,
                  onTap: onProduct == null
                      ? null
                      : () => onProduct!(product.id),
                ),
              if (canReplyWithProduct && message.products.isNotEmpty) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () => onReplyWithProduct!(
                              initialSearch: message.products.first.name,
                            ),
                    icon: const Icon(Icons.reply_rounded, size: 18),
                    label: const Text('Gửi sản phẩm này'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      visualDensity: VisualDensity.compact,
                      textStyle: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
              ],
              if (canPurchase) ...[
                const SizedBox(height: 8),
                Text(
                  'Giá và tồn kho được kiểm tra lại khi mua.',
                  style: TextStyle(
                    fontSize: 11,
                    // Màu phụ này giảm nhấn cho thời gian, trạng thái và hướng dẫn.
                    // Thời gian, nhãn người gửi và hướng dẫn.
                    color: AppColors.resolve(context, ChatColors.secondary),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      OutlinedButton.icon(
                        onPressed: busy ? null : onAdd,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        icon: const Icon(Icons.add_shopping_cart, size: 14),
                        label: const Text('Thêm vào giỏ'),
                      ),
                      FilledButton(
                        onPressed: busy ? null : onBuy,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('Mua ngay'),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  // Màu phụ này giảm nhấn cho thời gian, trạng thái và hướng dẫn.
                  // Thời gian, nhãn người gửi và hướng dẫn.
                  color: AppColors.resolve(context, ChatColors.secondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thành phần _CompactChatProduct dùng cho giao diện tư vấn AI hoặc dược sĩ, tin chữ, ảnh và đề xuất thuốc.
class _CompactChatProduct extends StatelessWidget {
  /// Khởi tạo _CompactChatProduct với các dữ liệu và phụ thuộc được truyền vào.
  const _CompactChatProduct({required this.product, this.onTap});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final ChatProduct product;
  final VoidCallback? onTap;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tư vấn AI hoặc dược sĩ, tin chữ, ảnh và đề xuất thuốc.
  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey('chat-product-card-${product.id}'),
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      // Màu bề mặt này phân tách vùng nội dung, bong bóng nhận và thanh soạn tin.
      // Nền tin nhắn nhận và thanh nhập.
      color: AppColors.resolve(context, ChatColors.surface),
      borderRadius: BorderRadius.circular(12),
      // Màu viền này phân định thanh nhập với nội dung hội thoại.
      // Viền thẻ sản phẩm và thanh nhập.
      border: Border.all(color: AppColors.resolve(context, ChatColors.border)),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final image = SizedBox(
          width: 64,
          child: ChatImage(url: product.image, height: 68),
        );
        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.name,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w600,
                // Màu chữ này giữ nội dung tin nhắn dễ đọc trên bề mặt tương ứng.
                // Chữ nội dung tin nhắn.
                color: AppColors.resolve(context, ChatColors.text),
              ),
            ),
            if (product.unit.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${product.quantity} ${product.unit}',
                  style: TextStyle(
                    fontSize: 11,
                    // Màu phụ này giảm nhấn cho thời gian, trạng thái và hướng dẫn.
                    // Thời gian, nhãn người gửi và hướng dẫn.
                    color: AppColors.resolve(context, ChatColors.secondary),
                  ),
                ),
              ),
            if (product.price != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Giá tư vấn: ${formatVnd(product.price!)}',
                  style: TextStyle(
                    fontSize: 12,
                    // Màu nhấn này làm nổi biểu tượng và trạng thái tư vấn.
                    // Biểu tượng tư vấn, đường dẫn và giá.
                    color: AppColors.resolve(context, ChatColors.accent),
                  ),
                ),
              ),
            if (onTap != null)
              TextButton(
                onPressed: onTap,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                  minimumSize: const Size(48, 48),
                  textStyle: const TextStyle(fontSize: 12),
                ),
                child: const Text('Xem sản phẩm'),
              ),
          ],
        );
        if (constraints.maxWidth < 260 &&
            MediaQuery.textScalerOf(context).scale(16) > 24) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [image, const SizedBox(height: 8), details],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            image,
            const SizedBox(width: 10),
            Expanded(child: details),
          ],
        );
      },
    ),
  );
}

/// Thành phần ChatImage dùng cho giao diện tư vấn AI hoặc dược sĩ, tin chữ, ảnh và đề xuất thuốc.
class ChatImage extends StatelessWidget {
  /// Khởi tạo ChatImage với các dữ liệu và phụ thuộc được truyền vào.
  const ChatImage({super.key, required this.url, required this.height});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String url;
  final double height;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện tư vấn AI hoặc dược sĩ, tin chữ, ảnh và đề xuất thuốc.
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);
    final fallback = SizedBox(
      height: height,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          size: 32,
          // Màu phụ này giảm nhấn cho thời gian, trạng thái và hướng dẫn.
          // Thời gian, nhãn người gửi và hướng dẫn.
          color: AppColors.resolve(context, ChatColors.secondary),
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: uri?.scheme == 'https' && uri!.host.isNotEmpty
            ? Image.network(
                url,
                fit: BoxFit.contain,
                semanticLabel: 'Ảnh trong cuộc trò chuyện',
                errorBuilder: (_, _, _) => fallback,
              )
            : fallback,
      ),
    );
  }
}
