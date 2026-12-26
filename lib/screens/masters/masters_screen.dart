import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';
import 'package:sahayak_mobile/components/layout/masters_tabs.dart';
import 'package:sahayak_mobile/navigation.dart';

// Placeholder: the Masters pages replace this file.
class MastersScreen extends StatelessWidget {
  final NavItem item;

  const MastersScreen({super.key, required this.item});

  @override
  Widget build(BuildContext context) => AppPage(
    banner: const MastersTabs(),
    children: [PageHeader(title: item.title)],
  );
}
