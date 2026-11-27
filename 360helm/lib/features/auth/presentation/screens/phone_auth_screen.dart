import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_ext.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../phone_auth_controller.dart';
import '../widgets/auth_scaffold.dart';

class PhoneAuthScreen extends ConsumerStatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  ConsumerState<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends ConsumerState<PhoneAuthScreen> {
  static const _resendAfter = 30;

  final _phoneForm = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _code = TextEditingController();
  Timer? _ticker;
  int _secondsLeft = 0;

  @override
  void dispose() {
    _ticker?.cancel();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _ticker?.cancel();
    setState(() => _secondsLeft = _resendAfter);
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _secondsLeft <= 1) {
        t.cancel();
        if (mounted) setState(() => _secondsLeft = 0);
        return;
      }
      setState(() => _secondsLeft--);
    });
  }

  void _sendCode({bool resend = false}) {
    if (!resend && !_phoneForm.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    ref
        .read(phoneAuthControllerProvider.notifier)
        .sendCode(Validators.normalizePhone(_phone.text), resend: resend);
  }

  void _verify() {
    final code = Validators.westernDigits(_code.text.trim());
    if (Validators.smsCode(code) != null) {
      context.showSnack(context.l10n.errorInvalidCode, error: true);
      return;
    }
    ref.read(phoneAuthControllerProvider.notifier).verify(code);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(phoneAuthControllerProvider);

    ref.listen(phoneAuthControllerProvider, (prev, next) {
      if (next.error != null && prev?.error != next.error) {
        context.showSnack(errorText(l, next.error!), error: true);
      }
      if (next.codeSentAt != null && next.codeSentAt != prev?.codeSentAt) {
        _code.clear();
        _startCountdown();
      }
    });

    final codeStep = state.step == PhoneStep.enterCode;

    return AuthScaffold(
      title: l.phoneSignIn,
      subtitle: codeStep ? l.codeSentTo(state.phone) : l.phoneHint,
      showBack: true,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(begin: const Offset(0.05, 0), end: Offset.zero).animate(a),
            child: child,
          ),
        ),
        child: codeStep ? _codeStep(l, state) : _phoneStep(l, state),
      ),
    );
  }

  Widget _phoneStep(AppLocalizations l, PhoneAuthState state) => Form(
        key: _phoneForm,
        child: Column(
          key: const ValueKey('phone'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Phone numbers are always LTR, even in Arabic.
            Directionality(
              textDirection: TextDirection.ltr,
              child: TextFormField(
                key: const Key('phone_input'),
                controller: _phone,
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s\-()٠-٩۰-۹]'))],
                onFieldSubmitted: (_) => _sendCode(),
                decoration: InputDecoration(
                  labelText: l.phoneNumber,
                  hintText: '+971 50 123 4567',
                  prefixIcon: const Icon(Icons.phone_iphone_rounded),
                ),
                validator: (v) => Validators.phone(v)?.text(l),
              ),
            ),
            const SizedBox(height: 24),
            GradientButton(label: l.sendCode, loading: state.loading, onPressed: _sendCode),
          ],
        ),
      );

  Widget _codeStep(AppLocalizations l, PhoneAuthState state) => Column(
        key: const ValueKey('code'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: TextField(
              key: const Key('otp_input'),
              controller: _code,
              autofocus: true,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              maxLength: 6,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28, letterSpacing: 14, fontWeight: FontWeight.w700),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹]'))],
              onChanged: (v) {
                if (v.length == 6) _verify();
              },
              decoration: InputDecoration(counterText: '', hintText: '••••••', labelText: l.enterCode),
            ),
          ),
          const SizedBox(height: 24),
          GradientButton(label: l.verify, loading: state.loading, onPressed: _verify),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: state.loading ? null : ref.read(phoneAuthControllerProvider.notifier).editNumber,
                child: Text(l.changeNumber),
              ),
              TextButton(
                onPressed: _secondsLeft > 0 || state.loading ? null : () => _sendCode(resend: true),
                child: Text(_secondsLeft > 0 ? l.resendIn(_secondsLeft) : l.resendCode),
              ),
            ],
          ),
        ],
      );
}
