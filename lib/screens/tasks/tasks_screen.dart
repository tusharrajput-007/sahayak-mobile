import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';

// Placeholder: the Tasks page replaces this file.
class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context) => const AppPage(
    children: [
      PageHeader(
        title: 'Tasks',
        description: 'One owner, one deadline each; the reminder ladder chases owners until it is done.',
      ),
    ],
  );
}
