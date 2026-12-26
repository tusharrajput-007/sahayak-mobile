import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// "09:30 AM IST"
class IstClock extends StatefulWidget {
  const IstClock({super.key});

  @override
  State<IstClock> createState() => _IstClockState();
}

class _IstClockState extends State<IstClock> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(kClockTick, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      Text(formatTime(DateTime.now()), style: kTextSm.tabular),
      const MutedText('IST'),
    ],
  );
}
