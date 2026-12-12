import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/flows/app_flows.dart';
import '../test/flows/flow_harness.dart';

/// The user flows on an emulator or a device, with the real platform plugins
/// (full screen, wakelock, connectivity, path provider). The library and the
/// settings are kept in memory, so the data stored on the device is not
/// touched.
///
/// Run: `flutter test integration_test --no-uninstall -d <device id>` - without
/// `--no-uninstall` Flutter removes the app and its stored data afterwards.
/// The CI has no device -
/// it runs the same flows in `test/app_flow_test.dart`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => FlowHarness.setUpAll(onDevice: true));
  tearDownAll(FlowHarness.tearDownAll);

  defineAppFlows();
}
