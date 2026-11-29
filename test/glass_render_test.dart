import 'package:flutter_test/flutter_test.dart';

import 'support/glass_pixels.dart';

void main() {
  testWidgets(
    'both glass rims refract live pixels and the rail transmits sharp detail',
    verifyNavOptics,
  );
  testWidgets('fractional desktop DPI keeps both glass layers smooth', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1.25;
    addTearDown(tester.view.resetDevicePixelRatio);
    await verifyNavOptics(tester);
  });
}
