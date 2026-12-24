import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gobarber/core/ui/gb_logo_trace_loader.dart';

void main() {
  testWidgets('finishes once after loading completes', (tester) async {
    var done = 0;
    Widget host(bool loading) => MaterialApp(
          home: Scaffold(
            body: Center(
              child: GbLogoTraceLoader(
                loading: loading,
                size: 96,
                onDone: () => done++,
              ),
            ),
          ),
        );

    await tester.pumpWidget(host(true));
    await tester.pump(const Duration(milliseconds: 500));
    expect(done, 0);
    expect(tester.getSize(find.byType(GbLogoTraceLoader)), const Size(96, 96));

    await tester.pumpWidget(host(false));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(done, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(done, 1);
  });

  for (final media in const [
    MediaQueryData(disableAnimations: true),
    MediaQueryData(reduceMotion: true),
  ]) {
    testWidgets('shows the logo immediately with reduced motion $media',
        (tester) async {
      var done = 0;
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: media,
          child: Scaffold(
            body: Center(child: GbLogoTraceLoader(onDone: () => done++)),
          ),
        ),
      ));
      await tester.pump();
      expect(done, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(done, 1);
    });
  }
}
