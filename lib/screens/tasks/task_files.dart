import 'package:file_picker/file_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/spinner.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/components/dashed_box.dart';
import 'package:sahayak_mobile/screens/tasks/file_row.dart';
import 'package:sahayak_mobile/screens/tasks/task_rules.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// A file on the form. With neither an [id] nor an [error] it is still uploading.
class AttachedFile {
  final String name;
  String? id;
  int? sizeBytes;
  String? error;

  AttachedFile(this.name);

  bool get isUploading => id == null && error == null;
}

/// The attachments of a form. Each file is uploaded as soon as it is picked; the form sends
/// the ids of [files].
class TaskFiles extends StatefulWidget {
  final List<AttachedFile> files;

  /// A file was added, changed or removed.
  final VoidCallback onChanged;

  const TaskFiles({super.key, required this.files, required this.onChanged});

  @override
  State<TaskFiles> createState() => _TaskFilesState();
}

class _TaskFilesState extends State<TaskFiles> {
  Future<void> _pick() async {
    final List<PlatformFile> picked;
    try {
      picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: kUploadExtensions,
      );
    } on Exception catch (e) {
      return showErrorToast(e);
    }
    if (!mounted) return;
    final free = kTaskFormMaxFiles - widget.files.length;
    for (final file in picked.take(free)) {
      final row = AttachedFile(file.name);
      widget.files.add(row);
      _upload(file, row);
    }
    widget.onChanged();
  }

  Future<void> _upload(PlatformFile file, AttachedFile row) async {
    try {
      final problem = uploadProblem(file.name, await file.length());
      if (problem != null) {
        row.error = problem;
      } else {
        final saved = await api.upload(
          '/files',
          file.name,
          await file.readAsBytes(),
        );
        row
          ..sizeBytes = saved['sizeBytes']
          ..id = saved['id'];
      }
    } catch (e) {
      row.error = errorText(e);
    }
    if (mounted) widget.onChanged();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text('Attachments', style: kTextSm.medium),
      DashedBox(
        color: context.colors.input,
        width: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            children: [
              Icon(
                LucideIcons.paperclip,
                size: 20,
                color: context.colors.mutedForeground,
              ),
              AppButton(
                'Choose files',
                kind: ButtonKind.link,
                onPressed: widget.files.length < kTaskFormMaxFiles
                    ? _pick
                    : null,
              ),
              Text(
                '$kUploadTypesText. Up to $kUploadMaxMb MB each, at most $kTaskFormMaxFiles files.',
                textAlign: TextAlign.center,
                style: kTextXs.colored(context.colors.mutedForeground),
              ),
            ],
          ),
        ),
      ),
      for (final file in widget.files)
        FileRow(
          file.name,
          icon: file.isUploading
              ? const Spinner()
              : const Icon(LucideIcons.fileText),
          below: file.error != null
              ? Text(
                  file.error!,
                  style: kTextXs.colored(context.colors.destructive),
                )
              : MutedText(
                  file.isUploading
                      ? 'Uploading…'
                      : formatBytes(file.sizeBytes!),
                  style: kTextXs,
                ),
          isError: file.error != null,
          trailing: [
            AppIconButton(
              LucideIcons.x,
              label: 'Remove ${file.name}',
              size: 28,
              onPressed: file.isUploading
                  ? null
                  : () {
                      widget.files.remove(file);
                      widget.onChanged();
                    },
            ),
          ],
        ),
    ],
  );
}
