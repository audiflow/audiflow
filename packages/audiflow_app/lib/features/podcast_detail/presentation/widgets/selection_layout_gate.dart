import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

/// Holds back the text below it from the enclosing [SelectionArea] until
/// that text has been laid out.
///
/// Place it directly inside a [SelectionArea] with several texts on a page
/// that can be built while another page fully covers it, for example the
/// lower page of a navigator's initial stack. An [Overlay] builds such a
/// page but skips its layout, while [SelectionArea] sorts its texts by
/// screen position right after the build. That reads sizes which do not
/// exist yet, throws, and leaves the texts unselectable for good.
///
/// The widget tree stays the same before and after layout, so no state
/// below is lost when the page is revealed.
class SelectionLayoutGate extends StatefulWidget {
  const SelectionLayoutGate({super.key, required this.child});

  final Widget child;

  @override
  State<SelectionLayoutGate> createState() => _SelectionLayoutGateState();
}

class _SelectionLayoutGateState extends State<SelectionLayoutGate> {
  _DeferredRegistrar? _registrar;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final target = SelectionContainer.maybeOf(context);
    if (identical(target, _registrar?.target)) return;
    // The texts below move themselves from the old registrar to the new one.
    _registrar = target == null
        ? null
        : _DeferredRegistrar(target: target, requestLayout: _requestLayout);
  }

  void _requestLayout() {
    if (!mounted) return;
    context.findRenderObject()?.markNeedsLayout();
  }

  void _handleLayout() => _registrar?.flushAfterFrame();

  @override
  Widget build(BuildContext context) {
    final registrar = _registrar;
    return _LayoutListener(
      onLayout: _handleLayout,
      // Without a selection area above there is nothing to hold back.
      child: registrar == null
          ? widget.child
          : SelectionRegistrarScope(registrar: registrar, child: widget.child),
    );
  }
}

/// Queues additions for [target] until the gate's next layout.
///
/// A layout is the one signal that fits: a covered page that was never laid
/// out gets none until it is revealed, and it then always gets one.
class _DeferredRegistrar implements SelectionRegistrar {
  _DeferredRegistrar({required this.target, required this.requestLayout});

  final SelectionRegistrar target;
  final VoidCallback requestLayout;
  final Set<Selectable> _pending = {};

  @override
  void add(Selectable selectable) {
    _pending.add(selectable);
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase != SchedulerPhase.persistentCallbacks) {
      requestLayout();
      return;
    }
    // Layout may be running now, when nothing can be marked dirty.
    scheduler.addPostFrameCallback((_) {
      if (_pending.isNotEmpty) requestLayout();
    });
  }

  @override
  void remove(Selectable selectable) {
    // Still queued: the target has never heard of it.
    if (_pending.remove(selectable)) return;
    target.remove(selectable);
  }

  /// Waits for the frame to end, as the ancestors have no size until their
  /// own layout finishes.
  void flushAfterFrame() {
    if (_pending.isEmpty) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final ready = _pending.toList();
      _pending.clear();
      ready.forEach(target.add);
    });
  }
}

class _LayoutListener extends SingleChildRenderObjectWidget {
  const _LayoutListener({required this.onLayout, super.child});

  final VoidCallback onLayout;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLayoutListener(onLayout);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderLayoutListener renderObject,
  ) {
    renderObject.onLayout = onLayout;
  }
}

class _RenderLayoutListener extends RenderProxyBox {
  _RenderLayoutListener(this.onLayout);

  VoidCallback onLayout;

  @override
  void performLayout() {
    super.performLayout();
    onLayout();
  }
}
