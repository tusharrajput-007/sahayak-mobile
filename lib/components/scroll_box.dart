import 'package:material_ui/material_ui.dart';

/// A list that scrolls inside the page. At its end the page scrolls on, as in a browser.
/// [builder] must give its list [physics].
class ScrollBox extends StatelessWidget {
  final double maxHeight;
  final double minHeight;
  final Widget Function(BuildContext context, ScrollPhysics physics) builder;

  const ScrollBox({
    super.key,
    required this.maxHeight,
    this.minHeight = 0,
    required this.builder,
  });

  /// For content that is not a list.
  ScrollBox.child({super.key, required this.maxHeight, required Widget child})
    : minHeight = 0,
      builder = ((_, physics) => SingleChildScrollView(
        primary: false,
        physics: physics,
        child: child,
      ));

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: minHeight, maxHeight: maxHeight),
    child: NotificationListener<OverscrollNotification>(
      onNotification: (notification) {
        final page = Scrollable.maybeOf(context)?.position;
        if (page != null && notification.dragDetails != null) {
          page.jumpTo(
            (page.pixels + notification.overscroll).clamp(
              page.minScrollExtent,
              page.maxScrollExtent,
            ),
          );
        }
        return true;
      },
      // Bouncing lists (iOS) never tell that they are at their end
      child: builder(context, const ClampingScrollPhysics()),
    ),
  );
}
