import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared breakpoints for phone / tablet layouts (Amazon-style on tablet only).
class AppLayout {
  AppLayout._();

  static const double maxContentWidth = 1100;
  static const double tabletMinWidth = 700;
  static const double tabletLandscapeMinWidth = 1000;

  /// Material tablet breakpoint (shortest side).
  static const double tabletShortestSide = 600;

  static bool? _lastOrientationsWereTablet;

  static bool isTabletDevice(Size size) =>
      size.shortestSide >= tabletShortestSide;

  static bool isTabletLandscape(Size size) =>
      isTabletDevice(size) && size.width > size.height;

  static bool isTablet(double width) => width >= tabletMinWidth;

  static Size estimateLogicalSize() {
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    return view.physicalSize / view.devicePixelRatio;
  }

  /// Phone: always 2 columns. Tablet portrait: 3. Tablet landscape: 4.
  static int productColumns({
    required double width,
    required double shortestSide,
  }) {
    if (shortestSide < tabletShortestSide) return 2;
    if (width >= tabletLandscapeMinWidth) return 4;
    if (width >= tabletMinWidth) return 3;
    return 2;
  }

  static int productColumnsOf(BuildContext context, {double? width}) {
    final size = MediaQuery.sizeOf(context);
    return productColumns(
      width: width ?? size.width,
      shortestSide: size.shortestSide,
    );
  }

  /// Phone stays portrait-only. Tablet may rotate (Amazon-style).
  static Future<void> applyPreferredOrientations([Size? logicalSize]) async {
    final size = logicalSize ?? estimateLogicalSize();
    final tablet = isTabletDevice(size);
    if (_lastOrientationsWereTablet == tablet) return;
    _lastOrientationsWereTablet = tablet;

    if (tablet) {
      await SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      await SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
      ]);
    }
  }

  /// Centers [child] and caps width so tablet layouts do not stretch edge to edge.
  ///
  /// Uses [Align.heightFactor] so this is safe in intrinsic-height slots such as
  /// [Scaffold.bottomNavigationBar] (without it, [Align] would expand to the
  /// full max height and crush the body).
  static Widget constrainWidth({required Widget child}) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxContentWidth),
        child: child,
      ),
    );
  }
}
