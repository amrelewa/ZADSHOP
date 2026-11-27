import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/avatar_storage.dart';
import 'user_avatar.dart';

enum _PhotoAction { camera, gallery, remove }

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

  /// New photo (bytes work on iOS, Android and web).
  Uint8List? _picked;
  bool _removed = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? get _currentPhoto {
    if (_removed) return null;
    final profilePhoto = ref.read(userProfileProvider).value?.photoUrl;
    return profilePhoto ?? ref.read(authStateProvider).value?.photoUrl;
  }

  Future<void> _choosePhoto() async {
    final l = context.l10n;
    final hasPhoto = _picked != null || (_currentPhoto?.isNotEmpty ?? false);
    final action = await showModalBottomSheet<_PhotoAction>(
      context: context,
      useRootNavigator: true, // above the bottom navigation bar
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(l.changePhoto, style: Theme.of(context).textTheme.titleMedium),
          ),
          ListTile(
            key: const Key('photo_camera'),
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(l.takePhoto),
            onTap: () => Navigator.pop(sheet, _PhotoAction.camera),
          ),
          ListTile(
            key: const Key('photo_gallery'),
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(l.chooseFromGallery),
            onTap: () => Navigator.pop(sheet, _PhotoAction.gallery),
          ),
          if (hasPhoto)
            ListTile(
              key: const Key('photo_remove'),
              leading: const Icon(Icons.delete_outline_rounded, color: AppColors.live),
              title: Text(l.removePhoto, style: const TextStyle(color: AppColors.live)),
              onTap: () => Navigator.pop(sheet, _PhotoAction.remove),
            ),
        ]),
      ),
    );
    if (action == null || !mounted) return;
    if (action == _PhotoAction.remove) {
      setState(() {
        _picked = null;
        _removed = true;
      });
      return;
    }
    try {
      final bytes = await ref.read(photoPickerProvider)(
        action == _PhotoAction.camera ? ImageSource.camera : ImageSource.gallery,
      );
      if (bytes != null && mounted) {
        setState(() {
          _picked = bytes;
          _removed = false;
        });
      }
    } catch (_) {
      // Usually a denied camera/photos permission.
      if (mounted) context.showSnack(l.cameraUnavailable, error: true);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      final storage = ref.read(avatarStorageProvider);
      String? photoUrl;
      if (_picked != null) {
        photoUrl = await storage.upload(user.uid, _picked!);
      } else if (_removed) {
        await storage.delete(user.uid);
      }
      await ref
          .read(authRepositoryProvider)
          .updateProfile(displayName: _name.text, photoUrl: photoUrl, removePhoto: _removed && _picked == null);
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
    ref.watch(userProfileProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l.editProfile)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: GestureDetector(
                key: const Key('avatar_edit'),
                onTap: _saving ? null : _choosePhoto,
                child: Stack(
                  children: [
                    if (_picked != null)
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.brandGradient),
                        child: CircleAvatar(radius: 50, backgroundImage: MemoryImage(_picked!)),
                      )
                    else
                      UserAvatar(photoUrl: _currentPhoto, name: _name.text, radius: 50),
                    const PositionedDirectional(
                      bottom: 0,
                      end: 0,
                      child: CircleAvatar(
                        radius: 17,
                        backgroundColor: AppColors.primary,
                        child: Icon(Icons.camera_alt_rounded, size: 18, color: Colors.black),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Center(
              child: TextButton(onPressed: _saving ? null : _choosePhoto, child: Text(l.changePhoto)),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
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
            GradientButton(key: const Key('profile_save'), label: l.save, loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
