import 'package:bhakti/app/app.dart';
import 'package:bhakti/core/config/app_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows Marathi home placeholder by default', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: BhaktiApp()));
    await tester.pumpAndSettle();
    expect(find.text('आजचा दिवस'), findsOneWidget);
  });

  test('Flavor.parse falls back to dev', () {
    expect(Flavor.parse('prod'), Flavor.prod);
    expect(Flavor.parse('nonsense'), Flavor.dev);
  });
}
