// Run with flutter run -t tool/trace_room.dart to diagnose a frozen screen.
// The normal entry point doesn't import this file. Log counts only, never
// coordinates, text, inventory contents or photos.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:u_storeit/main.dart' as app;

void main() {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  var touches = 0, moves = 0, frames = 0, rasterized = 0;
  binding.pointerRouter.addGlobalRoute((event) {
    if (event is PointerDownEvent) {
      touches++;
    } else if (event is PointerMoveEvent) {
      moves++;
    }
  });
  binding.addPersistentFrameCallback((_) => frames++);
  binding.addTimingsCallback((timings) => rasterized += timings.length);
  // Raster reports arrive in batches. Look for counters that stop advancing
  // over several seconds while interacting, not a one-frame difference.
  Timer.periodic(const Duration(seconds: 2), (timer) {
    debugPrint(
      '[Tuckspace] ${timer.tick * 2}s ${binding.lifecycleState?.name} '
      'downs=$touches moves=$moves frames=$frames rasterized=$rasterized',
    );
  });
  app.main();
}
