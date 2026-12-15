import 'package:ccc_flutter/widgets/common/hiding_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('drawer button still opens from the home bar', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        drawer: const Drawer(child: Text('menu')),
        body: HidingAppBar(
          appBar: AppBar(title: const Text('Cărți')),
          child: const SizedBox.expand(),
        ),
      ),
    ));

    expect(find.byType(DrawerButton), findsOneWidget);
    expect(find.text('Cărți'), findsOneWidget);
  });

  testWidgets('hides the app bar on scroll down and shows it on scroll up',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: HidingAppBar(
          appBar: AppBar(title: const Text('Cărți')),
          child: ListView.builder(
            itemCount: 40,
            itemBuilder: (context, i) => SizedBox(
              height: 48,
              child: Text('Song $i'),
            ),
          ),
        ),
      ),
    ));

    double slotHeight() =>
        tester.getSize(find.byKey(HidingAppBar.collapsingSlotKey)).height;

    expect(slotHeight(), greaterThan(0));

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(slotHeight(), 0);

    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();

    expect(slotHeight(), greaterThan(0));
    expect(find.text('Cărți'), findsOneWidget);
  });
}
