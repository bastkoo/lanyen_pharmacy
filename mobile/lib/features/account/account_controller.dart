import 'package:flutter/foundation.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../models/checkout.dart';
import '../../models/address_location.dart';
import '../auth/auth_controller.dart';

class AccountController extends ChangeNotifier {
  AccountController(this.auth) : owner = auth.user!.id;
  final AuthController auth;
  late final AccountApi api = AccountApi(auth.api, isCurrent: () => active);
  final int owner;
  BigInt? balance;
  String? error;
  bool loading = false, _disposed = false;
  bool get active =>
      !_disposed &&
      auth.user?.id == owner &&
      auth.stage == AuthStage.authenticated;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    if (!active || loading) return;
    loading = true;
    error = null;
    _emit();
    try {
      final result = await api.read();
      if (!active || result.user.id != owner) return;
      balance = result.balance;
      auth.acceptProfile(result.user);
    } on ApiException catch (failure) {
      if (active) error = accountError(failure);
    } finally {
      loading = false;
      _emit();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class ProfileController extends ChangeNotifier {
  ProfileController(this.auth)
    : owner = auth.user!.id,
      avatar = auth.user!.avatar;
  final AuthController auth;
  late final AccountApi api = AccountApi(auth.api, isCurrent: () => active);
  final int owner;
  String? avatar, error;
  UploadImage? image;
  bool busy = false, uncertain = false, _disposed = false;
  bool get active =>
      !_disposed &&
      auth.user?.id == owner &&
      auth.stage == AuthStage.authenticated;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  void selectImage(UploadImage value) {
    if (busy || uncertain) return;
    image = value;
    error = null;
    _emit();
  }

  void removeImage() {
    if (!busy && !uncertain) {
      avatar = null;
      image = null;
      _emit();
    }
  }

  Future<bool> save(String name) async {
    if (!active || busy || uncertain) return false;
    error = AuthController.validateName(name);
    if (error != null) {
      _emit();
      return false;
    }
    busy = true;
    _emit();
    try {
      final selected = image;
      if (selected != null) {
        avatar = await api.uploadAvatar(selected);
        if (!active) return false;
        image = null;
      }
      final user = await api.saveProfile(name.trim(), avatar);
      return active && auth.acceptProfile(user);
    } on ApiException catch (failure) {
      if (active) {
        uncertain = failure.status == null || (failure.status ?? 0) >= 500;
        error = uncertain
            ? 'Chưa xác định được kết quả lưu. Hãy kiểm tra lại hồ sơ trước khi thử tiếp.'
            : accountError(failure);
      }
      return false;
    } finally {
      busy = false;
      _emit();
    }
  }

  Future<bool> reload() async {
    if (!active || busy) return false;
    busy = true;
    _emit();
    try {
      final result = await api.read();
      if (!active || result.user.id != owner) return false;
      auth.acceptProfile(result.user);
      uncertain = false;
      error = null;
      return true;
    } on ApiException catch (failure) {
      if (active) error = accountError(failure);
      return false;
    } finally {
      busy = false;
      _emit();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class AddressLocationController extends ChangeNotifier {
  AddressLocationController(this.api, {this.city = '', this.ward = ''});
  final ProvinceApi api;
  List<AddressLocation> provinces = [], wards = [];
  String city, ward;
  bool loading = false, loadingWards = false, _disposed = false;
  String? error;
  int _version = 0;
  bool get canSave =>
      !loading && !loadingWards && city.isNotEmpty && ward.isNotEmpty;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    if (_disposed || loading) return;
    loading = true;
    error = null;
    _emit();
    try {
      final result = await api.provinces();
      if (_disposed) return;
      provinces = result;
      final current = provinces.where((p) => p.name == city).firstOrNull;
      if (current != null) await selectProvince(current, keepWard: true);
    } on ApiException {
      if (!_disposed) {
        error = 'Chưa tải được danh sách tỉnh/thành phố. Vui lòng thử lại.';
      }
    } finally {
      loading = false;
      _emit();
    }
  }

  Future<void> selectProvince(
    AddressLocation selected, {
    bool keepWard = false,
  }) async {
    if (_disposed) return;
    final version = ++_version;
    city = selected.name;
    if (!keepWard) ward = '';
    wards = [];
    loadingWards = true;
    error = null;
    _emit();
    try {
      final result = await api.wards(selected.code);
      if (_disposed || version != _version) return;
      wards = result;
    } on ApiException {
      if (!_disposed && version == _version) {
        error = 'Chưa tải được phường/xã. Vui lòng thử lại.';
      }
    } finally {
      if (version == _version) {
        loadingWards = false;
        _emit();
      }
    }
  }

  Future<void> retry() async {
    final current = provinces.where((p) => p.name == city).firstOrNull;
    if (current == null) {
      await load();
    } else {
      await selectProvince(current, keepWard: true);
    }
  }

  void selectWard(AddressLocation value) {
    if (!_disposed && wards.any((w) => w.code == value.code)) {
      ward = value.name;
      _emit();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    ++_version;
    super.dispose();
  }
}

class AddressBookController extends ChangeNotifier {
  AddressBookController(this.api);
  final AccountApi api;
  List<DeliveryAddress> items = [];
  bool loading = false, busy = false, uncertain = false, _disposed = false;
  String? error;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<bool> load() async {
    if (_disposed || loading) return false;
    loading = true;
    error = null;
    _emit();
    try {
      final result = await api.addresses();
      if (_disposed) return false;
      items = result;
      uncertain = false;
      return true;
    } on ApiException catch (failure) {
      if (!_disposed) error = accountError(failure);
      return false;
    } finally {
      loading = false;
      _emit();
    }
  }

  Future<bool> write(Future<void> Function() action) async {
    if (_disposed || busy || loading || uncertain) return false;
    busy = true;
    error = null;
    _emit();
    try {
      await action();
      if (_disposed) return false;
      final refreshed = await load();
      if (!refreshed) error = 'Thay đổi đã được lưu. Chưa tải lại được địa chỉ; vui lòng tải lại để kiểm tra.';
      return true;
    } on ApiException catch (failure) {
      if (!_disposed) {
        uncertain = failure.status == null || (failure.status ?? 0) >= 500;
        error = uncertain
            ? 'Chưa xác định được kết quả. Vui lòng tải lại địa chỉ trước khi thao tác tiếp.'
            : accountError(failure);
      }
      return false;
    } finally {
      busy = false;
      _emit();
    }
  }

  Future<bool> save(Map<String, dynamic> values, {String? id}) =>
      write(() => api.saveAddress(values, id: id));
  Future<bool> delete(String id) => write(() => api.deleteAddress(id));
  Future<bool> primary(String id) => write(() => api.makePrimary(id));
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

String accountError(ApiException failure) => switch (failure.code) {
  'ADDRESS_NOT_FOUND' =>
    'Địa chỉ không còn tồn tại. Vui lòng tải lại danh sách.',
  'ADDRESS_IN_USE' => 'Địa chỉ đang được sử dụng và chưa thể xóa.',
  'IMAGE_TOO_LARGE' => 'Chọn ảnh có dung lượng tối đa 5 MB.',
  'UNSUPPORTED_IMAGE_FORMAT' ||
  'IMAGE_MIME_MISMATCH' ||
  'INVALID_IMAGE' => 'Chọn ảnh JPEG, PNG hoặc WebP hợp lệ.',
  'CLOUDINARY_NOT_CONFIGURED' || 'CLOUDINARY_UNAVAILABLE' =>
    'Chưa tải được ảnh. Vui lòng thử lại khi dịch vụ sẵn sàng.',
  'INVALID_REQUEST' =>
    'Thông tin chưa hợp lệ. Vui lòng kiểm tra lại các trường.',
  _ => failure.message,
};
