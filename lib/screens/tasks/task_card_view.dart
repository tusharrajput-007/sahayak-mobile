import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_card.dart';
import 'package:sahayak_mobile/models/task_card.dart';

// Placeholder: the Tasks page replaces this file. The War Room shows these cards too, so the
// constructor stays as it is.
class TaskCardView extends StatelessWidget {
  final TaskCard task;
  final VoidCallback? onTap;

  const TaskCardView({super.key, required this.task, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AppCard(child: Text('${task.code} · ${task.title}')),
  );
}
