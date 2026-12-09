import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lan_yen_pharmacy/core/network/api.dart';
import 'package:lan_yen_pharmacy/features/account/account_controller.dart';

import 'province_test_support.dart';

void main() {
  test('public location API caches safe requests and late wards cannot replace another province', () async {
    final transport = ProvinceStub()..firstWard = Completer<void>();
    final api = ProvinceApi(transport: transport);
    final controller = AddressLocationController(api);
    addTearDown(controller.dispose);
    await controller.load();
    final old = controller.selectProvince(controller.provinces[0]);
    await controller.selectProvince(controller.provinces[1]);
    controller.selectWard(controller.wards.single);
    transport.firstWard!.complete();
    await old;
    expect(controller.city, 'Thành phố Hà Nội');
    expect(controller.ward, 'Phường Ba Đình');
    expect(controller.wards.single.code, 1);
    expect(controller.canSave, true);
    await api.provinces();
    expect(
      transport.requests.where((uri) => uri.path.endsWith('/p/')).length,
      1,
    );
    expect(transport.requests.last.queryParameters, {'depth': '2'});
  });
  test(
    'new address cannot save after lookup failure; legacy address is preserved',
    () async {
      final transport = ProvinceStub()..fail = true;
      final api = ProvinceApi(transport: transport);
      final fresh = AddressLocationController(api);
      addTearDown(fresh.dispose);
      await fresh.load();
      expect(fresh.error, isNotNull);
      expect(fresh.canSave, false);
      final saved = AddressLocationController(
        api,
        city: 'Tỉnh đã lưu',
        ward: 'Xã đã lưu',
      );
      addTearDown(saved.dispose);
      await saved.load();
      expect(saved.city, 'Tỉnh đã lưu');
      expect(saved.ward, 'Xã đã lưu');
      expect(saved.canSave, true);
      transport.fail = false;
      await fresh.retry();
      await fresh.selectProvince(fresh.provinces.first);
      expect(fresh.ward, isEmpty);
      expect(fresh.canSave, false);
      fresh.selectWard(fresh.wards.single);
      expect(fresh.canSave, true);
    },
  );
}
