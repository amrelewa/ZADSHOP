import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/auth_repository.dart';
import 'auth_providers.dart';

enum PhoneStep { enterPhone, enterCode }

class PhoneAuthState {
  const PhoneAuthState({
    this.step = PhoneStep.enterPhone,
    this.phone = '',
    this.verificationId,
    this.resendToken,
    this.loading = false,
    this.error,
    this.codeSentAt,
  });

  final PhoneStep step;
  final String phone;
  final String? verificationId;
  final int? resendToken;
  final bool loading;
  final Object? error;
  final DateTime? codeSentAt;

  PhoneAuthState copyWith({
    PhoneStep? step,
    String? phone,
    String? verificationId,
    int? resendToken,
    bool? loading,
    Object? error,
    bool clearError = false,
    DateTime? codeSentAt,
  }) =>
      PhoneAuthState(
        step: step ?? this.step,
        phone: phone ?? this.phone,
        verificationId: verificationId ?? this.verificationId,
        resendToken: resendToken ?? this.resendToken,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
        codeSentAt: codeSentAt ?? this.codeSentAt,
      );
}

final phoneAuthControllerProvider =
    NotifierProvider.autoDispose<PhoneAuthController, PhoneAuthState>(PhoneAuthController.new);

class PhoneAuthController extends Notifier<PhoneAuthState> {
  @override
  PhoneAuthState build() => const PhoneAuthState();

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  /// Sends (or re-sends) the SMS code.
  Future<void> sendCode(String phone, {bool resend = false}) async {
    state = state.copyWith(loading: true, clearError: true, phone: phone);
    try {
      final result = await _repo.startPhoneVerification(
        phone,
        resendToken: resend ? state.resendToken : null,
      );
      if (!ref.mounted) return;
      switch (result) {
        case PhoneCodeSent(:final verificationId, :final resendToken):
          state = state.copyWith(
            step: PhoneStep.enterCode,
            verificationId: verificationId,
            resendToken: resendToken,
            loading: false,
            codeSentAt: DateTime.now(),
          );
        case PhoneAutoVerified():
          // Signed in already — the router will redirect to Home.
          state = state.copyWith(loading: false);
      }
    } catch (e) {
      if (ref.mounted) state = state.copyWith(loading: false, error: e);
    }
  }

  Future<void> verify(String code) async {
    final id = state.verificationId;
    if (id == null) return;
    state = state.copyWith(loading: true, clearError: true);
    try {
      await _repo.confirmSmsCode(verificationId: id, smsCode: code);
      if (ref.mounted) state = state.copyWith(loading: false);
    } catch (e) {
      if (ref.mounted) state = state.copyWith(loading: false, error: e);
    }
  }

  void editNumber() => state = PhoneAuthState(phone: state.phone);
}
