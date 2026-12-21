import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openstrap_edge/ui2/profile/fitbit_air_screen.dart';

void main() {
  testWidgets('the Air screen opens without a device, a permission prompt, or fake data',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FitbitAirScreen()));
    expect(find.text('Fitbit Air (experimental)'), findsOneWidget);
    expect(find.text('Detect paired Air'), findsOneWidget);
    expect(find.text('Paired Air found'), findsNothing);
    expect(find.text('No paired Air found'), findsNothing);
    expect(find.text('Last battery reading'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Read or refresh health records'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Read or refresh health records'), findsOneWidget);
    expect(find.text('No Google Health records found'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
