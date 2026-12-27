import 'package:flutter/widgets.dart';
import 'package:sahayak_mobile/services/api.dart';

/// For a dialog or form that shows the error of its own save.
mixin SavesInPlace<T extends StatefulWidget> on State<T> {
  bool isSaving = false;
  String? saveError;

  /// True when [write] worked.
  Future<bool> save(Future<void> Function() write) async {
    setState(() {
      isSaving = true;
      saveError = null;
    });
    try {
      await write();
      return true;
    } catch (e) {
      saveError = errorDetail(e);
      return false;
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  /// Closes the dialog with the answer of [write] when that worked.
  Future<void> saveAndClose<R>(Future<R> Function() write) async {
    R? answer;
    final worked = await save(() async => answer = await write());
    // Cancel or a logout may have closed this dialog: a pop would close another page
    if (worked && mounted && ModalRoute.of(context)!.isCurrent) {
      Navigator.pop(context, answer);
    }
  }
}
