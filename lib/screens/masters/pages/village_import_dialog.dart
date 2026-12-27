import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/picker_box.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:sahayak_mobile/services/retry.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

final _count = NumberFormat.decimalPattern('en_IN');

/// Adds and updates blocks and villages from the file of the Local Government Directory.
/// Pops true when something was imported.
class VillageImportDialog extends StatefulWidget {
  const VillageImportDialog({super.key});

  @override
  State<VillageImportDialog> createState() => _VillageImportDialogState();
}

class _VillageImportDialogState extends State<VillageImportDialog> {
  List<dynamic> _states = const [];
  String? _stateId;
  PlatformFile? _file;
  String? _error;
  bool _tooBig = false;
  bool _busy = false;
  Map<String, dynamic>? _result;

  @override
  void initState() {
    super.initState();
    _loadStates();
  }

  Future<void> _loadStates() async {
    try {
      final states = await withRetries(() => fetchLookup('states'));
      if (!mounted) return;
      setState(() {
        _states = states;
        // Officers of one state need not pick it
        if (states.length == 1) _stateId = states.single['id'];
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = errorDetail(e));
    }
  }

  Future<void> _pickFile() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: kImportExtensions,
      );
      if (file == null) return;
      final size = await file.length() ?? 0;
      if (!mounted) return;
      setState(() {
        _file = file;
        _tooBig = size > kImportMaxMb * 1024 * 1024;
        _error = null;
      });
    } on Exception catch (e) {
      showErrorToast(e);
    }
  }

  Future<void> _import() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await api.upload(
        '/villages/import',
        _file!.name,
        await _file!.readAsBytes(),
        query: {'stateId': _stateId},
      );
      if (mounted) setState(() => _result = result);
    } catch (e) {
      if (mounted) setState(() => _error = errorDetail(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final canImport = _file != null && !_tooBig;
    return PopScope(
      // However it is closed, the page must know that there are new villages
      canPop: result == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && result != null) Navigator.pop(context, true);
      },
      child: AppDialog(
        title: 'Import LGD village file',
        description:
            'The LGD villages download (.xlsx or .csv, up to $kImportMaxMb MB) with district, sub-district and village names and codes. Blocks and villages are added or updated by LGD code; states and districts must already be in SAHAYAK. Pick the state when the file has no state column (LGD\'s download for one state).',
        busy: _busy,
        actions: [
          if (result == null)
            AppButton(
              'Import',
              busy: _busy,
              onPressed: canImport ? _import : null,
            ),
          AppButton(
            result == null ? 'Cancel' : 'Close',
            kind: ButtonKind.outline,
            onPressed: _busy ? null : () => Navigator.maybePop(context),
          ),
        ],
        children: [if (result == null) _form() else _ImportResult(result)],
      ),
    );
  }

  Widget _form() {
    final error = _tooBig ? 'The file can be up to $kImportMaxMb MB.' : _error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        const FieldLabel('State'),
        AppSelect(
          options: lookupOptions(_states),
          value: _stateId,
          placeholder: 'Select state (for a file without a state column)',
          enabled: !_busy,
          onChanged: (id) => setState(() => _stateId = id),
        ),
        const SizedBox(),
        const FieldLabel('File'),
        PickerBox(
          text: _file?.name,
          placeholder: 'No file chosen',
          leadingIcon: LucideIcons.upload,
          onTap: _busy ? null : _pickFile,
        ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: kTextSm.colored(context.colors.destructive),
            ),
          ),
      ],
    );
  }
}

class _ImportResult extends StatelessWidget {
  final Map<String, dynamic> result;

  const _ImportResult(this.result);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final List<dynamic> errors = result['errors'];
    final int total = result['errorsTotal'];
    final shown = total > errors.length
        ? ' (first ${errors.length} of ${_count.format(total)})'
        : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.muted,
            borderRadius: BorderRadius.circular(kRadiusMd),
          ),
          child: Column(
            spacing: 4,
            children: [
              for (final (label, key) in const [
                ('Rows read', 'rows'),
                ('Blocks added', 'blocksCreated'),
                ('Blocks updated', 'blocksUpdated'),
                ('Villages added', 'villagesCreated'),
                ('Villages updated', 'villagesUpdated'),
                ('Villages unchanged', 'unchanged'),
                ('Rows with errors', 'errorsTotal'),
              ])
                Row(
                  children: [
                    Expanded(child: MutedText(label)),
                    Text(
                      _count.format(result[key]),
                      style: kTextSm.semibold.tabular,
                    ),
                  ],
                ),
            ],
          ),
        ),
        if (errors.isNotEmpty) ...[
          Text('Rows not imported$shown', style: kTextSm.medium),
          Container(
            constraints: const BoxConstraints(maxHeight: kInnerListHeight),
            decoration: BoxDecoration(
              border: Border.all(color: c.border),
              borderRadius: BorderRadius.circular(kRadiusMd),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.all(8),
              itemCount: errors.length,
              itemBuilder: (_, i) => Text.rich(
                TextSpan(
                  text: 'Row ${errors[i]['row']}: ',
                  style: kTextXs.tabular.colored(c.mutedForeground),
                  children: [
                    TextSpan(
                      text: errors[i]['message'],
                      style: TextStyle(color: c.foreground),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
