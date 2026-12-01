import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/constants/app_roles.dart';
import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../models/chat.dart';
import '../auth/auth_controller.dart';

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

class CustomerUnreadController extends ChangeNotifier
    with WidgetsBindingObserver {
  CustomerUnreadController(this.auth) : api = ChatApi(auth.api) {
    auth.addListener(_changed);
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_foreground) load();
    });
    _changed();
  }
  final AuthController auth;
  final ChatApi api;
  Timer? _timer;
  int? count;
  int _version = 0;
  bool _disposed = false, _loading = false, _foreground = true;
  int? get _owner =>
      auth.stage == AuthStage.authenticated &&
          auth.user?.role == AppRole.customer
      ? auth.user?.id
      : null;
  void _changed() {
    _version++;
    count = null;
    _loading = false;
    if (!_disposed) notifyListeners();
    load();
  }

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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) load();
  }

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

class ChatController extends ChangeNotifier {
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
  bool get active =>
      !_disposed &&
      !_accessDenied &&
      auth.stage == AuthStage.authenticated &&
      auth.user?.id == owner &&
      auth.user?.role == (employee ? AppRole.employee : AppRole.customer);
  bool get assigned => thread?.status == 1 && thread?.assigned == '$owner';
  bool get canSend => active && !unavailable && (!employee || assigned);
  void _emit() {
    if (!_disposed) notifyListeners();
  }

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

  void _failure(ApiException failure) {
    error = chatError(failure);
    if ([401, 403, 404].contains(failure.status)) {
      if ([401, 403].contains(failure.status)) _accessDenied = true;
      unavailable = true;
      messages = [];
      pending = null;
    }
  }

  void _merge(List<ChatMessage> values) {
    final all = {
      for (final message in messages) message.id: message,
      for (final message in values) message.id: message,
    };
    messages = all.values.toList()
      ..sort((a, b) => BigInt.parse(a.id).compareTo(BigInt.parse(b.id)));
  }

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

  void showError(String value) {
    if (active) {
      error = value;
      _emit();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _version++;
    auth.removeListener(_sessionChanged);
    super.dispose();
  }
}

// Hộp thư và huy hiệu dùng chung; chỉ polling khi ứng dụng ở tiền cảnh.
class ChatInboxController extends ChangeNotifier with WidgetsBindingObserver {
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
  bool get active =>
      !_disposed &&
      !_denied &&
      auth.stage == AuthStage.authenticated &&
      auth.user?.id == owner &&
      auth.user?.role == AppRole.employee;
  bool get hasMore => page * 20 < total;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  void _sessionChanged() {
    if (active) return;
    _version++;
    threads = [];
    count = null;
    error = null;
    _timer?.cancel();
    _emit();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) refresh();
  }

  Future<void> refresh({bool poll = false}) async {
    await Future.wait([
      loadCount(),
      if (watching && (!poll || page <= 1)) load(),
    ]);
  }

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

  Future<void> load({bool more = false}) async {
    if (!active || loading || (more && !hasMore)) return;
    final version = _version, next = more ? page + 1 : 1;
    loading = true;
    error = null;
    _emit();
    try {
      final result = await api.queue(search: search, page: next);
      if (!active || version != _version) return;
      threads = more ? [...threads, ...result.items] : result.items;
      page = result.page;
      total = result.total;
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
        _emit();
      }
    }
  }

  Future<void> searchFor(String value) async {
    _version++;
    search = value.trim();
    loading = false;
    threads = [];
    page = 0;
    await load();
  }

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
