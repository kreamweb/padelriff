import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padelriff/app.dart';

void main() {
  testWidgets('shows the localized welcome text', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('it')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(const ProviderScope(child: PadelRiffApp()));
    await tester.pumpAndSettle();

    expect(find.text('PadelRiff'), findsOneWidget);
    expect(find.textContaining('partite di padel'), findsOneWidget);
  });
}
