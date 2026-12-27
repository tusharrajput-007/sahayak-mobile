import 'package:flutter/widgets.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/services/api.dart';

/// Errors of a form, the website's way: a field is checked when the user leaves it, then on
/// every change; a save checks all and goes to the first wrong one; the server's field errors
/// are shown under the same fields.
///
/// [_validators] holds a check per field name, in the order of the screen. Use the server's
/// field names, so that its errors find their place.
class AppForm extends ChangeNotifier {
  final Map<String, String? Function()> _validators;

  AppForm(this._validators);

  final _errors = <String, String>{};
  final _touched = <String>{};
  final _nodes = <String, FocusNode>{};
  bool isDirty = false;

  String? errorOf(String name) => _errors[name];

  /// A text was edited.
  void changed(String name) {
    isDirty = true;
    _errors.remove(name); // also an old error of the server
    if (_touched.contains(name)) _check(name);
    notifyListeners();
  }

  /// A value was picked or cleared. Pickers show "required" only after this or a save.
  void picked(String name) {
    _touched.add(name);
    changed(name);
  }

  /// The user left a text field.
  void left(String name) {
    _touched.add(name);
    // A server error stays until the text changes
    if (!_errors.containsKey(name)) _check(name);
    notifyListeners();
  }

  /// Checks every field. False when one is wrong.
  bool validate() {
    _touched.addAll(_validators.keys);
    _errors.clear();
    _validators.keys.forEach(_check);
    notifyListeners();
    _goToFirstError();
    return _errors.isEmpty;
  }

  /// Puts the server's messages under their fields; anything else becomes a toast.
  void showError(Object error) {
    if (error is ApiException) showFieldErrors(error.fields);
    if (_errors.isEmpty) return showErrorToast(error);
    _goToFirstError();
  }

  /// Only puts the messages under their fields, for a page that shows the error itself.
  void showFieldErrors(Map<String, String> fields) {
    for (final MapEntry(:key, :value) in fields.entries) {
      // "rules.0.minLevel" belongs to the field "rules"
      final name = key.split('.').first;
      if (_validators.containsKey(name)) _errors.putIfAbsent(name, () => value);
    }
    notifyListeners();
  }

  void _check(String name) {
    final error = _validators[name]?.call();
    if (error != null) _errors[name] = error;
  }

  void _goToFirstError() {
    final name = _validators.keys.where(_errors.containsKey).firstOrNull;
    final node = _nodes[name];
    final context = node?.context;
    if (context == null) return;
    Scrollable.ensureVisible(
      context,
      alignment: 0.5,
      duration: const Duration(milliseconds: 300),
    );
    node!.descendants
        .where((n) => n.canRequestFocus)
        .firstOrNull
        ?.requestFocus();
  }

  /// For AppField: knows where the field is and when the user leaves it.
  FocusNode nodeOf(String name) => _nodes.putIfAbsent(
    name,
    () => FocusNode(canRequestFocus: false, skipTraversal: true),
  );

  @override
  void dispose() {
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }
}
