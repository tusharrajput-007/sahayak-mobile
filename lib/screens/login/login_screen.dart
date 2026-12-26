import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/alert_box.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/toggles.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/session.dart';

// Placeholder: a plain working form. The Login page replaces this file.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final _form = AppForm({
    'email': () => _email.text.trim().isEmpty ? 'Email is required.' : null,
    'password': () => _password.text.isEmpty ? 'Password is required.' : null,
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
      _error = errorText(e);
      _password.clear();
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
        children: [
          AppTextField(
            form: _form,
            name: 'email',
            label: 'Email',
            required: true,
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          AppTextField(
            form: _form,
            name: 'password',
            label: 'Password',
            required: true,
            controller: _password,
            isPassword: true,
            onSubmitted: _login,
          ),
          const SizedBox(height: 16),
          CheckboxRow(
            label: 'Remember me',
            value: _rememberMe,
            onChanged: (value) => setState(() => _rememberMe = value),
          ),
          const SizedBox(height: 16),
          if (_error != null) ...[
            ErrorAlert(_error!),
            const SizedBox(height: 16),
          ],
          AppButton('Log in', busy: _busy, onPressed: _login),
        ],
      ),
    ),
  );
}
