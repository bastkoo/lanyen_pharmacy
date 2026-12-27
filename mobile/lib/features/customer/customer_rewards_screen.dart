// customer_rewards_screen.dart — Giao diện số dư xu, lịch điểm danh và lịch sử phát sinh.
import 'package:flutter/material.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_colors.dart';
import '../../models/rewards.dart';
import 'customer_components.dart';
import 'customer_rewards_controller.dart';

// ==================== BẢNG MÀU GIAO DIỆN ====================
/// Bảng màu của Giao diện số dư xu, lịch điểm danh và lịch sử phát sinh; giữ nguyên các slot và chú thích màu hiện có.
class CustomerRewardsColors {
  /// Constructor nội bộ; không tạo đối tượng từ bên ngoài lớp.
  CustomerRewardsColors._();
  // Nền toàn trang Điểm thưởng.
  static const background = AppColors.background;
  // Nền Appbar Điểm thưởng.
  static const headerBackground = AppColors.appBarBackground;
  // Tên trang trên Appbar.
  static const headerTitle = AppColors.appBarForeground;
  // Nền thẻ tổng xu hiện có.
  static const balanceBackground = AppColors.warningBackground;
  // Nhãn Xu hiện có trên thẻ tổng xu.
  static const balanceLabel = AppColors.textSecondary;
  // Số xu lớn trên thẻ tổng xu.
  static const balanceAmount = AppColors.primaryDark;
  // Nền khối bảng điểm danh tuần.
  static const checkInBackground = AppColors.surface;
  // Chữ Điểm danh mỗi ngày.
  static const checkInTitle = AppColors.textPrimary;
  // Khoảng ngày của tuần và giải thích quy tắc.
  static const checkInDescription = AppColors.textSecondary;
  // Nền ô ngày đã điểm danh.
  static const claimedBackground = AppColors.primaryLight;
  // Viền ô ngày đã điểm danh.
  static const claimedBorder = AppColors.primary;
  // Dấu tích và chữ ô đã điểm danh.
  static const claimedText = AppColors.primaryDark;
  // Nền ô ngày đã qua nhưng chưa điểm danh.
  static const missedBackground = AppColors.background;
  // Viền ô ngày đã qua nhưng chưa nhận.
  static const missedBorder = AppColors.border;
  // Chữ và dấu trừ trong ngày đã qua.
  static const missedText = AppColors.textSecondary;
  // Nền ô hôm nay chưa nhận xu.
  static const todayBackground = AppColors.warningBackground;
  // Viền nhấn ô hôm nay.
  static const todayBorder = AppColors.primaryDark;
  // Chữ hôm nay và số xu được nhận hôm nay.
  static const todayText = AppColors.primaryDark;
  // Nền các ngày sắp tới.
  static const futureBackground = AppColors.surface;
  // Viền các ngày sắp tới.
  static const futureBorder = AppColors.border;
  // Chữ các ngày sắp tới.
  static const futureText = AppColors.textSecondary;
  // Nền nút Điểm danh.
  static const claimBackground = AppColors.primaryDark;
  // Chữ trên nút Điểm danh.
  static const claimText = AppColors.surface;
  // Chữ thông báo kết quả nhận xu.
  static const claimMessage = AppColors.primaryDark;
  // Chữ thông báo chưa xác nhận được kết quả điểm danh.
  static const claimError = AppColors.error;
  // Tiêu đề Lịch sử xu.
  static const historyTitle = AppColors.textPrimary;
  // Nền danh sách lịch sử xu.
  static const historyBackground = AppColors.surface;
  // Lý do cộng/trừ xu trong lịch sử.
  static const historyReason = AppColors.textPrimary;
  // Ngày giờ phát sinh giao dịch xu.
  static const historyTime = AppColors.textSecondary;
  // Số xu được cộng và icon cộng.
  static const historyCredit = AppColors.primaryDark;
  // Số xu bị trừ và icon trừ.
  static const historyDebit = Color.fromARGB(255, 211, 57, 57);
  // Viền giữa các giao dịch xu.
  static const historyDivider = AppColors.border;
  // Nền vàng của đồng xu, giống Website.
  static const coinBackground = Color(0xFFFFC107);
  // Hai viền và ký hiệu ₫ của đồng xu, giống Website.
  static const coinEdge = Color(0xFF9B6800);
  // Vòng tải lại số dư/tuần/lịch sử.
  static const refresh = AppColors.primaryDark;
}

// Trang Điểm thưởng: xu hiện có, điểm danh tuần rồi đến lịch sử xu.
/// Thành phần CustomerRewardsScreen dùng cho giao diện số dư xu, lịch điểm danh và lịch sử phát sinh.
class CustomerRewardsScreen extends StatefulWidget {
  /// Khởi tạo CustomerRewardsScreen với các dữ liệu và phụ thuộc được truyền vào.
  const CustomerRewardsScreen({super.key, required this.api, this.onBack});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final RewardsApi api;
  final VoidCallback? onBack;

  /// createState: Tạo đối tượng State để giữ trạng thái và vòng đời của widget.
  @override
  State<CustomerRewardsScreen> createState() => _CustomerRewardsScreenState();
}

// Tải lại khi trở về ứng dụng; controller tự cập nhật qua ngày mới theo giờ Backend.
/// Trạng thái và vòng đời của widget CustomerRewardsScreen.
class _CustomerRewardsScreenState extends State<CustomerRewardsScreen>
    with WidgetsBindingObserver {
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  late final CustomerRewardsController controller;
  // ==================== VÒNG ĐỜI ====================
  /// initState: Khởi tạo state, controller hoặc listener khi widget được gắn lần đầu.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller = CustomerRewardsController(widget.api)..load();
  }

  /// didChangeAppLifecycleState: Xử lý đổi vòng đời ứng dụng để dừng hoặc làm mới dữ liệu phù hợp.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) controller.load();
  }

  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Giao diện số dư xu, lịch điểm danh và lịch sử phát sinh.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Scaffold(
      // Nền toàn trang Điểm thưởng.
      backgroundColor: AppColors.resolve(
        context,
        // Nền toàn trang Điểm thưởng.
        CustomerRewardsColors.background,
      ),
      appBar: AppBar(
        // Nền Appbar Điểm thưởng.
        backgroundColor: AppColors.resolveHeader(
          context,
          // Nền Appbar Điểm thưởng.
          CustomerRewardsColors.headerBackground,
        ),
        leading: BackButton(
          // Tên trang trên Appbar.
          color: AppColors.resolveHeader(
            context,
            // Tên trang trên Appbar.
            CustomerRewardsColors.headerTitle,
          ),
          onPressed: widget.onBack ?? () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Điểm thưởng',
          style: TextStyle(
            // Tên trang trên Appbar.
            color: AppColors.resolveHeader(
              context,
              // Tên trang trên Appbar.
              CustomerRewardsColors.headerTitle,
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        // Vòng tải lại số dư/tuần/lịch sử.
        color: AppColors.resolve(context, CustomerRewardsColors.refresh),
        onRefresh: () => controller.load(),
        child: ListView(
          key: const ValueKey('customer-rewards'),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (controller.data == null && controller.loading)
              const CustomerStatus(loading: true),
            if (controller.error != null)
              CustomerStatus(
                message: controller.error!,
                onRetry: () => controller.load(),
              ),
            if (controller.data case final data?) ...[
              _RewardsBalance(data: data),
              const SizedBox(height: 16),
              _WeeklyCheckIn(data: data, controller: controller),
              const SizedBox(height: 24),
              _RewardsHistory(data: data, controller: controller),
            ],
          ],
        ),
      ),
    ),
  );
}

// Thẻ số dư xu thật từ Backend, không cộng trước trên giao diện.
/// Thẻ số dư xu và thông tin điểm danh.
class _RewardsBalance extends StatelessWidget {
  /// Khởi tạo _RewardsBalance với các dữ liệu và phụ thuộc được truyền vào.
  const _RewardsBalance({required this.data});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final RewardsData data;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Thẻ số dư xu và thông tin điểm danh.
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      // Nền thẻ tổng xu hiện có.
      color: AppColors.resolve(
        context,
        // Nền thẻ tổng xu hiện có.
        CustomerRewardsColors.balanceBackground,
      ),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Xu hiện có',
          style: TextStyle(
            // Nhãn Xu hiện có trên thẻ tổng xu.
            color: AppColors.resolve(
              context,
              // Nhãn Xu hiện có trên thẻ tổng xu.
              CustomerRewardsColors.balanceLabel,
            ),
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const _RewardCoin(size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _coins(data.balance),
                key: const ValueKey('rewards-balance'),
                style: TextStyle(
                  // Số xu lớn trên thẻ tổng xu.
                  color: AppColors.resolve(
                    context,
                    // Số xu lớn trên thẻ tổng xu.
                    CustomerRewardsColors.balanceAmount,
                  ),
                  fontSize: 32,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

// Bảng tuần bắt đầu thứ Hai; các trạng thái và số xu đều do Backend xác định.
/// Lịch và thao tác điểm danh trong tuần.
class _WeeklyCheckIn extends StatelessWidget {
  /// Khởi tạo _WeeklyCheckIn với các dữ liệu và phụ thuộc được truyền vào.
  const _WeeklyCheckIn({required this.data, required this.controller});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final RewardsData data;
  final CustomerRewardsController controller;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Lịch và thao tác điểm danh trong tuần.
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      // Nền khối bảng điểm danh tuần.
      color: AppColors.resolve(
        context,
        // Nền khối bảng điểm danh tuần.
        CustomerRewardsColors.checkInBackground,
      ),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Điểm danh mỗi ngày',
          style: TextStyle(
            // Chữ Điểm danh mỗi ngày.
            color: AppColors.resolve(
              context,
              // Chữ Điểm danh mỗi ngày.
              CustomerRewardsColors.checkInTitle,
            ),
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Tuần ${_day(data.weekStart)} – ${_day(data.days.last.date)}',
          key: const ValueKey('check-in-week'),
          style: TextStyle(
            // Khoảng ngày của tuần và giải thích quy tắc.
            color: AppColors.resolve(
              context,
              // Khoảng ngày của tuần và giải thích quy tắc.
              CustomerRewardsColors.checkInDescription,
            ),
            fontSize: 12,
          ),
        ),

        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns =
                constraints.maxWidth < 294 ||
                    MediaQuery.textScalerOf(context).scale(12) > 18
                ? 4
                : 7;
            return Column(
              children: [
                for (var start = 0; start < 7; start += columns)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var slot = 0; slot < columns; slot++) ...[
                            if (slot > 0) const SizedBox(width: 5),
                            Expanded(
                              child: start + slot < 7
                                  ? _CheckInDay(
                                      day: data.days[start + slot],
                                      index: start + slot,
                                    )
                                  : const SizedBox(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        FilledButton(
          key: const ValueKey('daily-check-in'),
          onPressed: controller.canClaim ? controller.claim : null,
          style: FilledButton.styleFrom(
            // Nền nút Điểm danh.
            backgroundColor: AppColors.resolve(
              context,
              // Nền nút Điểm danh.
              CustomerRewardsColors.claimBackground,
            ),
            // Chữ trên nút Điểm danh.
            foregroundColor: AppColors.resolve(
              context,
              // Chữ trên nút Điểm danh.
              CustomerRewardsColors.claimText,
            ),
            minimumSize: const Size(0, 48),
            shape: const StadiumBorder(),
          ),
          child: controller.claiming || data.todayDay.claimed
              ? Text(
                  controller.claiming
                      ? 'Đang ghi nhận…'
                      : 'Đã điểm danh hôm nay',
                  textAlign: TextAlign.center,
                )
              : Semantics(
                  label: 'Điểm danh nhận ${data.todayDay.reward} xu',
                  excludeSemantics: true,
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      Text('Điểm danh nhận ${data.todayDay.reward}'),
                      const _RewardCoin(size: 20),
                    ],
                  ),
                ),
        ),
        if (controller.message != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Semantics(
              liveRegion: true,
              child: Text(
                controller.message!,
                style: TextStyle(
                  color: controller.messageConfirmed
                      // Chữ thông báo kết quả nhận xu.
                      ? AppColors.resolve(
                          context,
                          // Chữ thông báo kết quả nhận xu.
                          CustomerRewardsColors.claimMessage,
                        )
                      // Chữ thông báo chưa xác nhận được kết quả điểm danh.
                      : AppColors.resolve(
                          context,
                          // Chữ thông báo chưa xác nhận được kết quả điểm danh.
                          CustomerRewardsColors.claimError,
                        ),
                  fontSize: 13,
                ),
              ),
            ),
          ),
        const SizedBox(height: 10),
        Text(
          'Nhận xu một lần mỗi ngày. Bảng tuần làm mới vào thứ Hai, theo giờ Việt Nam.',
          style: TextStyle(
            // Khoảng ngày của tuần và giải thích quy tắc.
            color: AppColors.resolve(
              context,
              // Khoảng ngày của tuần và giải thích quy tắc.
              CustomerRewardsColors.checkInDescription,
            ),
            fontSize: 11,
            height: 1.5,
          ),
        ),
      ],
    ),
  );
}

// Một ô ngày: nền riêng cho đã nhận, đã qua, hôm nay và sắp tới; có nhãn và dấu tích.
/// Ô trạng thái một ngày điểm danh.
class _CheckInDay extends StatelessWidget {
  /// Khởi tạo _CheckInDay với các dữ liệu và phụ thuộc được truyền vào.
  const _CheckInDay({required this.day, required this.index});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final RewardDay day;
  final int index;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Ô trạng thái một ngày điểm danh.
  @override
  Widget build(BuildContext context) {
    final (background, border, text, caption) = switch (day.status) {
      'claimed' => (
        // Nền ô ngày đã điểm danh.
        AppColors.resolve(context, CustomerRewardsColors.claimedBackground),
        // Viền ô ngày đã điểm danh.
        AppColors.resolve(context, CustomerRewardsColors.claimedBorder),
        // Dấu tích và chữ ô đã điểm danh.
        AppColors.resolve(context, CustomerRewardsColors.claimedText),
        'Đã nhận',
      ),
      'missed' => (
        // Nền ô ngày đã qua nhưng chưa điểm danh.
        AppColors.resolve(context, CustomerRewardsColors.missedBackground),
        // Viền ô ngày đã qua nhưng chưa nhận.
        AppColors.resolve(context, CustomerRewardsColors.missedBorder),
        // Chữ và dấu trừ trong ngày đã qua.
        AppColors.resolve(context, CustomerRewardsColors.missedText),
        'Chưa nhận',
      ),
      'today' => (
        // Nền ô hôm nay chưa nhận xu.
        AppColors.resolve(context, CustomerRewardsColors.todayBackground),
        // Viền nhấn ô hôm nay.
        AppColors.resolve(context, CustomerRewardsColors.todayBorder),
        // Chữ hôm nay và số xu được nhận hôm nay.
        AppColors.resolve(context, CustomerRewardsColors.todayText),
        'Hôm nay',
      ),
      _ => (
        // Nền các ngày sắp tới.
        AppColors.resolve(context, CustomerRewardsColors.futureBackground),
        // Viền các ngày sắp tới.
        AppColors.resolve(context, CustomerRewardsColors.futureBorder),
        // Chữ các ngày sắp tới.
        AppColors.resolve(context, CustomerRewardsColors.futureText),
        'Sắp tới',
      ),
    };
    return Semantics(
      label:
          '${index == 6 ? 'Chủ nhật' : 'Thứ ${index + 2}'}, ngày ${_day(day.date)}, ${day.reward} xu, $caption',
      excludeSemantics: true,
      child: Container(
        key: ValueKey('check-in-day-${day.date}'),
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 10),
        decoration: BoxDecoration(
          color: background,
          border: Border.all(color: border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              index == 6 ? 'CN' : 'T${index + 2}',
              style: TextStyle(
                color: text,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              day.date.substring(8),
              style: TextStyle(color: text, fontSize: 10),
            ),
            const SizedBox(height: 8),
            if (day.claimed)
              Icon(
                Icons.check_circle,
                key: ValueKey('check-in-tick-${day.date}'),
                color: text,
                size: 20,
              )
            else if (day.status == 'missed')
              Icon(Icons.remove_circle_outline, color: text, size: 20)
            else
              Icon(
                day.status == 'today'
                    ? Icons.today_outlined
                    : Icons.event_outlined,
                color: text,
                size: 20,
              ),
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    '${day.reward}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: text,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 3),
                const _RewardCoin(size: 14),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              caption,
              textAlign: TextAlign.center,
              style: TextStyle(color: text, fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }
}

// Lịch sử cộng/trừ xu theo tài khoản, giữ phân trang và thời gian Việt Nam.
/// Danh sách lịch sử phát sinh xu.
class _RewardsHistory extends StatelessWidget {
  /// Khởi tạo _RewardsHistory với các dữ liệu và phụ thuộc được truyền vào.
  const _RewardsHistory({required this.data, required this.controller});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final RewardsData data;
  final CustomerRewardsController controller;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Danh sách lịch sử phát sinh xu.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Lịch sử xu',
        style: TextStyle(
          // Tiêu đề Lịch sử xu.
          color: AppColors.resolve(context, CustomerRewardsColors.historyTitle),
          fontWeight: FontWeight.w600,
          fontSize: 18,
        ),
      ),
      const SizedBox(height: 12),
      if (data.entries.isEmpty)
        Text(
          'Chưa có giao dịch xu.',
          style: TextStyle(
            // Ngày giờ phát sinh giao dịch xu.
            color: AppColors.resolve(
              context,
              // Ngày giờ phát sinh giao dịch xu.
              CustomerRewardsColors.historyTime,
            ),
          ),
        )
      else
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            // Nền danh sách lịch sử xu.
            color: AppColors.resolve(
              context,
              // Nền danh sách lịch sử xu.
              CustomerRewardsColors.historyBackground,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              for (var i = 0; i < data.entries.length; i++) ...[
                _RewardHistoryRow(entry: data.entries[i]),
                if (i < data.entries.length - 1)
                  Divider(
                    height: 1,
                    // Viền giữa các giao dịch xu.
                    color: AppColors.resolve(
                      context,
                      // Viền giữa các giao dịch xu.
                      CustomerRewardsColors.historyDivider,
                    ),
                  ),
              ],
            ],
          ),
        ),
      if (data.pages > 1)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CustomerPagination(
            page: data.page,
            pages: data.pages,
            onPage: controller.loading || controller.claiming
                ? (_) {}
                : (page) => controller.load(page: page),
          ),
        ),
    ],
  );
}

// Một giao dịch xu có lý do, ngày giờ và dấu cộng/trừ rõ ràng.
/// Một giao dịch cộng hoặc trừ xu.
class _RewardHistoryRow extends StatelessWidget {
  /// Khởi tạo _RewardHistoryRow với các dữ liệu và phụ thuộc được truyền vào.
  const _RewardHistoryRow({required this.entry});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final RewardEntry entry;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Một giao dịch cộng hoặc trừ xu.
  @override
  Widget build(BuildContext context) {
    final vn = entry.timestamp.toUtc().add(const Duration(hours: 7));
    final time =
        '${vn.day.toString().padLeft(2, '0')}/${vn.month.toString().padLeft(2, '0')}/${vn.year} ${vn.hour.toString().padLeft(2, '0')}:${vn.minute.toString().padLeft(2, '0')}';
    final delta = Semantics(
      label: '${entry.credit ? '+' : '−'}${_coins(entry.amount)} xu',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              '${entry.credit ? '+' : '−'}${_coins(entry.amount)}',
              style: TextStyle(
                color: entry.credit
                    // Số xu được cộng và icon cộng.
                    ? AppColors.resolve(
                        context,
                        // Số xu được cộng và icon cộng.
                        CustomerRewardsColors.historyCredit,
                      )
                    // Số xu bị trừ và icon trừ.
                    : CustomerRewardsColors.historyDebit,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 5),
          const _RewardCoin(size: 18),
        ],
      ),
    );
    final detail = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          entry.reason,
          style: TextStyle(
            // Lý do cộng/trừ xu trong lịch sử.
            color: AppColors.resolve(
              context,
              // Lý do cộng/trừ xu trong lịch sử.
              CustomerRewardsColors.historyReason,
            ),
            fontSize: 13,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          time,
          style: TextStyle(
            // Ngày giờ phát sinh giao dịch xu.
            color: AppColors.resolve(
              context,
              // Ngày giờ phát sinh giao dịch xu.
              CustomerRewardsColors.historyTime,
            ),
            fontSize: 11,
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 280 ||
              MediaQuery.textScalerOf(context).scale(14) > 21) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [detail, const SizedBox(height: 6), delta],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: detail),
              const SizedBox(width: 12),
              delta,
            ],
          );
        },
      ),
    );
  }
}

// Đồng xu cùng hình thức Website: nền vàng, hai vòng viền nâu và ký hiệu ₫.
/// Biểu tượng xu theo thiết kế đang dùng của ứng dụng.
class _RewardCoin extends StatelessWidget {
  /// Khởi tạo _RewardCoin với các dữ liệu và phụ thuộc được truyền vào.
  const _RewardCoin({required this.size});
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final double size;
  // ==================== GIAO DIỆN ====================
  /// build: Dựng giao diện Biểu tượng xu theo thiết kế đang dùng của ứng dụng.
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Xu',
    image: true,
    child: Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .08),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Nền vàng của đồng xu, giống Website.
        color: AppColors.resolve(context, CustomerRewardsColors.coinBackground),
        border: Border.all(
          // Hai viền và ký hiệu ₫ của đồng xu, giống Website.
          color: AppColors.resolve(context, CustomerRewardsColors.coinEdge),
          width: size * .06,
        ),
      ),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            // Hai viền và ký hiệu ₫ của đồng xu, giống Website.
            color: AppColors.resolve(context, CustomerRewardsColors.coinEdge),
            width: size * .035,
          ),
        ),
        child: Text(
          '₫',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            // Hai viền và ký hiệu ₫ của đồng xu, giống Website.
            color: AppColors.resolve(context, CustomerRewardsColors.coinEdge),
            fontSize: size * .62,
            fontWeight: FontWeight.w700,
            height: 1,
          ),
        ),
      ),
    ),
  );
}

/// _day: Dựng ô thông tin một ngày trong lịch điểm danh.
String _day(String value) => '${value.substring(8)}/${value.substring(5, 7)}';

/// _coins: Dựng số xu cùng biểu tượng dùng chung.
String _coins(BigInt value) => value.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
  (m) => '${m[1]}.',
);
