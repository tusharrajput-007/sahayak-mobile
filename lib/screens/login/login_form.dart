import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/alert_box.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/toggles.dart';
import 'package:sahayak_mobile/screens/login/login_rules.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/utils/email_rule.dart';

/// Email, password and "Remember me". After the login the router opens the next page.
class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final _form = AppForm({
    'email': () => emailError(_email.text),
    'password': () => passwordError(_password.text),
  });
  bool _rememberMe = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _form.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy || !_form.validate()) return;
    FocusScope.of(context).unfocus(); // the keyboard would cover an error
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<Session>().login(
        _email.text.trim(),
        _password.text,
        rememberMe: _rememberMe,
      );
    } catch (e) {
      if (!mounted) return;
      _password.clear();
      _error = errorText(e);
      if (e is ApiException) _form.showFieldErrors(e.fields);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => AutofillGroup(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          form: _form,
          name: 'email',
          label: 'Email',
          required: true,
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.username],
        ),
        const SizedBox(height: 16),
        AppTextField(
          form: _form,
          name: 'password',
          label: 'Password',
          required: true,
          controller: _password,
          isPassword: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          onSubmitted: _login,
        ),
        // No 16 around the row and the button: their touch areas are taller than what they draw
        CheckboxRow(
          label: 'Remember me',
          value: _rememberMe,
          onChanged: (value) => setState(() => _rememberMe = value),
        ),
        if (_error != null) ...[
          ErrorAlert(_error!),
          const SizedBox(height: 10),
        ],
        AppButton('Log in', padded: true, busy: _busy, onPressed: _login),
      ],
    ),
  );
}
