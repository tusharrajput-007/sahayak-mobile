import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_card.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A card with a small title and something at its right end.
class PanelCard extends StatelessWidget {
  final String title;
  final IconData? icon;
  final Widget? subtitle;
  final Widget? trailing;
  final Widget child;

  const PanelCard({
    super.key,
    required this.title,
    this.icon,
    this.subtitle,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        SpacedPair(
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              if (icon != null)
                Icon(icon, color: context.colors.mutedForeground),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(title, style: kTextSm.semibold),
                    ),
                    ?subtitle,
                  ],
                ),
              ),
            ],
          ),
          trailing,
        ),
        child,
      ],
    ),
  );
}

/// Two things at both ends of a line; below each other when large text leaves no room.
class SpacedPair extends StatelessWidget {
  final Widget start;
  final Widget? end;

  const SpacedPair(this.start, this.end, {super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [start, ?end],
    ),
  );
}

/// The grey line of an empty panel.
class PanelEmptyText extends StatelessWidget {
  final String text;

  const PanelEmptyText(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: kTextSm.colored(context.colors.mutedForeground),
    ),
  );
}

/// Small underlined grey text that can be tapped; 48 high for the finger.
class TextLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const TextLink(this.label, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kTapSize),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            label,
            style: kTextXs
                .colored(context.colors.mutedForeground)
                .copyWith(decoration: TextDecoration.underline),
          ),
        ),
      ),
    ),
  );
}

/// Scrolls inside the page when it is higher than [maxHeight]. At its end the page scrolls on,
/// as in a browser.
class ScrollBox extends StatelessWidget {
  final double maxHeight;
  final Widget child;

  const ScrollBox({super.key, required this.maxHeight, required this.child});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: maxHeight),
    child: NotificationListener<OverscrollNotification>(
      onNotification: (notification) {
        final page = Scrollable.maybeOf(context)?.position;
        page?.jumpTo(
          (page.pixels + notification.overscroll).clamp(
            page.minScrollExtent,
            page.maxScrollExtent,
          ),
        );
        return true;
      },
      child: SingleChildScrollView(
        primary: false,
        physics: const ClampingScrollPhysics(),
        child: child,
      ),
    ),
  );
}

/// [columns] equally wide cards beside each other; those of a row are equally high.
class EqualRows extends StatelessWidget {
  final int columns;
  final List<Widget> children;

  const EqualRows({super.key, required this.columns, required this.children});

  @override
  Widget build(BuildContext context) => Column(
    spacing: 8,
    children: [
      for (var start = 0; start < children.length; start += columns)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              for (var i = start; i < start + columns; i++)
                Expanded(
                  child: children.elementAtOrNull(i) ?? const SizedBox(),
                ),
            ],
          ),
        ),
    ],
  );
}
