import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/utils/l10n_ext.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../core/widgets/legal_links.dart';
import '../../../../core/widgets/or_divider.dart';
import '../auth_controller.dart';
import '../widgets/auth_error_listener.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/social_buttons.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    await ref.read(authControllerProvider.notifier).signInWithEmail(_email.text, _password.text);
    // On success the router redirects to Home automatically.
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final busy = ref.watch(authControllerProvider).isLoading;

    return AuthErrorListener(
      child: AuthScaffold(
        title: l.welcomeBack,
        child: AutofillGroup(
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('login_email'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: l.email, prefixIcon: const Icon(Icons.alternate_email)),
                  validator: (v) => Validators.email(v)?.text(l),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('login_password'),
                  controller: _password,
                  obscureText: _obscure,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: l.password,
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) => Validators.required(v)?.text(l),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => context.push(Routes.forgotPassword),
                    child: Text(l.forgotPassword),
                  ),
                ),
                const SizedBox(height: 4),
                GradientButton(label: l.signIn, loading: busy, onPressed: _submit),
                const SizedBox(height: 24),
                OrDivider(label: l.or),
                const SizedBox(height: 24),
                const SocialButtons(),
                const SizedBox(height: 16),
                const LegalNotice(),
                const SizedBox(height: 24),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l.noAccount),
                    TextButton(onPressed: () => context.push(Routes.signUp), child: Text(l.signUp)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
