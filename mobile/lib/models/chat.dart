// chat.dart — Model hội thoại, tin nhắn và thuốc kèm tư vấn.
import 'dart:math';

/// chatId: Kiểm tra định dạng mã hội thoại hoặc tin nhắn trước khi dùng.
String chatId(dynamic value) {
  if (value is! String ||
      !RegExp(r'^[1-9]\d{0,18}$').hasMatch(value) ||
      BigInt.parse(value) > BigInt.parse('9223372036854775807')) {
    throw const FormatException();
  }
  return value;
}

/// chatText: Kiểm tra nội dung chuỗi của dữ liệu hội thoại.
String chatText(dynamic value) {
  if (value is! String) throw const FormatException();
  return value;
}

/// chatRecord: Yêu cầu bản ghi tin nhắn hoặc hội thoại đúng dạng JSON object.
Map<String, dynamic> chatRecord(dynamic value) {
  if (value is! Map<String, dynamic>) throw const FormatException();
  return value;
}

/// Model ChatProduct dùng cho model hội thoại, tin nhắn và thuốc kèm tư vấn.
class ChatProduct {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo ChatProduct theo cấu trúc model.
  ChatProduct.fromJson(Map<String, dynamic> data)
    : id = data['MaThuoc'] as int,
      name = chatText(data['TenThuoc']),
      image = chatText(data['HinhAnh'] ?? ''),
      unitId = data['MaDonGia'] as int?,
      unit = chatText(data['DonViTinh'] ?? ''),
      quantity = data['SoLuong'] as int? ?? 1,
      price = data['DonGia'] == null
          ? null
          : BigInt.parse(chatText(data['DonGia'])) {
    if (id <= 0 ||
        id > 2147483647 ||
        name.isEmpty ||
        quantity <= 0 ||
        quantity > 2147483647 ||
        (unitId != null && (unitId! <= 0 || unitId! > 2147483647)) ||
        (price != null && price! < BigInt.zero)) {
      throw const FormatException();
    }
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final int id, quantity;
  final int? unitId;
  final String name, image, unit;
  final BigInt? price;
}

/// Model ChatThread dùng cho model hội thoại, tin nhắn và thuốc kèm tư vấn.
class ChatThread {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo ChatThread theo cấu trúc model.
  ChatThread.fromJson(Map<String, dynamic> data)
    : id = chatId(data['id']),
      status = data['status'] as int,
      assigned = data['assigned'] == null ? null : chatId(data['assigned']),
      name = chatText(
        data['customer'] == null ? '' : chatRecord(data['customer'])['HoTen'],
      ),
      phone = chatText(
        data['customer'] == null ? '' : chatRecord(data['customer'])['SDT'],
      ) {
    if (![0, 1, 2].contains(status)) throw const FormatException();
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String id, name, phone;
  final String? assigned;
  final int status;
}

/// Model ChatMessage dùng cho model hội thoại, tin nhắn và thuốc kèm tư vấn.
class ChatMessage {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo ChatMessage theo cấu trúc model.
  ChatMessage.fromJson(Map<String, dynamic> data, {bool ai = false})
    : id = chatId(data['id']),
      threadId = chatId(data['thread_id']),
      role = ai
          ? chatText(data['role'])
          : (data['role'] == 1 ? 'DUOC_SI' : 'KHACH_HANG'),
      kind = ai ? 'ai' : chatText(data['kind']),
      text = chatText(data['text'] ?? ''),
      image = chatText(data['url'] ?? ''),
      at = DateTime.parse(chatText(data['at'])),
      products = ((data[ai ? 'products' : 'items'] ?? []) as List)
          .map((value) => ChatProduct.fromJson(chatRecord(value)))
          .toList(growable: false) {
    if ((!ai && ![0, 1].contains(data['role'])) ||
        !['DUOC_SI', 'KHACH_HANG', 'AI'].contains(role) ||
        !['ai', 'text', 'image', 'product', 'offer'].contains(kind) ||
        (kind == 'image' && image.isEmpty) ||
        (['offer', 'product'].contains(kind) && products.isEmpty)) {
      throw const FormatException();
    }
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final String id, threadId, role, kind, text, image;
  final DateTime at;
  final List<ChatProduct> products;
}

/// Model ChatHistory dùng cho model hội thoại, tin nhắn và thuốc kèm tư vấn.
class ChatHistory {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo ChatHistory theo cấu trúc model.
  ChatHistory.fromJson(Map<String, dynamic> data, {bool ai = false})
    : items = (data['items'] as List)
          .map((value) => ChatMessage.fromJson(chatRecord(value), ai: ai))
          .toList(),
      hasMore = data['has_more'] as bool,
      thread = data['thread'] == null
          ? null
          : ChatThread.fromJson(chatRecord(data['thread']));
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final List<ChatMessage> items;
  final bool hasMore;
  final ChatThread? thread;
}

/// Model ChatQueue dùng cho model hội thoại, tin nhắn và thuốc kèm tư vấn.
class ChatQueue {
  /// Đọc, kiểm tra dữ liệu đầu vào và khởi tạo ChatQueue theo cấu trúc model.
  ChatQueue.fromJson(Map<String, dynamic> data)
    : items = (data['items'] as List)
          .map((value) => ChatThread.fromJson(chatRecord(value)))
          .toList(),
      total = data['total'] as int,
      page = data['page'] as int {
    if (total < 0 || page < 1 || data['per_page'] != 20) {
      throw const FormatException();
    }
  }
  // ==================== DỮ LIỆU VÀ TRẠNG THÁI ====================
  final List<ChatThread> items;
  final int total, page;
}

/// chatRequestId: Tạo mã yêu cầu cho tin nhắn để đối chiếu gửi lặp.
String chatRequestId() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
