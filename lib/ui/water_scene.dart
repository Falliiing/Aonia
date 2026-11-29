import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

class WaterSceneLink {
  _SceneBoundary? _source;
  VoidCallback? onChanged;
  bool _sampling = false;

  ui.Image? sample(RenderBox target, double padding, double ratio) {
    final source = _source;
    if (source == null ||
        !source.attached ||
        !target.attached ||
        !target.hasSize ||
        target.size.isEmpty) {
      return null;
    }
    final rect = Offset.zero & target.size;
    final region = Rect.fromPoints(
      source.globalToLocal(target.localToGlobal(rect.topLeft)),
      source.globalToLocal(target.localToGlobal(rect.bottomRight)),
    ).inflate(padding);
    if (region.isEmpty || !region.isFinite) return null;
    _sampling = true;
    try {
      return source.sample(region, ratio);
    } finally {
      _sampling = false;
    }
  }
}

class WaterScene extends SingleChildRenderObjectWidget {
  const WaterScene({super.key, required this.link, required super.child});
  final WaterSceneLink link;
  @override
  RenderObject createRenderObject(BuildContext context) => _SceneBoundary(link);
  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderRepaintBoundary renderObject,
  ) => (renderObject as _SceneBoundary).link = link;
}

class _SceneBoundary extends RenderRepaintBoundary {
  _SceneBoundary(this._link);
  WaterSceneLink _link;
  set link(WaterSceneLink value) {
    if (identical(value, _link)) return;
    _link._source = null;
    _link = value;
    if (attached) value._source = this;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _link._source = this;
  }

  @override
  void detach() {
    _link._source = null;
    super.detach();
  }

  ui.Image? sample(Rect region, double ratio) =>
      (layer as OffsetLayer?)?.toImageSync(region, pixelRatio: ratio);
  @override
  OffsetLayer updateCompositedLayer({
    required covariant OffsetLayer? oldLayer,
  }) =>
      oldLayer ??
      _WaterLayer(() {
        if (!_link._sampling) _link.onChanged?.call();
      });
}

class _WaterLayer extends OffsetLayer {
  _WaterLayer(this.changed);
  final VoidCallback changed;
  @override
  void addToScene(ui.SceneBuilder builder) {
    super.addToScene(builder);
    changed();
  }
}
