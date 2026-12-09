import 'dart:async';
import 'dart:convert';

import 'package:lan_yen_pharmacy/core/network/api_client.dart';

class ProvinceStub implements ApiTransport {
  final requests = <Uri>[];
  bool fail = false;
  Completer<void>? firstWard;
  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers, {
    Map<String, dynamic>? body,
  }) async {
    if (uri.origin != 'https://provinces.open-api.vn' ||
        method != 'GET' ||
        headers.containsKey('Authorization') ||
        body != null) {
      throw StateError('Public API leaked credentials or body');
    }
    requests.add(uri);
    if (fail) return const ApiResponse(503, '{}');
    final isList = uri.path.endsWith('/p/');
    final code = isList ? 0 : int.parse(uri.path.split('/').last);
    if (code == 46 && firstWard != null) await firstWard!.future;
    return ApiResponse(
      200,
      jsonEncode(
        isList
            ? [
                {'code': 46, 'name': 'Thành phố Huế'},
                {'code': 1, 'name': 'Thành phố Hà Nội'},
              ]
            : {
                'code': code,
                'wards': [
                  {
                    'code': code == 46 ? 19807 : 1,
                    'name': code == 46 ? 'Phường Vỹ Dạ' : 'Phường Ba Đình',
                    'province_code': code,
                  },
                ],
              },
      ),
    );
  }

  @override
  void close() {}
}
