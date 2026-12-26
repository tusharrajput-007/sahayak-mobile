import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Icon in a circle, title, text and an optional button, in the middle.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? description;
  final Widget? action;

  const EmptyState({
    super.key,
    this.icon = LucideIcons.inbox,
    required this.title,
    this.description,
    this.action,
  });

  @override
  Widget build(BuildContext context) => _StateBody(
    icon: icon,
    iconColor: context.colors.mutedForeground,
    circleColor: context.colors.muted,
    title: title,
    description: description,
    action: action,
  );
}

class ErrorState extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;

  const ErrorState({
    super.key,
    this.title = 'Could not load this',
    this.message = kSomethingWentWrong,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) => _StateBody(
    icon: LucideIcons.triangleAlert,
    iconColor: context.colors.destructiveSoftForeground,
    circleColor: context.colors.destructiveSoft,
    title: title,
    description: message,
    action: onRetry == null
        ? null
        : AppButton(
            'Try again',
            icon: LucideIcons.rotateCw,
            kind: ButtonKind.outline,
            size: ButtonSize.small,
            onPressed: onRetry,
          ),
  );
}

/// The page of someone who may not open it.
class ForbiddenView extends StatelessWidget {
  const ForbiddenView({super.key});

  @override
  Widget build(BuildContext context) => _StateBody(
    icon: LucideIcons.shieldX,
    iconColor: context.colors.destructiveSoftForeground,
    circleColor: context.colors.destructiveSoft,
    large: true,
    overline: '403',
    title: "You don't have permission to do this.",
    description: 'Ask an administrator if you need access to this page.',
    action: AppButton(
      'Go to the War Room',
      kind: ButtonKind.outline,
      onPressed: () => context.go(kWarRoomPath),
    ),
  );
}

class _StateBody extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color circleColor;
  final bool large;
  final String? overline;
  final String title;
  final String? description;
  final Widget? action;

  const _StateBody({
    required this.icon,
    required this.iconColor,
    required this.circleColor,
    this.large = false,
    this.overline,
    required this.title,
    this.description,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.mutedForeground;
    final circleSize = large ? 56.0 : 48.0;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: large ? 80 : 48),
      child: Column(
        spacing: large ? 16 : 12,
        children: [
          Container(
            width: circleSize,
            height: circleSize,
            decoration: BoxDecoration(
              color: circleColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: circleSize / 2, color: iconColor),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 384),
            child: Column(
              spacing: 4,
              children: [
                if (overline != null)
                  Text(overline!, style: kTextSm.medium.colored(muted)),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: large ? kText2xl.semibold : kTextBase.medium,
                ),
                if (description != null)
                  Text(
                    description!,
                    textAlign: TextAlign.center,
                    style: kTextSm.colored(muted),
                  ),
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
