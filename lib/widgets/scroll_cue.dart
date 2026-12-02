import 'package:flutter/material.dart';

/// A vertical scroll view whose scrollbar shows whenever there is more to see.
///
/// With [center] true, content shorter than the space available sits in the
/// middle of it.
class ScrollCue extends StatefulWidget {
  const ScrollCue({
    super.key,
    required this.child,
    this.controller,
    this.padding = EdgeInsets.zero,
    this.center = false,
  });

  final Widget child;
  final ScrollController? controller;
  final EdgeInsets padding;
  final bool center;

  @override
  State<ScrollCue> createState() => _ScrollCueState();
}

class _ScrollCueState extends State<ScrollCue> {
  ScrollController? _own;

  ScrollController get _controller =>
      widget.controller ?? (_own ??= ScrollController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        var child = widget.child;
        if (widget.center) {
          final room = constraints.maxHeight - widget.padding.vertical;
          child = ConstrainedBox(
            constraints: BoxConstraints(minHeight: room < 0 ? 0 : room),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [child],
            ),
          );
        }
        return Scrollbar(
          controller: _controller,
          thumbVisibility: true,
          // Desktop would otherwise add a second scrollbar of its own.
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context)
                .copyWith(scrollbars: false),
            child: SingleChildScrollView(
              controller: _controller,
              padding: widget.padding,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
