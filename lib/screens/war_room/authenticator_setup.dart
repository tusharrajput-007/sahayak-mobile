import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/screens/war_room/one_time_code_field.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/open_link.dart';

/// Three steps: install the app, add the account with the password, type the app's first code.
/// Only the last one turns it on.
class AuthenticatorSetupDialog extends StatefulWidget {
  const AuthenticatorSetupDialog({super.key});

  @override
  State<AuthenticatorSetupDialog> createState() =>
      _AuthenticatorSetupDialogState();
}

class _AuthenticatorSetupDialogState extends State<AuthenticatorSetupDialog> {
  final _password = TextEditingController();
  final _code = TextEditingController();

  /// The setup key and the link that opens the authenticator app with it.
  ({String key, String uri})? _account;
  bool _isBusy = false;
  bool _isCopied = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      _error = errorDetail(e);
    }
    if (mounted) setState(() => _isBusy = false);
  }

  Future<void> _start() => _run(() async {
    final setup = await api.post('/auth/authenticator/setup', {
      'password': _password.text,
    });
    if (!mounted) return;
    _account = (key: setup['key'], uri: setup['uri']);
    _password.clear();
  });

  Future<void> _confirm() => _run(() async {
    await api.post('/auth/authenticator/confirm', {'code': _code.text});
    // The app's user now has an authenticator
    api.onSession?.call(await api.get('/auth/me'));
    showToast(
      'Authenticator app set up. You can now use its code when asked for a '
      'one-time code.',
    );
    // Cancel may have closed it already: a second pop would close the dialog below
    if (mounted && ModalRoute.of(context)!.isCurrent) Navigator.pop(context);
  });

  Future<void> _copyKey(String key) async {
    await Clipboard.setData(ClipboardData(text: key));
    if (mounted) setState(() => _isCopied = true);
    showToast('Setup key copied.');
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Set up an authenticator app',
    description:
        'Then use its code here and whenever a one-time code is asked for.',
    children: [
      ..._buildInstall(),
      ..._buildAccount(),
      ..._buildCode(),
      if (_error != null)
        Text(_error!, style: kTextSm.colored(context.colors.destructive)),
    ],
  );

  List<Widget> _buildInstall() => [
    const _StepTitle(1, 'Install Google Authenticator on your phone'),
    const MutedText(
      'It is free and gives a new 6-digit code every 30 seconds, even without '
      'network.',
    ),
    Wrap(
      spacing: 8,
      children: [
        for (final (label, url) in const [
          ('Google Play (Android)', kAuthenticatorAndroidUrl),
          ('App Store (iPhone)', kAuthenticatorIosUrl),
        ])
          AppButton(
            label,
            trailingIcon: LucideIcons.externalLink,
            kind: ButtonKind.outline,
            size: ButtonSize.small,
            padded: true,
            onPressed: () => openLink(url),
          ),
      ],
    ),
  ];

  List<Widget> _buildAccount() {
    final account = _account;
    return [
      const _StepTitle(2, 'Add your account to the app'),
      if (account == null) ...[
        const FieldLabel('Your password'),
        AppTextInput(
          controller: _password,
          label: 'Your password',
          isPassword: true,
          autofillHints: const [AutofillHints.password],
          onChanged: (_) => setState(() {}),
        ),
        const MutedText(
          'To keep your account safe, type your password before the key is '
          'shown.',
          style: kTextXs,
        ),
        _buildButtons('Continue', _password.text.isEmpty ? null : _start),
      ] else ...[
        AppButton(
          'Add to authenticator app',
          icon: LucideIcons.smartphone,
          onPressed: () => openLink(account.uri),
        ),
        const MutedText(
          'On this phone. Nothing happens? Install Google Authenticator first '
          '(step 1).',
          style: kTextXs,
        ),
        const FieldLabel('Setup key'),
        _buildKey(account.key),
        const MutedText(
          'Or in Google Authenticator tap + → Enter a setup key, and paste this '
          'key.',
          style: kTextXs,
        ),
      ],
    ];
  }

  Widget _buildKey(String key) => Row(
    spacing: 8,
    children: [
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: context.colors.muted.withValues(alpha: 0.5),
            border: Border.all(color: context.colors.border),
            borderRadius: BorderRadius.circular(kRadiusMd),
          ),
          child: Text(
            // In groups of four, easier to read
            key.replaceAllMapped(RegExp('.{4}(?=.)'), (m) => '${m[0]} '),
            style: kTextSm.copyWith(fontFamily: 'monospace'),
          ),
        ),
      ),
      AppButton(
        _isCopied ? 'Copied' : 'Copy',
        icon: _isCopied ? LucideIcons.check : LucideIcons.copy,
        kind: ButtonKind.outline,
        size: ButtonSize.small,
        padded: true,
        onPressed: () => _copyKey(key),
      ),
    ],
  );

  List<Widget> _buildCode() => [
    const _StepTitle(3, 'Type the code the app shows'),
    if (_account == null)
      const MutedText(
        'After step 2, the app shows a 6-digit code for this account.',
      )
    else ...[
      CodeInput(
        controller: _code,
        label: '$kCodeLength-digit code',
        onChanged: () => setState(() {}),
      ),
      _buildButtons(
        'Turn on',
        _code.text.length == kCodeLength ? _confirm : null,
      ),
    ],
  ];

  Widget _buildButtons(String label, VoidCallback? onPressed) => Wrap(
    spacing: 8,
    children: [
      AppButton(label, busy: _isBusy, onPressed: onPressed),
      AppButton(
        'Cancel',
        kind: ButtonKind.ghost,
        onPressed: () => Navigator.pop(context),
      ),
    ],
  );
}

class _StepTitle extends StatelessWidget {
  final int number;
  final String title;

  const _StepTitle(this.number, this.title);

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return Row(
      spacing: 8,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Text('$number', style: kTextXs.semibold.colored(primary)),
        ),
        Expanded(child: Text(title, style: kTextSm.semibold)),
      ],
    );
  }
}
