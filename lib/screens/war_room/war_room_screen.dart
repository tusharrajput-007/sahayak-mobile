import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';

// Placeholder: the War Room page replaces this file.
class WarRoomScreen extends StatelessWidget {
  const WarRoomScreen({super.key});

  @override
  Widget build(BuildContext context) => const AppPage(
    children: [
      PageHeader(
        title: 'War Room',
        description: 'The live picture of the incident.',
      ),
    ],
  );
}
