import 'package:file_picker/file_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/services/api.dart';

/// Downloads a file and lets the user choose where to keep it. Errors become a toast.
Future<void> downloadFile(String path, {Map<String, dynamic>? query}) async {
  try {
    final file = await api.download(path, query: query);
    final saved = await FilePicker.saveFile(
      fileName: file.name,
      bytes: file.bytes,
    );
    // Null = the user closed the save dialog
    if (saved != null) showToast('Downloaded ${file.name}.');
  } catch (e) {
    showErrorToast(e);
  }
}

/// Export of a list as Excel, with the list's filters.
class ExportButton extends StatefulWidget {
  /// The list, e.g. "/meetings"; "/export" is added.
  final String path;
  final Map<String, dynamic>? query;

  const ExportButton({super.key, required this.path, this.query});

  @override
  State<ExportButton> createState() => _ExportButtonState();
}

class _ExportButtonState extends State<ExportButton> {
  bool _busy = false;

  Future<void> _export() async {
    setState(() => _busy = true);
    await downloadFile('${widget.path}/export', query: widget.query);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => AppButton(
    'Export',
    icon: LucideIcons.download,
    kind: ButtonKind.outline,
    busy: _busy,
    onPressed: _export,
  );
}
