import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/user_profile_repository.dart';
import 'user_avatar.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: ref.read(userProfileProvider).value?.displayName ?? ref.read(authStateProvider).value?.displayName ?? '',
  );
  File? _picked;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 512, maxHeight: 512, imageQuality: 85);
    if (x != null) setState(() => _picked = File(x.path));
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      String? photoUrl;
      if (_picked != null) {
        photoUrl = await ref.read(userProfileRepositoryProvider).uploadAvatar(user.uid, _picked!);
      }
      await ref.read(authRepositoryProvider).updateProfile(displayName: _name.text, photoUrl: photoUrl);
      if (!mounted) return;
      context.showSnack(context.l10n.profileUpdated);
      context.pop();
    } catch (e) {
      if (mounted) context.showSnack(errorText(context.l10n, e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final user = ref.watch(authStateProvider).value;
    final profile = ref.watch(userProfileProvider).value;

    return Scaffold(
      appBar: AppBar(title: Text(l.editProfile)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: GestureDetector(
                onTap: _pick,
                child: Stack(
                  children: [
                    _picked != null
                        ? CircleAvatar(radius: 52, backgroundImage: FileImage(_picked!))
                        : UserAvatar(photoUrl: profile?.photoUrl ?? user?.photoUrl, name: _name.text, radius: 50),
                    const PositionedDirectional(
                      bottom: 0,
                      end: 0,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.primary,
                        child: Icon(Icons.camera_alt_rounded, size: 18, color: Colors.black),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l.fullName, prefixIcon: const Icon(Icons.person_outline)),
              validator: (v) => Validators.required(v)?.text(l),
            ),
            if (user?.email != null) ...[
              const SizedBox(height: 14),
              TextFormField(
                initialValue: user!.email,
                enabled: false,
                decoration: InputDecoration(labelText: l.email, prefixIcon: const Icon(Icons.alternate_email)),
              ),
            ],
            if (user?.phoneNumber != null) ...[
              const SizedBox(height: 14),
              TextFormField(
                initialValue: user!.phoneNumber,
                enabled: false,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: l.phoneNumber, prefixIcon: const Icon(Icons.phone_iphone_rounded)),
              ),
            ],
            const SizedBox(height: 32),
            GradientButton(label: l.save, loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
