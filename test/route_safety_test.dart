import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fuodz/utils/route_safety.dart';

/// SHARED RIDES (driver) — regression for the pilot "accept returns to the
/// online home screen" bug (2026-12-12). `Navigator.pop()` removes the TOP
/// route; an offer sheet that closed after another route had been pushed above
/// it popped that route (e.g. the Shared Trip page) instead of itself.
/// closeOwnRoute must close only the route owning the context.
void main() {
  late GlobalKey<NavigatorState> navKey;
  late BuildContext sheetContext;

  Future<Future<Object?>> pumpHomeWithSheet(WidgetTester tester) async {
    navKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navKey,
      home: const Scaffold(body: Text('HOME')),
    ));
    final sheetResult = showModalBottomSheet<Object?>(
      context: navKey.currentContext!,
      builder: (ctx) {
        sheetContext = ctx;
        return const SizedBox(height: 100, child: Text('OFFER SHEET'));
      },
    );
    await tester.pumpAndSettle();
    expect(find.text('OFFER SHEET'), findsOneWidget);
    return sheetResult;
  }

  testWidgets('sheet on top: pops itself and delivers the result', (tester) async {
    final sheetResult = await pumpHomeWithSheet(tester);

    expect(closeOwnRoute(sheetContext, 42), isTrue);
    await tester.pumpAndSettle();

    expect(find.text('OFFER SHEET'), findsNothing);
    expect(find.text('HOME'), findsOneWidget);
    expect(await sheetResult, 42);
  });

  testWidgets('route pushed above the sheet: only the sheet is removed', (tester) async {
    final sheetResult = await pumpHomeWithSheet(tester);

    // e.g. the Shared Trip page opened above the still-closing offer sheet.
    navKey.currentState!.push(MaterialPageRoute(
      builder: (_) => const Scaffold(body: Text('SHARED TRIP PAGE')),
    ));
    await tester.pumpAndSettle();

    expect(closeOwnRoute(sheetContext, 42), isTrue);
    await tester.pumpAndSettle();

    // The page above survives — a plain Navigator.pop() would have removed it.
    expect(find.text('SHARED TRIP PAGE'), findsOneWidget);
    expect(find.text('OFFER SHEET', skipOffstage: false), findsNothing);
    expect(await sheetResult, 42); // the awaiting caller still gets the outcome

    // Back from the trip page lands on home, not on a stale sheet.
    navKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('already-closed sheet: closing again pops nothing', (tester) async {
    await pumpHomeWithSheet(tester);
    final ctx = sheetContext;
    expect(closeOwnRoute(ctx), isTrue);
    await tester.pumpAndSettle();

    expect(closeOwnRoute(ctx), isFalse);
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
  });
}
