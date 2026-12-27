import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/war_room.dart';
import 'package:sahayak_mobile/screens/war_room/one_time_code_field.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Closes an operation center in two steps: what is still open (with a reason when something
/// is), then a one-time code. Pops true when it was closed.
class CloseDialog extends StatefulWidget {
  final String incidentId;
  final String? code;
  final String name;

  const CloseDialog({
    super.key,
    required this.incidentId,
    required this.code,
    required this.name,
  });

  @override
  State<CloseDialog> createState() => _CloseDialogState();
}

class _CloseDialogState extends State<CloseDialog> {
  String get _path => '/incidents/${widget.incidentId}';

  late final _check = LiveQuery(
    () async => CloseCheck.fromJson(await api.get('$_path/close-check')),
  )..addListener(() => setState(() {}));
  final _reason = TextEditingController();
  final _otp = TextEditingController();
  Timer? _ticker;
  SentCode? _sent;
  bool _isCodeStep = false;
  bool _useApp = false;
  bool _isSending = false;
  bool _isClosing = false;
  Object? _error;

  int get _resendIn {
    final wait = _sent?.resendAt.difference(DateTime.now()).inMilliseconds;
    return wait == null || wait <= 0 ? 0 : (wait / 1000).ceil();
  }

  bool get _anyOpen => _check.data?.anyOpen ?? false;
  bool get _isReasonOk => !_anyOpen || _reason.text.trim().length >= 3;

  @override
  void dispose() {
    _check.dispose();
    _reason.dispose();
    _otp.dispose();
    _ticker?.cancel();
    super.dispose();
  }

  void _goToCode() {
    setState(() => _isCodeStep = true);
    if (_sent == null) _sendCode();
  }

  Future<void> _sendCode() async {
    setState(() {
      _isSending = true;
      _error = null;
    });
    try {
      final sent = SentCode.fromJson(await api.post('$_path/close-otp'));
      if (!mounted) return;
      setState(() => _sent = sent);
      _ticker ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() {}),
      );
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
    if (mounted) setState(() => _isSending = false);
  }

  Future<void> _close() async {
    setState(() {
      _isClosing = true;
      _error = null;
    });
    final reason = _reason.text.trim();
    try {
      final result = await api.post('$_path/close', {
        'reason': reason.isEmpty ? null : reason,
        'otp': _otp.text,
        'otpMethod': _useApp ? 'authenticator' : 'sent',
      });
      final int ended = result['meetingsEnded'];
      final endedText = switch (ended) {
        0 => '',
        1 => ' 1 live meeting was ended.',
        _ => ' $ended live meetings were ended.',
      };
      showToast(
        'Operation center ${widget.code ?? widget.name} is closed.$endedText',
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isClosing = false;
        _error = e;
        // The reason is on the first step
        if (e is ApiException && e.fields.containsKey('reason')) {
          _isCodeStep = false;
        }
      });
    }
  }

  String _errorMessage(Object error) => error is ApiException
      ? error.fields['reason'] ?? error.fields['otp'] ?? error.message
      : errorText(error);

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return AppDialog(
      title: 'Close operation center ${widget.code ?? ''}'.trim(),
      description: _isCodeStep
          ? '${widget.name}. To close it, enter your one-time code.'
          : '${widget.name}. After closing, nobody can add tasks or meetings to '
                'it, and it is removed from the list of open operation centers. '
                'This cannot be undone.',
      busy: _isClosing,
      actions: _isCodeStep ? _codeActions() : _checkActions(),
      children: [
        _isCodeStep ? _buildCodeStep() : _buildCheckStep(),
        if (error != null) _ErrorLine(_errorMessage(error)),
      ],
    );
  }

  List<Widget> _codeActions() => [
    AppButton(
      'Close with this code',
      kind: ButtonKind.destructive,
      busy: _isClosing,
      onPressed: _otp.text.length == kCodeLength ? _close : null,
    ),
    AppButton(
      'Back',
      kind: ButtonKind.outline,
      onPressed: _isClosing ? null : () => setState(() => _isCodeStep = false),
    ),
  ];

  List<Widget> _checkActions() => [
    AppButton(
      _anyOpen ? 'Close anyway' : 'Close operation center',
      kind: ButtonKind.destructive,
      onPressed: _check.data != null && _isReasonOk ? _goToCode : null,
    ),
    AppButton(
      'Cancel',
      kind: ButtonKind.outline,
      onPressed: () => Navigator.pop(context),
    ),
  ];

  Widget _buildCheckStep() {
    final check = _check.data;
    if (_check.error != null) return _ErrorLine(errorText(_check.error!));
    if (check == null) return const Skeleton(height: 80);
    if (!check.anyOpen) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          const MutedText(
            'All meetings and tasks are finished. It is safe to close.',
          ),
          const FieldLabel('Note (optional)'),
          _buildReason('Note (optional)', lines: 2),
        ],
      );
    }
    const question = 'Why are you closing it now?';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _UnfinishedWork(check.warnings),
        const FieldLabel('$question ', required: true),
        _buildReason(
          question,
          lines: 3,
          hint:
              'For example: flood water receded, remaining work handed to the '
              'district office.',
          autofocus: true,
        ),
      ],
    );
  }

  Widget _buildReason(
    String label, {
    required int lines,
    String? hint,
    bool autofocus = false,
  }) => AppTextInput(
    controller: _reason,
    label: label,
    hint: hint,
    lines: lines,
    maxLength: 500,
    showCount: false,
    autofocus: autofocus,
    onChanged: (_) => setState(() {}),
  );

  Widget _buildCodeStep() {
    final sent = _sent;
    final wait = _resendIn;
    return OneTimeCodeField(
      controller: _otp,
      useApp: _useApp,
      onChanged: () => setState(() {}),
      onMethodChanged: (useApp) => setState(() {
        _useApp = useApp;
        _otp.clear();
      }),
      sendControls: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          AppButton(
            sent == null
                ? 'Send me a code'
                : wait > 0
                ? 'Send a new code in $wait s'
                : 'Send a new code',
            icon: LucideIcons.keyRound,
            kind: ButtonKind.outline,
            busy: _isSending,
            onPressed: wait > 0 ? null : _sendCode,
          ),
          if (sent != null)
            MutedText(
              'Sent to ${sent.email} and ${sent.mobile}. '
              'It works for $kCodeMinutes minutes.',
            ),
        ],
      ),
    );
  }
}

class _ErrorLine extends StatelessWidget {
  final String message;

  const _ErrorLine(this.message);

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(message, style: kTextSm.colored(context.colors.destructive)),
  );
}

/// The amber box with what is still open.
class _UnfinishedWork extends StatelessWidget {
  final List<String> warnings;

  const _UnfinishedWork(this.warnings);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = kTextSm.colored(c.warningSoftForeground);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: c.warningSoft,
        border: Border.all(color: c.warning.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(kRadiusLg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Icon(LucideIcons.triangleAlert, color: c.foreground),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  'This operation center still has unfinished work',
                  style: style.medium,
                ),
                for (final warning in warnings)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Text('•', style: style),
                      Expanded(child: Text(warning, style: style)),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
