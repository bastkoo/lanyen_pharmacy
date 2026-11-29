// Whole-app browser fixture; HTTP requests go only to the isolated local server.
import 'package:flutter/widgets.dart';
import 'package:flutter/semantics.dart';
import 'package:lan_yen_pharmacy/app/app.dart';
import 'package:lan_yen_pharmacy/core/network/api.dart';
import 'package:lan_yen_pharmacy/core/network/api_client.dart';
import 'package:lan_yen_pharmacy/core/storage/session_storage.dart';
import 'package:lan_yen_pharmacy/core/storage/guest_cart_storage.dart';
import 'package:lan_yen_pharmacy/models/auth_session.dart';
import 'package:lan_yen_pharmacy/features/auth/auth_controller.dart';

late SemanticsHandle fixtureSemantics;
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  fixtureSemantics = SemanticsBinding.instance.ensureSemantics();
  final session = SessionStorage(store: MemoryTokenStore());
  await session.save(
    const TokenPair('isolated-fixture-access', 'isolated-fixture-refresh'),
  );
  final auth = AuthController(
    api: AuthApi(
      ApiClient(baseUrl: '${Uri.base.origin}/api', session: session),
    ),
    guestCart: GuestCartStorage(MemoryTokenStore()),
    checkoutStore: MemoryTokenStore(),
  );
  runApp(PharmacyApp(controller: auth));
}
