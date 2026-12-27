import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:fixtn/main.dart';
import 'package:fixtn/state/app_state.dart';

void main() {
  testWidgets('FixTn démarre sur l\'écran d\'accueil', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const FixTnApp(),
      ),
    );
    expect(find.text('FixTn'), findsWidgets);
    expect(find.text('Signalez en une minute'), findsOneWidget);
  });
}
