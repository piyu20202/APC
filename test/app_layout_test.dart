import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apcproject/ui/layout/app_layout.dart';

void main() {
  group('AppLayout.productColumns', () {
    test('phone always returns 2 even when width is wide', () {
      expect(
        AppLayout.productColumns(width: 900, shortestSide: 400),
        2,
      );
    });

    test('tablet portrait width returns 3', () {
      expect(
        AppLayout.productColumns(width: 800, shortestSide: 800),
        3,
      );
    });

    test('tablet landscape width returns 4', () {
      expect(
        AppLayout.productColumns(width: 1280, shortestSide: 800),
        4,
      );
    });

    test('tablet but narrow width returns 2', () {
      expect(
        AppLayout.productColumns(width: 500, shortestSide: 700),
        2,
      );
    });
  });

  group('AppLayout.isTabletDevice', () {
    test('shortestSide 599 is phone', () {
      expect(AppLayout.isTabletDevice(const Size(800, 599)), isFalse);
    });

    test('shortestSide 600 is tablet', () {
      expect(AppLayout.isTabletDevice(const Size(800, 600)), isTrue);
    });
  });

  group('AppLayout.isTabletLandscape', () {
    test('tablet portrait is not landscape', () {
      expect(AppLayout.isTabletLandscape(const Size(800, 1280)), isFalse);
    });

    test('tablet landscape is landscape', () {
      expect(AppLayout.isTabletLandscape(const Size(1280, 800)), isTrue);
    });

    test('phone landscape is not tablet landscape', () {
      expect(AppLayout.isTabletLandscape(const Size(800, 360)), isFalse);
    });
  });

  group('AppLayout.constrainWidth', () {
    testWidgets('bottomNavigationBar stays short and does not crush body', (
      tester,
    ) async {
      const barKey = Key('bar');
      const bodyKey = Key('body');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: const SizedBox.expand(key: bodyKey),
            bottomNavigationBar: AppLayout.constrainWidth(
              child: const SizedBox(key: barKey, height: 56, width: double.infinity),
            ),
          ),
        ),
      );

      final barHeight = tester.getSize(find.byKey(barKey)).height;
      final bodyHeight = tester.getSize(find.byKey(bodyKey)).height;
      final screenHeight = tester.getSize(find.byType(Scaffold)).height;

      expect(barHeight, 56);
      expect(bodyHeight, greaterThan(screenHeight * 0.5));
    });

    testWidgets('caps width at maxContentWidth on wide screens', (tester) async {
      const childKey = Key('child');
      final view = tester.view;
      view.physicalSize = const Size(1400, 800);
      view.devicePixelRatio = 1;
      addTearDown(view.resetPhysicalSize);
      addTearDown(view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppLayout.constrainWidth(
              child: const SizedBox(
                key: childKey,
                height: 100,
                width: double.infinity,
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getSize(find.byKey(childKey)).width,
        AppLayout.maxContentWidth,
      );
    });
  });
}
