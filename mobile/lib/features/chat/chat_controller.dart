// chat_controller.dart — Trạng thái hội thoại, hộp thư và số tin chưa đọc theo phiên.
import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/constants/app_roles.dart';
import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../models/chat.dart';
import '../auth/auth_controller.dart';

/// chatError: Chuyển lỗi tư vấn hoặc gửi tin thành thông báo tiếng Việt.
String chatError(ApiException error) => switch (error.code) {
  'CHAT_NOT_FOUND' || 'CHAT_ALREADY_CLAIMED' => 'Cuộc trò chuyện đã được tiếp nhận hoặc không còn khả dụng. Hãy trở về hộp thư.',
  'CHAT_NOT_ASSIGNED' =>
    'Bạn cần tiếp nhận cuộc trò chuyện trước khi gửi tin nhắn.',
  'AI_NOT_CONFIGURED' =>
    'Trợ lý AI chưa được cấu hình. Bạn có thể chuyển sang hỏi dược sĩ.',
  'AI_UNAVAILABLE' ||
  'AI_RATE_LIMITED' => 'AI đang bận. Vui lòng thử lại sau hoặc hỏi dược sĩ.',
  'OUT_OF_STOCK' => 'Sản phẩm hiện không đủ hàng. Vui lòng chọn lại số lượng.',
  'CHAT_REQUEST_CHANGED' || 'AI_REQUEST_CHANGED' =>
    'Nội dung yêu cầu đã thay đổi. Vui lòng tải lại hội thoại.',
  _ => error.message,
};

/// Controller quản lý dữ liệu, thao tác bất đồng bộ và thông báo trạng thái cho trạng thái hội thoại, hộp thư và số tin chưa đọc theo phiên.
class CustomerUnreadController extends ChangeNotifier
    with WidgetsBindingObserver {
  /// Khởi tạo CustomerUnreadController với các dữ liệu và phụ thuộc được truyền vào.
  CustomerUnreadController(this.auth) : api = ChatApi(auth.api) {
    auth.addListener(_changed);
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_foreground) load();
    });
    _changed();
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;
  final ChatApi api;
  Timer? _timer;
  int? count;
  int _version = 0;
  bool _disposed = false, _loading = false, _foreground = true;

  /// _owner: Lấy mã tài khoản đang làm chủ dữ liệu hội thoại.
  int? get _owner =>
      auth.stage == AuthStage.authenticated &&
          auth.user?.role == AppRole.customer
      ? auth.user?.id
      : null;

  /// _changed: Đồng bộ dữ liệu hoặc trạng thái sau thay đổi của nguồn đang lắng nghe.
  void _changed() {
    _version++;
    count = null;
    _loading = false;
    if (!_disposed) notifyListeners();
    load();
  }

  /// load: Tải dữ liệu của chức năng, quản lý trạng thái chờ và bỏ kết quả không còn phù hợp.
  Future<void> load() async {
    final owner = _owner, version = _version;
    if (_disposed || owner == null || _loading) return;
    _loading = true;
    try {
      final value = await api.unread();
      if (!_disposed && owner == _owner && version == _version) count = value;
    } on ApiException {
      if (!_disposed && version == _version) count = null;
    } finally {
      if (!_disposed && version == _version) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  /// didChangeAppLifecycleState: Xử lý đổi vòng đời ứng dụng để dừng hoặc làm mới dữ liệu phù hợp.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) load();
  }

  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    _disposed = true;
    _version++;
    _timer?.cancel();
    auth.removeListener(_changed);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

/// Controller quản lý dữ liệu, thao tác bất đồng bộ và thông báo trạng thái cho trạng thái hội thoại, hộp thư và số tin chưa đọc theo phiên.
class ChatController extends ChangeNotifier {
  /// Khởi tạo ChatController với các dữ liệu và phụ thuộc được truyền vào.
  ChatController(
    this.auth, {
    this.employee = false,
    ChatThread? initial,
    this.ai = false,
  }) : owner = auth.user!.id,
       api = ChatApi(auth.api),
       thread = initial {
    auth.addListener(_sessionChanged);
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;
  final int owner;
  final bool employee;
  final ChatApi api;
  ChatThread? thread;
  bool ai, loading = false, busy = false, hasMore = false, unavailable = false;
  bool _disposed = false, _accessDenied = false;
  int _version = 0;
  String? error;
  List<ChatMessage> messages = [];
  Map<String, dynamic>? pending;

  /// active: Kiểm tra đối tượng còn hoạt động và thuộc đúng phiên, tài khoản hiện tại.
  bool get active =>
      !_disposed &&
      !_accessDenied &&
      auth.stage == AuthStage.authenticated &&
      auth.user?.id == owner &&
      auth.user?.role == (employee ? AppRole.employee : AppRole.customer);

  /// assigned: Kiểm tra hội thoại đã được gán cho dược sĩ hiện tại.
  bool get assigned => thread?.status == 1 && thread?.assigned == '$owner';

  /// canSend: Kiểm tra phiên, quyền và trạng thái hội thoại trước khi cho gửi tin.
  bool get canSend => active && !unavailable && (!employee || assigned);

  /// _emit: Thông báo thay đổi cho giao diện nếu đối tượng chưa bị dispose.
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  /// _sessionChanged: Dọn dữ liệu hoặc vô hiệu tác vụ cũ khi phiên hay tài khoản thay đổi.
  void _sessionChanged() {
    if (active) return;
    _version++;
    messages = [];
    thread = null;
    pending = null;
    error = null;
    unavailable = true;
    _emit();
  }

  /// _failure: Chuyển lỗi tác vụ thành trạng thái lỗi hoặc cập nhật phiên.
  void _failure(ApiException failure) {
    error = chatError(failure);
    if ([401, 403, 404].contains(failure.status)) {
      if ([401, 403].contains(failure.status)) _accessDenied = true;
      unavailable = true;
      messages = [];
      pending = null;
    }
  }

  /// _merge: Ghép tin mới với lịch sử đang có, tránh lặp mã tin nhắn.
  void _merge(List<ChatMessage> values) {
    final all = {
      for (final message in messages) message.id: message,
      for (final message in values) message.id: message,
    };
    messages = all.values.toList()
      ..sort((a, b) => BigInt.parse(a.id).compareTo(BigInt.parse(b.id)));
  }

  /// load: Tải dữ liệu của chức năng, quản lý trạng thái chờ và bỏ kết quả không còn phù hợp.
  Future<void> load({bool older = false}) async {
    if (!active ||
        loading ||
        unavailable ||
        (older && (messages.isEmpty || !hasMore))) {
      return;
    }
    final version = _version;
    loading = true;
    error = null;
    _emit();
    try {
      final page = await api.history(
        threadId: employee ? thread!.id : null,
        ai: ai,
        before: older ? messages.first.id : null,
      );
      if (!active || version != _version) return;
      if (!older) thread = page.thread ?? thread;
      if (older || messages.length <= 50) hasMore = page.hasMore;
      _merge(page.items);
      if (!ai && messages.isNotEmpty && (!employee || assigned)) {
        await api.read(
          messages.last.id,
          threadId: employee ? thread!.id : null,
        );
      }
    } on ApiException catch (failure) {
      if (active && version == _version) _failure(failure);
    } finally {
      if (!_disposed && version == _version) {
        loading = false;
        _emit();
      }
    }
  }

  /// switchChannel: Đổi kênh AI hoặc dược sĩ và làm mới lịch sử tương ứng.
  Future<void> switchChannel() async {
    if (employee || busy || pending != null || !active) return;
    _version++;
    ai = !ai;
    messages = [];
    thread = null;
    unavailable = false;
    loading = false;
    hasMore = false;
    error = null;
    _emit();
    await load();
  }

  /// send: Gửi dữ liệu theo giao thức và trạng thái của chức năng hiện tại.
  Future<bool> send(Map<String, dynamic> content) async {
    if (!canSend || busy) return false;
    pending ??= {'request_id': chatRequestId(), ...content};
    final version = _version;
    busy = true;
    error = null;
    _emit();
    try {
      final sent = await api.send(
        pending!,
        threadId: employee ? thread!.id : null,
        ai: ai,
      );
      if (!active || version != _version) return false;
      _merge(sent);
      pending = null;
      return true;
    } on ApiException catch (failure) {
      if (active && version == _version) {
        _failure(failure);
        if ((failure.status != null && failure.status! < 500) ||
            [
              'AI_NOT_CONFIGURED',
              'AI_UNAVAILABLE',
              'AI_RATE_LIMITED',
            ].contains(failure.code)) {
          pending = null;
        }
        if (pending != null) {
          error =
              '${error!}\nChưa xác định được kết quả gửi. Nhấn Gửi lại để đối chiếu cùng yêu cầu, tránh trùng tin.';
        }
      }
      return false;
    } finally {
      if (!_disposed && version == _version) {
        busy = false;
        _emit();
      }
    }
  }

  /// sendImage: Gửi ảnh qua transport hoặc hội thoại với định dạng đã chọn.
  Future<bool> sendImage(UploadImage image) async {
    if (!canSend || busy || pending != null || ai) return false;
    final version = _version;
    busy = true;
    error = null;
    _emit();
    String? url;
    try {
      url = await api.upload(image, threadId: employee ? thread!.id : null);
    } on ApiException catch (failure) {
      if (active && version == _version) _failure(failure);
    } finally {
      if (!_disposed && version == _version) {
        busy = false;
        _emit();
      }
    }
    if (url == null || !active || version != _version) return false;
    return send({'kind': 'image', 'url': url});
  }

  /// claim: Thực hiện tiếp nhận hội thoại hoặc nhận xu theo chức năng hiện tại.
  Future<bool> claim({bool finish = false}) async {
    if (!active ||
        busy ||
        !employee ||
        unavailable ||
        (finish && (!assigned || pending != null))) {
      return false;
    }
    final version = _version;
    busy = true;
    error = null;
    _emit();
    try {
      final value = await api.claim(thread!.id, finish: finish);
      if (!active || version != _version) return false;
      thread = value;
      if (finish) unavailable = true;
      return true;
    } on ApiException catch (failure) {
      if (active && version == _version) _failure(failure);
      return false;
    } finally {
      if (!_disposed && version == _version) {
        busy = false;
        _emit();
      }
    }
  }

  /// showError: Đưa lỗi tác vụ lên giao diện qua state của controller.
  void showError(String value) {
    if (active) {
      error = value;
      _emit();
    }
  }

  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    _disposed = true;
    _version++;
    auth.removeListener(_sessionChanged);
    super.dispose();
  }
}

// Hộp thư và huy hiệu dùng chung; chỉ polling khi ứng dụng ở tiền cảnh.
/// Controller quản lý dữ liệu, thao tác bất đồng bộ và thông báo trạng thái cho trạng thái hội thoại, hộp thư và số tin chưa đọc theo phiên.
class ChatInboxController extends ChangeNotifier with WidgetsBindingObserver {
  /// Khởi tạo ChatInboxController với các dữ liệu và phụ thuộc được truyền vào.
  ChatInboxController(this.auth)
    : owner = auth.user!.id,
      api = ChatApi(auth.api) {
    auth.addListener(_sessionChanged);
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_foreground) refresh(poll: true);
    });
    refresh();
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final AuthController auth;
  final ChatApi api;
  final int owner;
  Timer? _timer;
  bool _foreground = true,
      _disposed = false,
      _denied = false,
      loading = false,
      _countLoading = false,
      watching = false;
  int _version = 0;
  int? count;
  int page = 0, total = 0;
  String search = '';
  String? error;
  List<ChatThread> threads = [];

  /// active: Kiểm tra đối tượng còn hoạt động và thuộc đúng phiên, tài khoản hiện tại.
  bool get active =>
      !_disposed &&
      !_denied &&
      auth.stage == AuthStage.authenticated &&
      auth.user?.id == owner &&
      auth.user?.role == AppRole.employee;

  /// hasMore: Kiểm tra còn trang dữ liệu tiếp theo có thể tải.
  bool get hasMore => page * 20 < total;

  /// _emit: Thông báo thay đổi cho giao diện nếu đối tượng chưa bị dispose.
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  /// _sessionChanged: Dọn dữ liệu hoặc vô hiệu tác vụ cũ khi phiên hay tài khoản thay đổi.
  void _sessionChanged() {
    if (active) return;
    _version++;
    threads = [];
    count = null;
    error = null;
    _timer?.cancel();
    _emit();
  }

  /// didChangeAppLifecycleState: Xử lý đổi vòng đời ứng dụng để dừng hoặc làm mới dữ liệu phù hợp.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) refresh();
  }

  /// refresh: Làm mới dữ liệu hiện tại và đồng bộ giao diện sau khi hoàn tất.
  Future<void> refresh({bool poll = false}) async {
    await Future.wait([
      loadCount(),
      if (watching && (!poll || page <= 1)) load(silent: poll),
    ]);
  }

  /// loadCount: Lấy số tin chưa đọc của hộp thư.
  Future<void> loadCount() async {
    if (!active || _countLoading) return;
    _countLoading = true;
    try {
      final value = await api.unread(employee: true);
      if (active) count = value;
    } on ApiException catch (failure) {
      if (active) {
        count = null;
        if ([401, 403].contains(failure.status)) {
          _denied = true;
          _version++;
          loading = false;
          _timer?.cancel();
          threads = [];
          error = chatError(failure);
        }
      }
    } finally {
      _countLoading = false;
      _emit();
    }
  }

  /// load: Tải dữ liệu của chức năng, quản lý trạng thái chờ và bỏ kết quả không còn phù hợp.
  Future<void> load({bool more = false, bool silent = false}) async {
    if (!active || loading || (more && !hasMore)) return;
    final version = _version, next = more ? page + 1 : 1;
    loading = true;
    if (!silent) {
      error = null;
      _emit();
    }
    try {
      final result = await api.queue(search: search, page: next);
      if (!active || version != _version) return;
      final changed = page != result.page || total != result.total ||
          threads.length != result.items.length ||
          threads.asMap().entries.any((entry) =>
              entry.key >= result.items.length ||
              entry.value.id != result.items[entry.key].id ||
              entry.value.name != result.items[entry.key].name ||
              entry.value.phone != result.items[entry.key].phone ||
              entry.value.status != result.items[entry.key].status ||
              entry.value.assigned != result.items[entry.key].assigned);
      threads = more ? [...threads, ...result.items] : result.items;
      page = result.page;
      total = result.total;
      if (silent && !changed) return;
    } on ApiException catch (failure) {
      if (active && version == _version) {
        error = chatError(failure);
        if ([401, 403].contains(failure.status)) {
          _denied = true;
          _version++;
          loading = false;
          _timer?.cancel();
          threads = [];
          count = null;
          _emit();
        }
      }
    } finally {
      if (!_disposed && version == _version) {
        loading = false;
        if (!silent || error != null) _emit();
      }
    }
  }

  /// searchFor: Áp từ khóa và tải lại danh sách theo tìm kiếm mới.
  Future<void> searchFor(String value) async {
    _version++;
    search = value.trim();
    loading = false;
    threads = [];
    page = 0;
    await load();
  }

  // ==================== VÒNG ĐỜI ====================
  /// dispose: Hủy listener, controller, timer hoặc tài nguyên mà đối tượng đang sở hữu.
  @override
  void dispose() {
    _disposed = true;
    _version++;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    auth.removeListener(_sessionChanged);
    super.dispose();
  }
}
