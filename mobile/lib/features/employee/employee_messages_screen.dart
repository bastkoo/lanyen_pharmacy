// employee_messages_screen.dart — Hộp thư dược sĩ, tìm khách và mở hội thoại tư vấn.
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../auth/auth_controller.dart';
import '../chat/chat_controller.dart';
import '../chat/chat_screen.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Hộp thư dược sĩ, tìm khách và mở hội thoại tư vấn; giữ nguyên các slot và chú thích màu hiện có.
class EmployeeMessagesColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  EmployeeMessagesColors._();
  // Nền thẻ hội thoại.
  static const surface = AppColors.surface;
  // Tên khách hàng.
  static const title = AppColors.textPrimary;
  // Số điện thoại và hướng dẫn.
  static const secondary = AppColors.textSecondary;
  // Màu trạng thái đang tư vấn.
  static const assigned = AppColors.primaryDark;
  // Nền biểu tượng khách hàng.
  static const avatar = AppColors.primaryLight;
  // Màu trạng thái chờ tiếp nhận.
  static const pending = AppColors.warning;
  // Viền phân cách hội thoại.
  static const border = AppColors.border;
  // Lỗi tải hộp thư.
  static const error = AppColors.error;
}

/// Thành phần EmployeeMessagesScreen dùng cho hộp thư dược sĩ, tìm khách và mở hội thoại tư vấn.
class EmployeeMessagesScreen extends StatefulWidget {
  /// Khởi tạo EmployeeMessagesScreen với các dữ liệu và phụ thuộc được truyền vào.
  const EmployeeMessagesScreen({
    super.key,
    required this.auth,
    required this.inbox,
  });
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;
  final ChatInboxController inbox;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<EmployeeMessagesScreen> createState() => _EmployeeMessagesScreenState();
}

/// Trạng thái và vòng đời của widget EmployeeMessagesScreen.
class _EmployeeMessagesScreenState extends State<EmployeeMessagesScreen> {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final search = TextEditingController();
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    widget.inbox.watching = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.inbox.load();
    });
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    widget.inbox.watching = false;
    search.dispose();
    super.dispose();
  }

  /// Dựng tìm kiếm hội thoại theo tên hoặc số điện thoại khách hàng.
  Widget _buildSearch(BuildContext context, ChatInboxController inbox) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: TextField(
          controller: search,
          maxLength: 100,
          textInputAction: TextInputAction.search,
          onSubmitted: (value) {
            FocusScope.of(context).unfocus();
            inbox.searchFor(value);
          },
          decoration: InputDecoration(
            enabledBorder:
                (Theme.of(context).inputDecorationTheme.enabledBorder
                            as OutlineInputBorder? ??
                        const OutlineInputBorder())
                    .copyWith(borderRadius: BorderRadius.circular(28)),
            focusedBorder:
                (Theme.of(context).inputDecorationTheme.focusedBorder
                            as OutlineInputBorder? ??
                        const OutlineInputBorder())
                    .copyWith(borderRadius: BorderRadius.circular(28)),
            labelText: 'Tên khách hàng hoặc số điện thoại',
            counterText: '',
            suffixIcon: IconButton(
              tooltip: 'Tìm hội thoại',
              onPressed: () {
                FocusScope.of(context).unfocus();
                inbox.searchFor(search.text);
              },
              icon: const Icon(Icons.search),
            ),
          ),
        ),
      );

  /// Dựng danh sách hội thoại, trạng thái tải và thao tác mở tư vấn.
  Widget _buildConversationList(
    BuildContext context,
    ChatInboxController inbox,
  ) => Expanded(
    child: RefreshIndicator(
      onRefresh: inbox.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '${inbox.total} cuộc trò chuyện',
              style: TextStyle(
                fontSize: 13,
                // Số điện thoại và hướng dẫn.
                color: AppColors.resolve(
                  context,
                  // Số điện thoại và hướng dẫn.
                  EmployeeMessagesColors.secondary,
                ),
              ),
            ),
          ),
          if (inbox.error != null) ...[
            Text(
              inbox.error!,
              style: TextStyle(
                // Lỗi tải hộp thư.
                color: AppColors.resolve(context, EmployeeMessagesColors.error),
              ),
            ),
            TextButton(onPressed: inbox.load, child: const Text('Thử lại')),
          ],
          if (!inbox.loading && inbox.error == null && inbox.threads.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Icon(
                    Icons.forum_outlined,
                    size: 48,
                    // Màu trạng thái đang tư vấn.
                    color: AppColors.resolve(
                      context,
                      // Màu trạng thái đang tư vấn.
                      EmployeeMessagesColors.assigned,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Chưa có cuộc trò chuyện cần hỗ trợ',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          for (final thread in inbox.threads)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                // Nền thẻ hội thoại.
                color: AppColors.resolve(
                  context,
                  // Nền thẻ hội thoại.
                  EmployeeMessagesColors.surface,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    // Viền phân cách hội thoại.
                    color: AppColors.resolve(
                      context,
                      // Viền phân cách hội thoại.
                      EmployeeMessagesColors.border,
                    ),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: ValueKey('chat-thread-${thread.id}'),
                  onTap: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          auth: widget.auth,
                          employee: true,
                          initial: thread,
                        ),
                      ),
                    );
                    if (mounted) await inbox.refresh();
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          // Nền biểu tượng khách hàng.
                          backgroundColor: AppColors.resolve(
                            context,
                            // Nền biểu tượng khách hàng.
                            EmployeeMessagesColors.avatar,
                          ),
                          child: Icon(
                            Icons.person_outline,
                            // Màu trạng thái đang tư vấn.
                            color: AppColors.resolve(
                              context,
                              // Màu trạng thái đang tư vấn.
                              EmployeeMessagesColors.assigned,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                thread.name.isEmpty
                                    ? 'Khách hàng'
                                    : thread.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  // Tên khách hàng.
                                  color: AppColors.resolve(
                                    context,
                                    // Tên khách hàng.
                                    EmployeeMessagesColors.title,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                thread.phone,
                                style: TextStyle(
                                  fontSize: 13,
                                  // Số điện thoại và hướng dẫn.
                                  color: AppColors.resolve(
                                    context,
                                    // Số điện thoại và hướng dẫn.
                                    EmployeeMessagesColors.secondary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                thread.status == 0
                                    ? 'Chờ tiếp nhận'
                                    : 'Bạn đang tư vấn',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  // Màu trạng thái chờ tiếp nhận.
                                  color: AppColors.resolve(
                                    context,
                                    thread.status == 0
                                        // Màu trạng thái chờ tiếp nhận.
                                        ? EmployeeMessagesColors.pending
                                        // Màu trạng thái đang tư vấn.
                                        : EmployeeMessagesColors.assigned,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right,
                          // Số điện thoại và hướng dẫn.
                          color: AppColors.resolve(
                            context,
                            // Số điện thoại và hướng dẫn.
                            EmployeeMessagesColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (inbox.hasMore)
            OutlinedButton(
              onPressed: inbox.loading ? null : () => inbox.load(more: true),
              child: const Text('Xem thêm'),
            ),
        ],
      ),
    ),
  );

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Hộp thư dược sĩ, tìm khách và mở hội thoại tư vấn.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.inbox,
    builder: (context, _) {
      final inbox = widget.inbox;
      return Column(
        key: const ValueKey('employee-messages'),
        children: [
          _buildSearch(context, inbox),
          if (inbox.loading && inbox.threads.isEmpty)
            const LinearProgressIndicator(minHeight: 2),
          _buildConversationList(context, inbox),
        ],
      );
    },
  );
}
