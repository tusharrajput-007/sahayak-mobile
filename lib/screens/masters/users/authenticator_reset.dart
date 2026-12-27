import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/users/users_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// Removes the authenticator app of a user whose phone was lost or changed.
class AuthenticatorReset extends StatefulWidget {
  final MasterRecord user;

  const AuthenticatorReset(this.user, {super.key});

  @override
  State<AuthenticatorReset> createState() => _AuthenticatorResetState();
}

class _AuthenticatorResetState extends State<AuthenticatorReset> {
  bool _done = false;

  Future<void> _reset() async {
    final name = widget.user['name'];
    final confirmed = await showConfirm(
      context,
      title: 'Reset the authenticator app?',
      description:
          '$name will no longer be able to use codes from their app until they set it up again. Use this when their phone is lost or changed. They will be told by email and in SAHAYAK Notifications.',
      confirmLabel: 'Reset',
      destructive: true,
      onConfirm: () =>
          api.post('/$kUsersResource/${widget.user['id']}/authenticator/reset'),
    );
    if (!confirmed) return;
    showToast(
      'Authenticator app removed for $name. They were told by email and in SAHAYAK Notifications.',
    );
    if (mounted) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) {
    final since = formatDateTime(
      DateTime.parse(widget.user['authenticatorSince']),
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: context.colors.border),
        borderRadius: BorderRadius.circular(kRadiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              Icon(
                LucideIcons.shieldCheck,
                color: context.colors.mutedForeground,
              ),
              Expanded(
                child: Text(
                  _done
                      ? 'Authenticator app removed.'
                      : 'Authenticator app set up on $since.',
                  style: kTextSm,
                ),
              ),
            ],
          ),
          if (!_done)
            AppButton(
              'Reset authenticator app',
              kind: ButtonKind.outline,
              size: ButtonSize.small,
              onPressed: _reset,
            ),
        ],
      ),
    );
  }
}
