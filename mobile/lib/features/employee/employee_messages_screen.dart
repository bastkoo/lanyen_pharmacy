import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../auth/auth_controller.dart';
import '../chat/chat_controller.dart';
import '../chat/chat_screen.dart';

class EmployeeMessagesColors {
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

class EmployeeMessagesScreen extends StatefulWidget {
  const EmployeeMessagesScreen({
    super.key,
    required this.auth,
    required this.inbox,
  });
  final AuthController auth;
  final ChatInboxController inbox;
  @override
  State<EmployeeMessagesScreen> createState() => _EmployeeMessagesScreenState();
}

class _EmployeeMessagesScreenState extends State<EmployeeMessagesScreen> {
  final search = TextEditingController();
  @override
  void initState() {
    super.initState();
    widget.inbox.watching = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.inbox.load();
    });
  }

  @override
  void dispose() {
    widget.inbox.watching = false;
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.inbox,
    builder: (context, _) {
      final inbox = widget.inbox;
      return Column(
        key: const ValueKey('employee-messages'),
        children: [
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
          ),
          if (inbox.loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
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
                        color: AppColors.resolve(
                          context,
                          EmployeeMessagesColors.secondary,
                        ),
                      ),
                    ),
                  ),
                  if (inbox.error != null) ...[
                    Text(
                      inbox.error!,
                      style: TextStyle(
                        color: AppColors.resolve(
                          context,
                          EmployeeMessagesColors.error,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: inbox.load,
                      child: const Text('Thử lại'),
                    ),
                  ],
                  if (!inbox.loading &&
                      inbox.error == null &&
                      inbox.threads.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          Icon(
                            Icons.forum_outlined,
                            size: 48,
                            color: AppColors.resolve(
                              context,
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
                        color: AppColors.resolve(
                          context,
                          EmployeeMessagesColors.surface,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: AppColors.resolve(
                              context,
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
                                  backgroundColor: AppColors.resolve(
                                    context,
                                    EmployeeMessagesColors.avatar,
                                  ),
                                  child: Icon(
                                    Icons.person_outline,
                                    color: AppColors.resolve(
                                      context,
                                      EmployeeMessagesColors.assigned,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        thread.name.isEmpty
                                            ? 'Khách hàng'
                                            : thread.name,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.resolve(
                                            context,
                                            EmployeeMessagesColors.title,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        thread.phone,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: AppColors.resolve(
                                            context,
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
                                          color: AppColors.resolve(
                                            context,
                                            thread.status == 0
                                                ? EmployeeMessagesColors.pending
                                                : EmployeeMessagesColors
                                                      .assigned,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.chevron_right,
                                  color: AppColors.resolve(
                                    context,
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
                      onPressed: inbox.loading
                          ? null
                          : () => inbox.load(more: true),
                      child: const Text('Xem thêm'),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}
