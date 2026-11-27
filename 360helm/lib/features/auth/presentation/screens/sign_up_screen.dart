import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_ext.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../core/widgets/legal_links.dart';
import '../../../../core/widgets/or_divider.dart';
import '../auth_controller.dart';
import '../widgets/auth_error_listener.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/social_buttons.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    await ref.read(authControllerProvider.notifier).signUpWithEmail(_name.text, _email.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final busy = ref.watch(authControllerProvider).isLoading;

    return AuthErrorListener(
      child: AuthScaffold(
        title: l.createYourAccount,
        showBack: true,
        child: AutofillGroup(
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: l.fullName, prefixIcon: const Icon(Icons.person_outline)),
                  validator: (v) => Validators.required(v)?.text(l),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: l.email, prefixIcon: const Icon(Icons.alternate_email)),
                  validator: (v) => Validators.email(v)?.text(l),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l.password,
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) => Validators.password(v)?.text(l),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirm,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(labelText: l.confirmPassword, prefixIcon: const Icon(Icons.lock_outline)),
                  validator: (v) => Validators.confirmPassword(v, _password.text)?.text(l),
                ),
                const SizedBox(height: 24),
                GradientButton(label: l.signUp, loading: busy, onPressed: _submit),
                const SizedBox(height: 24),
                OrDivider(label: l.or),
                const SizedBox(height: 24),
                const SocialButtons(),
                const SizedBox(height: 16),
                const LegalNotice(),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l.haveAccount),
                    TextButton(onPressed: () => context.pop(), child: Text(l.signIn)),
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
