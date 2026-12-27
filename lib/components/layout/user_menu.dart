import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/app_menu.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/components/user_avatar.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Asks first. The next login then opens the War Room: the router's way back to this page is
/// only for a session that ended by itself.
Future<void> confirmLogout(BuildContext context) => showConfirm(
  context,
  title: 'Log out?',
  description: 'You will need to log in again to use SAHAYAK.',
  confirmLabel: 'Log out',
  onConfirm: () async {
    final router = GoRouter.of(context);
    try {
      await context.read<Session>().logout();
      showToast('You have been logged out.');
    } on Exception {
      // The server was not told, but the phone is logged out: no toast, as on the website
    }
    router.go(kLoginPath);
  },
);

/// The avatar in the header.
class UserMenu extends StatelessWidget {
  const UserMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<Session>().user;
    if (user == null) return const SizedBox();
    return AppMenu(
      width: 224,
      alignEnd: true,
      items: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.name, style: kTextSm.medium),
              MutedText(user.email, style: kTextXs),
            ],
          ),
        ),
        const AppMenuDivider(),
        AppMenuItem(
          'Log out',
          icon: LucideIcons.logOut,
          onPressed: () => confirmLogout(context),
        ),
      ],
      builder: (context, toggle) => IconButton(
        tooltip: 'Account menu',
        onPressed: toggle,
        // Android reads the tooltip only when the button has no text of its own
        icon: ExcludeSemantics(child: UserAvatar(user.name)),
      ),
    );
  }
}
