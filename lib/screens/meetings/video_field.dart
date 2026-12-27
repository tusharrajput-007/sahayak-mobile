import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_draft.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/open_link.dart';

/// Which providers SAHAYAK creates links for, and with which account
/// (GET /meta/integrations; empty until it is loaded).
class VideoAccounts {
  final Map<String, dynamic> _json;

  const VideoAccounts([this._json = const {}]);

  bool isAutomatic(String? provider) => _of(provider)?['enabled'] ?? false;

  bool get hasAutomatic => kVideoProviders.keys.any(isAutomatic);

  String? account(String? provider) => _of(provider)?['account'];

  Map<String, dynamic>? _of(String? provider) =>
      _json[kVideoProviders[provider]?.integrationKey];

  /// The meeting's link belongs to our account, so SAHAYAK keeps it up to date.
  bool ownsLinkOf(MeetingDetail? meeting) =>
      meeting?.videoLink != null &&
      meeting!.videoAccount != null &&
      isAutomatic(meeting.videoProvider) &&
      meeting.videoAccount == account(meeting.videoProvider);
}

/// The provider, and its link: made by SAHAYAK, or pasted by hand.
class VideoField extends StatelessWidget {
  final AppForm form;
  final MeetingDraft draft;
  final VideoAccounts accounts;
  final TextEditingController link;
  final ValueChanged<String?> onProvider;

  const VideoField({
    super.key,
    required this.form,
    required this.draft,
    required this.accounts,
    required this.link,
    required this.onProvider,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      AppField(
        form: form,
        name: 'videoProvider',
        label: 'Video conference (optional)',
        child: AppSelect(
          options: [
            const Option('', 'No video link'),
            for (final MapEntry(:key, :value) in kVideoProviders.entries)
              Option(key, value.label),
          ],
          value: draft.videoProvider ?? '',
          onChanged: (value) => onProvider(value.isEmpty ? null : value),
        ),
      ),
      if (!accounts.isAutomatic(draft.videoProvider))
        AppField(
          form: form,
          name: 'videoLink',
          label: null,
          checkOnLeave: true,
          child: AppTextInput(
            controller: link,
            label: 'Meeting link',
            hint: 'https://meet.google.com/…',
            keyboardType: TextInputType.url,
            onChanged: (_) => form
              ..changed('videoLink')
              ..changed('videoProvider'),
          ),
        )
      else if (draft.videoLink.isEmpty)
        MutedText(_newLinkText())
      else
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _LinkText(draft.videoLink),
            MutedText(_linkNote(), style: kTextXs),
          ],
        ),
    ],
  );

  String _newLinkText() {
    final provider = kVideoProviders[draft.videoProvider]!;
    return 'A ${provider.link} will be created automatically '
        '(${provider.accountLabel}: ${accounts.account(draft.videoProvider)}).';
  }

  String _linkNote() {
    final provider = kVideoProviders[draft.videoProvider]!;
    final record = draft.record;
    if (accounts.ownsLinkOf(record) &&
        record!.videoProvider == draft.videoProvider) {
      return 'Created automatically (${provider.accountLabel}: '
          '${record.videoAccount}). Updated when ${provider.syncedFields}.';
    }
    final origin = record?.videoAccount == null
        ? 'was added by hand'
        : 'belongs to ${record!.videoAccount}';
    return 'This ${provider.linkShort} $origin and is not updated '
        'automatically. For an automatic link, choose No video link and then '
        '${provider.label}.';
  }
}

class _LinkText extends StatelessWidget {
  final String url;

  const _LinkText(this.url);

  @override
  Widget build(BuildContext context) {
    final color = context.colors.primary;
    return Semantics(
      link: true,
      child: InkWell(
        onTap: () => openLink(url),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kControlHeight),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Flexible(
                child: Text(
                  url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: kTextSm.medium.colored(color),
                ),
              ),
              Icon(LucideIcons.externalLink, size: 14, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
