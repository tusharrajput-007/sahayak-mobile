import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_card.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/screens/masters/irs_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Says whether a state uses the standard IRS list, which can be copied to change it.
class IrsSummary extends StatefulWidget {
  final String stateId;

  /// A new number loads the summary again.
  final int version;
  final VoidCallback onCustomised;

  const IrsSummary({
    super.key,
    required this.stateId,
    required this.version,
    required this.onCustomised,
  });

  @override
  State<IrsSummary> createState() => _IrsSummaryState();
}

class _IrsSummaryState extends State<IrsSummary> {
  late Future<dynamic> _summary = _load();
  bool _busy = false;

  Future<dynamic> _load() => api.get('/$kIrsPath/summary/${widget.stateId}');

  @override
  void didUpdateWidget(IrsSummary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.version != widget.version) _summary = _load();
  }

  Future<void> _customise() async {
    setState(() => _busy = true);
    try {
      final result = await api.post('/$kIrsPath/customise/${widget.stateId}');
      showToast(
        '${result['created']} posts copied from the standard list. Edit them, set default holders and qualified officers.',
      );
      widget.onCustomised();
    } catch (e) {
      showToast(errorDetail(e), kind: ToastKind.error);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _summary,
    builder: (context, snapshot) {
      // Nothing while loading or after an error, as on the website
      final summary = snapshot.data;
      if (summary == null) return const SizedBox();
      final String state = summary['stateName'];
      if (summary['customised']) {
        final int count = summary['activeCount'];
        return MutedText(
          '$state uses its own IRS list: $count active post${count == 1 ? '' : 's'} (only these are copied into a new operation center${summary['hasCommander'] ? ').' : ', plus a standard Incident Commander post because none is active).'}',
        );
      }
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  '$state uses the standard IRS list (${kStandardIrsPosts.length} posts).',
                  style: kTextSm.medium,
                ),
                MutedText(kStandardIrsPosts.join(' · '), style: kTextXs),
              ],
            ),
            if (context.read<Session>().can('$kIrsResource:create'))
              AppButton('Customise', busy: _busy, onPressed: _customise),
          ],
        ),
      );
    },
  );
}
