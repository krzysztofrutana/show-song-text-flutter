import 'package:flutter_test/flutter_test.dart';

import 'flows/app_flows.dart';
import 'flows/flow_harness.dart';

/// The user flows in a widget test, with faked platform plugins - run by
/// `flutter test` and the CI. The same flows run on a device in
/// `integration_test/app_test.dart`.
void main() {
  setUpAll(() => FlowHarness.setUpAll(onDevice: false));
  tearDownAll(FlowHarness.tearDownAll);

  defineAppFlows();
}
