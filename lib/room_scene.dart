import 'dart:math' as math;

import 'package:flutter/gestures.dart';

import 'package:material_ui/material_ui.dart';

import 'room_drawer.dart';
import 'furniture.dart';

// Orthographic orbit camera. X and Z span the floor, Y is height.
class _Camera {
  _Camera(Size size, double yaw, this.pitch, double zoom, this.target)
    : c = math.cos(yaw),
      s = math.sin(yaw),
      scale = size.shortestSide * zoom / 9.4,
      origin = size.center(Offset.zero);
  final double c, s, pitch, scale;
  final Offset origin;
  final Offset target;

  double depth(double x, double z) => x * s + z * c;
  Offset project(double x, double y, double z) =>
      origin +
      Offset(
        ((x - target.dx) * c - (z - target.dy) * s) * scale,
        (depth(x - target.dx, z - target.dy) * math.sin(pitch) -
                (y - .95) * math.cos(pitch)) *
            scale,
      );
  Offset floorDelta(Offset delta) {
    final side = delta.dx / scale;
    final forward = delta.dy / (scale * math.sin(pitch));
    return Offset(c * side + s * forward, -s * side + c * forward) / 4.8;
  }
}

Offset _location(RoomDrawer d) => (d.position - const Offset(.5, .5)) * 4.8;

class RoomScene extends StatefulWidget {
  const RoomScene({
    super.key,
    required this.drawers,
    required this.dark,
    required this.onDrawer,
    this.onMove,
    this.onMovePointer,
    this.onMoveEnd,
    this.highlightFurniture = false,
    this.onEdit,
    this.showZoomControls = false,
    this.focusIndex,
    this.focus = 0,
    this.open = 0,
  });
  final List<RoomDrawer> drawers;
  final bool dark;
  final bool showZoomControls;
  final ValueChanged<int> onDrawer;
  final void Function(int, Offset)? onMove;
  final void Function(int, Offset)? onMovePointer;
  final void Function(int, Offset?)? onMoveEnd;
  final bool highlightFurniture;
  final VoidCallback? onEdit;
  final int? focusIndex;
  final double focus, open;

  @override
  State<RoomScene> createState() => RoomSceneState();
}

class RoomSceneState extends State<RoomScene> {
  double yaw = .65, pitch = .52, zoom = 1, initialZoom = 1;
  int? movingIndex;
  bool dragging = false;
  int? movingPointer;

  void endMove(Offset? point) {
    final index = movingIndex;
    movingIndex = null;
    movingPointer = null;
    if (dragging && index != null) widget.onMoveEnd?.call(index, point);
    dragging = false;
  }

  Offset rawPosition = Offset.zero;

  Offset? floorPosition(Offset global) {
    final box = context.findRenderObject() as RenderBox;
    final point = box.globalToLocal(global);
    final camera = _Camera(box.size, yaw, pitch, zoom, Offset.zero);
    final pos =
        const Offset(.5, .5) +
        camera.floorDelta(point - camera.project(0, 0, 0));
    if (!(Offset.zero & box.size).contains(point) ||
        pos.dx < -.125 ||
        pos.dy < -.125 ||
        pos.dx > 1.125 ||
        pos.dy > 1.125) {
      return null;
    }
    return pos;
  }

  void reset() => setState(() {
    yaw = .65;
    pitch = .52;
    zoom = 1;
  });

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 396 / 374,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final f = widget.focus;
        final selected = widget.focusIndex;
        final target = selected != null && selected < widget.drawers.length
            ? _location(widget.drawers[selected]) * f
            : Offset.zero;
        final facing = selected != null && selected < widget.drawers.length
            ? -widget.drawers[selected].quarterTurns * math.pi / 2
            : 0.0;
        final turn = math.atan2(math.sin(facing - yaw), math.cos(facing - yaw));
        final cam = _Camera(
          bounds.biggest,
          yaw + turn * f,
          pitch * (1 - f) + .14 * f,
          zoom * (1 - f) + 2.7 * f,
          target,
        );
        final order = List.generate(widget.drawers.length, (i) => i)
          ..sort((a, b) {
            final p = _location(widget.drawers[a]),
                q = _location(widget.drawers[b]);
            return cam.depth(p.dx, p.dy).compareTo(cam.depth(q.dx, q.dy));
          });
        return ClipRect(
          child: Listener(
            onPointerDown: (event) {
              if (movingPointer != null && movingPointer != event.pointer) {
                endMove(null);
              }
            },
            onPointerUp: (event) {
              if (event.pointer == movingPointer) endMove(event.position);
            },
            onPointerCancel: (event) {
              if (event.pointer == movingPointer) endMove(null);
            },
            onPointerSignal: (event) {
              if (event is PointerScrollEvent && event.scrollDelta.dy != 0) {
                GestureBinding.instance.pointerSignalResolver.register(event, (
                  _,
                ) {
                  setState(
                    () => zoom = (zoom * math.exp(-event.scrollDelta.dy * .002))
                        .clamp(.6, 2.5),
                  );
                });
              }
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onLongPress: widget.onEdit,
              trackpadScrollCausesScale: true,
              dragStartBehavior: DragStartBehavior.down,
              onScaleStart: (event) {
                initialZoom = zoom;
                if (event.pointerCount > 1) endMove(null);
                if (movingIndex case final i?) {
                  rawPosition = widget.drawers[i].position;
                }
              },
              onScaleUpdate: (event) => setState(() {
                if (event.pointerCount > 1 || event.scale != 1) {
                  endMove(null);
                  zoom = (initialZoom * event.scale).clamp(.6, 2.5);
                } else if (movingIndex case final i?) {
                  dragging = true;
                  widget.onMovePointer?.call(i, event.focalPoint);
                  rawPosition += cam.floorDelta(event.focalPointDelta);
                  widget.onMove?.call(i, rawPosition);
                } else {
                  yaw = (yaw + event.focalPointDelta.dx / 120) % (2 * math.pi);
                  if (yaw > math.pi) yaw -= 2 * math.pi;
                  pitch = (pitch + event.focalPointDelta.dy / 220).clamp(
                    .23,
                    .95,
                  );
                }
              }),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _RoomPainter(
                        cam,
                        widget.drawers,
                        widget.dark,
                        selected,
                        widget.open,
                        highlightFurniture: widget.highlightFurniture,
                      ),
                    ),
                  ),
                  if (f == 0)
                    for (final i in order)
                      Builder(
                        key: ValueKey(i),
                        builder: (context) {
                          final pos = _location(widget.drawers[i]);
                          final (
                            width,
                            height,
                            depth,
                          ) = switch (widget.drawers[i].kind) {
                            Furniture.bed => (1.35, .78, 1.95),
                            Furniture.sofa => (1.65, 1.05, 1.05),
                            Furniture.desk => (1.65, 1.03, .98),
                            Furniture.shelf => (1.25, 1.58, .70),
                            Furniture.cabinet => (1.12, 1.74, 1.02),
                            Furniture.drawer => (1.10, 1.22, 1.20),
                          };
                          Offset projectCorner(double x, double y, double z) {
                            final offset = widget.drawers[i].rotateLocal(x, z);
                            return cam.project(
                              pos.dx + offset.dx,
                              y,
                              pos.dy + offset.dy,
                            );
                          }

                          final corners = [
                            for (final x in [-width / 2, width / 2])
                              for (final y in [0.0, height])
                                for (final z in [-depth / 2, depth / 2])
                                  projectCorner(x, y, z),
                          ];
                          final bounds = Path()..addPolygon(corners, true);
                          final body = bounds.getBounds().inflate(4);
                          return Positioned.fromRect(
                            rect: Rect.fromCenter(
                              center: body.center,
                              width: math.max(64, body.width),
                              height: math.max(48, body.height),
                            ),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => widget.onDrawer(i),
                              child: Listener(
                                behavior: HitTestBehavior.opaque,
                                onPointerDown: (event) {
                                  if (widget.onMove != null &&
                                      movingIndex == null) {
                                    movingPointer = event.pointer;
                                    movingIndex = i;
                                    dragging = false;
                                  }
                                },
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      border: widget.highlightFurniture
                                          ? Border.all(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                              width: 2,
                                            )
                                          : null,
                                      color: widget.highlightFurniture
                                          ? Theme.of(context)
                                                .colorScheme
                                                .primaryContainer
                                          : Theme.of(context)
                                                .colorScheme
                                                .surface
                                                .withValues(alpha: .88),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                      ),
                                      child: Text(
                                        '${widget.drawers[i].name} · ${widget.drawers[i].items.length}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  if (f == 0 && widget.showZoomControls)
                    Positioned(
                      right: 6,
                      bottom: 4,
                      child: Material(
                        borderRadius: BorderRadius.circular(24),
                        color: Theme.of(context).colorScheme.surface,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Zoom out',
                              icon: const Icon(Icons.remove),
                              onPressed: zoom <= .6
                                  ? null
                                  : () => setState(
                                      () => zoom = (zoom - .2).clamp(.6, 2.5),
                                    ),
                            ),
                            Text(
                              '${(zoom * 100).round()}%',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            IconButton(
                              tooltip: 'Zoom in',
                              icon: const Icon(Icons.add),
                              onPressed: zoom >= 2.5
                                  ? null
                                  : () => setState(
                                      () => zoom = (zoom + .2).clamp(.6, 2.5),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class FurnitureThumbnail extends StatelessWidget {
  const FurnitureThumbnail({super.key, required this.kind});
  final Furniture kind;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final camera = _Camera(bounds.biggest, .68, .42, 3.6, Offset.zero);
      return RepaintBoundary(
        child: CustomPaint(
          size: bounds.biggest,
          painter: _RoomPainter(
            camera,
            [RoomDrawer('', const Offset(.5, .5), const [], kind)],
            Theme.of(context).brightness == Brightness.dark,
            null,
            0,
            thumbnail: true,
          ),
        ),
      );
    },
  );
}

class _RoomPainter extends CustomPainter {
  _RoomPainter(
    this.cam,
    this.drawers,
    this.dark,
    this.selected,
    this.open, {
    this.thumbnail = false,
    this.highlightFurniture = false,
  });
  final bool thumbnail;
  final bool highlightFurniture;
  static final arcs = [
    for (var corner = 0; corner < 4; corner++)
      [
        for (var step = 0; step <= 3; step++)
          Offset(
            math.cos((corner + step / 3) * math.pi / 2),
            math.sin((corner + step / 3) * math.pi / 2),
          ),
      ],
  ];
  final _Camera cam;
  final List<RoomDrawer> drawers;
  final bool dark;
  final int? selected;
  final double open;

  @override
  void paint(Canvas canvas, Size size) {
    final blue = dark ? const Color(0xffb7d991) : const Color(0xff779cca);
    final pink = dark ? const Color(0xffcbd898) : const Color(0xffd49ebd);
    final rim = dark ? const Color(0xffcfefaf) : const Color(0xff6984a8);
    final p = cam.project;
    void polygon(List<Offset> points, Color color, {bool outline = true}) {
      final path = Path()..addPolygon(points, true);
      canvas.drawPath(path, Paint()..color = color);
      if (outline) {
        canvas.drawPath(
          path,
          Paint()
            ..color = rim.withValues(alpha: .48)
            ..style = PaintingStyle.stroke
            ..strokeWidth = .85
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }

    void line(Offset a, Offset b, double alpha) => canvas.drawLine(
      a,
      b,
      Paint()
        ..color = rim.withValues(alpha: alpha)
        ..strokeWidth = .8,
    );
    if (!thumbnail) {
      polygon([
        p(-3, 0, -3),
        p(3, 0, -3),
        p(3, 0, 3),
        p(-3, 0, 3),
      ], blue.withValues(alpha: .17));
      for (var i = -5; i <= 5; i++) {
        final t = i * .6;
        line(p(t, 0, -3), p(t, 0, 3), .28);
        line(p(-3, 0, t), p(3, 0, t), .28);
      }
      // Select the far edge on each axis as the camera orbits.
      final backX = cam.s >= 0 ? -1.0 : 1.0;
      final backZ = cam.c >= 0 ? -1.0 : 1.0;
      // A slightly wider top rim keeps an edge-on wall visible.
      const rimExtent = 3.18;
      final cornerBase = p(backX * 3, 0, backZ * 3);
      final cornerTop = p(backX * rimExtent, 2.6, backZ * rimExtent);
      final glass = blue.withValues(alpha: .10);
      polygon([
        cornerBase,
        p(backX * 3, 0, -backZ * 3),
        p(backX * rimExtent, 2.6, -backZ * rimExtent),
        cornerTop,
      ], glass);
      polygon([
        cornerBase,
        p(-backX * 3, 0, backZ * 3),
        p(-backX * rimExtent, 2.6, backZ * rimExtent),
        cornerTop,
      ], glass);
    }
    final solids = <({double depth, void Function() draw})>[];
    // Extrude rounded footprints into furniture with a top and curved sides.
    void solid(
      double x,
      double y,
      double z,
      double w,
      double h,
      double d,
      Color tint,
    ) {
      final radius = math.min(w, d) * .36;
      final ring = <Offset>[];
      for (var corner = 0; corner < 4; corner++) {
        final cx = x + (corner == 0 || corner == 3 ? 1 : -1) * (w / 2 - radius);
        final cz = z + (corner < 2 ? 1 : -1) * (d / 2 - radius);
        for (final direction in arcs[corner]) {
          ring.add(Offset(cx, cz) + direction * radius);
        }
      }
      solids.add((
        depth: cam.depth(x, z) * math.cos(cam.pitch) + y * math.sin(cam.pitch),
        draw: () {
          final top = [for (final v in ring) p(v.dx, y + h, v.dy)];
          final bottom = [for (final v in ring) p(v.dx, y, v.dy)];
          for (var i = 0; i < ring.length; i++) {
            final j = (i + 1) % ring.length, edge = ring[j] - ring[i];
            final light = (edge.dy * cam.s - edge.dx * cam.c) / edge.distance;
            if (light <= 0) continue;
            polygon(
              [bottom[i], bottom[j], top[j], top[i]],
              tint.withValues(alpha: .32 + .26 * light),
              outline: false,
            );
            line(bottom[i], bottom[j], .62);
          }
          polygon(
            top,
            Color.lerp(
              tint,
              Colors.white,
              dark ? .08 : .40,
            )!.withValues(alpha: .64),
          );
        },
      ));
    }

    for (final (i, drawer) in drawers.indexed) {
      final v = _location(drawer);
      void piece(
        double x,
        double y,
        double z,
        double w,
        double h,
        double d,
        Color tint,
      ) {
        final offset = drawer.rotateLocal(x, z);
        final sideways = drawer.quarterTurns.isOdd;
        solid(
          v.dx + offset.dx,
          y,
          v.dy + offset.dy,
          sideways ? d : w,
          h,
          sideways ? w : d,
          highlightFurniture
              ? Color.lerp(
                  tint,
                  dark ? const Color(0xffbdff42) : const Color(0xff6263e6),
                  .72,
                )!
              : tint,
        );
      }

      switch (drawer.kind) {
        case Furniture.bed:
          piece(0, 0, 0, 1.35, .42, 1.95, blue);
          piece(0, .42, 0, 1.32, .22, 1.90, pink);
          piece(0, .64, -.62, .84, .14, .45, blue);
          continue;
        case Furniture.sofa:
          piece(0, 0, 0, 1.65, .55, 1.05, pink);
          piece(0, .5, -.38, 1.62, .50, .32, blue);
          continue;
        case Furniture.desk:
          for (final x in [-.54, .54]) {
            piece(x, 0, 0, .19, .84, .75, blue);
          }
          piece(0, .84, 0, 1.65, .19, .98, pink);
          continue;
        case Furniture.shelf:
          for (final x in [-.56, .56]) {
            piece(x, 0, 0, .13, 1.55, .68, blue);
          }
          for (final y in [.04, .75, 1.46]) {
            piece(0, y, 0, 1.18, .12, .70, pink);
          }
          continue;
        case Furniture.cabinet:
          piece(0, 0, 0, 1.12, 1.74, .85, blue);
          for (final x in [-.26, .26]) {
            piece(x, .1, .41, .49, 1.52, .16, pink);
          }
          continue;
        case Furniture.drawer:
          break;
      }
      piece(0, 0, 0, 1.1, 1.22, .97, blue);
      for (var row = 0; row < 2; row++) {
        final slide = row == 1 && i == selected ? open * .48 : 0.0;
        piece(0, .09 + row * .54, .43 + slide / 2, .98, .45, .2 + slide, pink);
        piece(0, .22 + row * .54, .56 + slide, .31, .055, .07, blue);
      }
    }
    solids.sort((a, b) => a.depth.compareTo(b.depth));
    for (final s in solids) {
      s.draw();
    }
  }

  @override
  bool shouldRepaint(_RoomPainter old) =>
      old.cam.c != cam.c ||
      old.cam.s != cam.s ||
      old.cam.pitch != cam.pitch ||
      old.cam.scale != cam.scale ||
      old.cam.target != cam.target ||
      old.highlightFurniture != highlightFurniture ||
      old.dark != dark ||
      old.selected != selected ||
      old.open != open ||
      old.drawers != drawers;
}
