import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Builds from one part of a [ValueListenable]: [select] picks the part,
/// and the builder runs again only when the part changes (`==`; a record
/// compares field by field). A `ValueListenableBuilder` with a selector,
/// so a busy listenable (a live room streaming every vote) redraws only
/// the widgets whose part moved.
class SelectedValueBuilder<S, T> extends StatefulWidget {
  const SelectedValueBuilder({
    super.key,
    required this.listenable,
    required this.select,
    required this.builder,
  });

  final ValueListenable<S> listenable;
  final T Function(S value) select;
  final Widget Function(BuildContext context, T part) builder;

  @override
  State<SelectedValueBuilder<S, T>> createState() =>
      _SelectedValueBuilderState<S, T>();
}

class _SelectedValueBuilderState<S, T>
    extends State<SelectedValueBuilder<S, T>> {
  late T _part = widget.select(widget.listenable.value);

  @override
  void initState() {
    super.initState();
    widget.listenable.addListener(_changed);
  }

  @override
  void didUpdateWidget(SelectedValueBuilder<S, T> old) {
    super.didUpdateWidget(old);
    if (old.listenable != widget.listenable) {
      old.listenable.removeListener(_changed);
      widget.listenable.addListener(_changed);
    }
    _part = widget.select(widget.listenable.value);
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    final next = widget.select(widget.listenable.value);
    if (next != _part) setState(() => _part = next);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _part);
}
