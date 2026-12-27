import 'dart:math';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A small menu that opens under its button. [items] are [AppMenuItem]s, dividers and labels.
class AppMenu extends StatelessWidget {
  static const _gap = 4.0;
  static const _screenEdge = 8.0;

  final List<Widget> items;
  final double? width;

  /// Lines up the right edges of menu and icon button; needs [width].
  final bool alignEnd;

  /// Builds the button; call [toggle] when it is pressed.
  final Widget Function(BuildContext context, VoidCallback toggle) builder;

  const AppMenu({
    super.key,
    required this.items,
    required this.builder,
    this.width,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) => MenuAnchor(
    animated: !MediaQuery.disableAnimationsOf(context),
    // 8: an icon button's touch area is that much wider than what it draws
    alignmentOffset: Offset(alignEnd ? -width! - 8 : 0, _gap),
    crossAxisUnconstrained: false,
    consumeOutsideTap: true,
    style: Theme.of(context).menuTheme.style!.copyWith(
      alignment: alignEnd ? AlignmentDirectional.bottomEnd : null,
      minimumSize: WidgetStatePropertyAll(Size(width ?? 128, 0)),
      // Asked each time the menu opens: the button may have moved
      maximumSize: WidgetStateProperty.resolveWith(
        (_) => Size(width ?? double.infinity, _maxHeight(context)),
      ),
    ),
    // One child: the menu fades in as a whole like the website's, and MenuAnchor fails on its
    // animation of single items for some numbers of them
    menuChildren: [
      _CloseOnBack(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: items,
        ),
      ),
    ],
    builder: (context, controller, _) => builder(
      context,
      () => controller.isOpen ? controller.close() : controller.open(),
    ),
  );

  /// The free space below or above the button, so that a long menu scrolls and does not
  /// cover its button.
  double _maxHeight(BuildContext context) {
    final box = context.findRenderObject()! as RenderBox;
    final button = box.localToGlobal(Offset.zero) & box.size;
    final screen = MediaQueryData.fromView(View.of(context));
    final below =
        screen.size.height -
        screen.padding.bottom -
        screen.viewInsets.bottom -
        button.bottom;
    final above = button.top - MediaQuery.paddingOf(context).top;
    return max(below, above) - _gap - _screenEdge;
  }
}

/// Android's back button closes the open menu and does nothing else.
class _CloseOnBack extends StatelessWidget {
  final Widget child;

  const _CloseOnBack({required this.child});

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false, // else Android leaves the app without asking it
    child: BackButtonListener(
      // Before the page's own PopScope, which would leave the page or ask to discard
      onBackButtonPressed: () async {
        MenuController.maybeOf(context)?.close();
        return true;
      },
      child: child,
    ),
  );
}

class AppMenuItem extends StatefulWidget {
  final String label;
  final String? description;
  final IconData? icon;
  final bool selected; // a check mark at the end
  final bool bold;
  final bool destructive;
  final VoidCallback? onPressed;

  /// Shown in place of the label and the description.
  final Widget? child;

  const AppMenuItem(
    this.label, {
    super.key,
    this.description,
    this.icon,
    this.selected = false,
    this.bold = false,
    this.destructive = false,
    required this.onPressed,
    this.child,
  });

  @override
  State<AppMenuItem> createState() => _AppMenuItemState();
}

class _AppMenuItemState extends State<AppMenuItem> {
  @override
  void initState() {
    super.initState();
    if (widget.selected) WidgetsBinding.instance.addPostFrameCallback(_show);
  }

  /// A long menu opens at the chosen item.
  void _show(_) {
    if (!mounted) return;
    // Not Scrollable.ensureVisible: that also scrolls the page behind the menu
    Scrollable.of(context).position
        .ensureVisible(context.findRenderObject()!, alignment: 0.5);
  }

  @override
  Widget build(BuildContext context) {
    final AppMenuItem(
      :label,
      :description,
      :icon,
      :selected,
      :bold,
      :destructive,
      :onPressed,
      :child,
    ) = widget;
    final c = context.colors;
    final color = destructive ? c.destructive : c.foreground;
    return MenuItemButton(
      onPressed: onPressed,
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(
          onPressed == null ? color.withValues(alpha: 0.5) : color,
        ),
        iconColor: WidgetStatePropertyAll(
          onPressed == null ? color.withValues(alpha: 0.5) : color,
        ),
        overlayColor: WidgetStatePropertyAll(c.muted),
        textStyle: WidgetStatePropertyAll(
          kTextSm.copyWith(fontFamily: 'Inter'),
        ),
        // Taller than the website's 32, so a finger hits the right row
        minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRadiusSm),
          ),
        ),
      ),
      leadingIcon: icon == null ? null : Icon(icon, size: 16),
      trailingIcon: selected
          ? const Icon(LucideIcons.check, size: 16, semanticLabel: 'selected')
          : null,
      child:
          child ??
          (description == null
              ? Text(label, style: bold ? kTextSm.medium : null)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(label, style: kTextSm.medium),
                    Text(
                      description,
                      style: kTextXs.colored(c.mutedForeground),
                    ),
                  ],
                )),
    );
  }
}

/// The heading of a menu.
class AppMenuLabel extends StatelessWidget {
  final String label;

  const AppMenuLabel(this.label, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    child: Text(label, style: kTextSm.semibold),
  );
}

class AppMenuDivider extends StatelessWidget {
  const AppMenuDivider({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 4),
    child: Divider(),
  );
}
