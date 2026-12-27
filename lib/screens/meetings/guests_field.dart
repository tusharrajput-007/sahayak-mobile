import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_draft.dart';
import 'package:sahayak_mobile/screens/meetings/removable_chip.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Invites people without an account by their email address.
class GuestsField extends StatefulWidget {
  final List<Guest> guests;
  final ValueChanged<List<Guest>> onChanged;

  const GuestsField({super.key, required this.guests, required this.onChanged});

  @override
  State<GuestsField> createState() => _GuestsFieldState();
}

class _GuestsFieldState extends State<GuestsField> {
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    _mobile.dispose();
    super.dispose();
  }

  void _add() {
    final (:guest, :error) = parseGuest(
      _email.text,
      _name.text,
      _mobile.text,
      widget.guests,
    );
    setState(() => _error = error);
    if (guest == null) return;
    _email.clear();
    _name.clear();
    _mobile.clear();
    widget.onChanged([...widget.guests, guest]);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      AppTextInput(
        controller: _email,
        label: 'Guest email',
        hint: 'guest@example.com',
        keyboardType: TextInputType.emailAddress,
        onChanged: (_) => setState(() => _error = null),
        onSubmitted: _add,
      ),
      AppTextInput(
        controller: _name,
        label: 'Guest name',
        hint: 'Name (optional)',
        capitalization: TextCapitalization.words,
      ),
      AppTextInput(
        controller: _mobile,
        label: 'Guest mobile',
        hint: 'Mobile (optional)',
        keyboardType: TextInputType.phone,
        maxLength: kMobileLength,
      ),
      AppButton(
        'Add guest',
        icon: LucideIcons.plus,
        kind: ButtonKind.outline,
        onPressed: _add,
      ),
      if (_error != null)
        Semantics(
          liveRegion: true,
          child: Text(
            _error!,
            style: kTextSm.medium.colored(context.colors.destructive),
          ),
        ),
      if (widget.guests.isNotEmpty)
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final guest in widget.guests)
              RemovableChip(
                label: guest.name == null
                    ? guest.email
                    : '${guest.name} <${guest.email}>',
                note: guest.mobile,
                removeLabel: 'Remove ${guest.email}',
                outlined: true,
                onRemove: () => widget.onChanged([
                  for (final other in widget.guests)
                    if (other != guest) other,
                ]),
              ),
          ],
        ),
    ],
  );
}
