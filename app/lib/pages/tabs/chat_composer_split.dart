import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:localsend_app/windows_palette.dart';

class ChatComposerSplit extends StatefulWidget {
  final Widget timeline;
  final Widget composer;

  const ChatComposerSplit({required this.timeline, required this.composer, super.key});

  @override
  State<ChatComposerSplit> createState() => _ChatComposerSplitState();
}

class _ChatComposerSplitState extends State<ChatComposerSplit> {
  double? _requestedHeight;
  bool _hovering = false;
  bool _resizing = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final maximum = constraints.maxHeight / 2;
          final minimum = math.min(130.0, maximum);
          final preferred = (constraints.maxHeight * .28).clamp(160.0, 180.0);
          final height = (_requestedHeight ?? preferred).clamp(minimum, maximum).toDouble();
          final palette = WindowsPalette.of(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: widget.timeline),
              Semantics(
                label: '拖动调整输入区高度',
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeUpDown,
                  onEnter: (_) => setState(() => _hovering = true),
                  onExit: (_) => setState(() => _hovering = false),
                  child: GestureDetector(
                    key: const ValueKey('chat-height-handle'),
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragStart: (_) => setState(() {
                      _requestedHeight = height;
                      _resizing = true;
                    }),
                    onVerticalDragUpdate: (details) => setState(() {
                      _requestedHeight = ((_requestedHeight ?? height) - details.delta.dy).clamp(minimum, maximum).toDouble();
                    }),
                    onVerticalDragEnd: (_) => setState(() => _resizing = false),
                    onVerticalDragCancel: () => setState(() => _resizing = false),
                    child: ColoredBox(
                      color: palette.canvas,
                      child: SizedBox(
                        height: 7,
                        child: Center(
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            color: _hovering || _resizing ? palette.muted.withOpacity(.45) : palette.line,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(key: const ValueKey('chat-composer-height'), height: height, child: widget.composer),
            ],
          );
        },
      );
}
