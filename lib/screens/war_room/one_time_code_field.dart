import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/screens/war_room/authenticator_setup.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A box for the six digits.
class CodeInput extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final VoidCallback onChanged;

  const CodeInput({
    super.key,
    required this.controller,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      FieldLabel(label),
      SizedBox(
        width: 192,
        child: AppTextInput(
          controller: controller,
          label: label,
          isCode: true,
          maxLength: kCodeLength,
          autofillHints: const [AutofillHints.oneTimeCode],
          onChanged: (_) => onChanged(),
        ),
      ),
    ],
  );
}

/// The code we sent ([sendControls] sends it) or, after "Try another way", the code of the
/// user's authenticator app.
class OneTimeCodeField extends StatelessWidget {
  final TextEditingController controller;
  final bool useApp;
  final VoidCallback onChanged;
  final ValueChanged<bool> onMethodChanged;
  final Widget sendControls;

  const OneTimeCodeField({
    super.key,
    required this.controller,
    required this.useApp,
    required this.onChanged,
    required this.onMethodChanged,
    required this.sendControls,
  });

  @override
  Widget build(BuildContext context) {
    final hasApp = context.watch<Session>().user?.hasAuthenticator ?? false;
    if (useApp && !hasApp) return _buildSetupOffer(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        if (!useApp) sendControls,
        CodeInput(
          controller: controller,
          label: useApp
              ? 'Enter the $kCodeLength-digit code from your authenticator app'
              : '$kCodeLength-digit code',
          onChanged: onChanged,
        ),
        AppButton(
          useApp
              ? 'Use a code sent to me instead'
              : 'Code not arriving? Try another way',
          icon: useApp ? LucideIcons.keyRound : LucideIcons.smartphone,
          kind: ButtonKind.link,
          padded: true,
          onPressed: () => onMethodChanged(!useApp),
        ),
      ],
    );
  }

  Widget _buildSetupOffer(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      border: Border.all(color: context.colors.border),
      borderRadius: BorderRadius.circular(kRadiusLg),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        const Text(
          'You have not set up an authenticator app yet. It gives you a code on '
          'your phone even when email and SMS do not arrive. Setting it up takes '
          'about a minute, and what you have filled in here stays as it is.',
          style: kTextSm,
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppButton(
              'Set up now',
              onPressed: () => showAppDialog<void>(
                context,
                (_) => const AuthenticatorSetupDialog(),
              ),
            ),
            AppButton(
              'Use a code sent to me instead',
              kind: ButtonKind.outline,
              onPressed: () => onMethodChanged(false),
            ),
          ],
        ),
      ],
    ),
  );
}
