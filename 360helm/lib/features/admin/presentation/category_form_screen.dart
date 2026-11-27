import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/l10n_ext.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../catalog/domain/category.dart';
import '../../catalog/presentation/widgets/category_icons.dart';
import 'admin_providers.dart';
import 'admin_widgets.dart';

class CategoryFormScreen extends ConsumerStatefulWidget {
  const CategoryFormScreen({super.key, this.category});
  final Category? category;

  @override
  ConsumerState<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends ConsumerState<CategoryFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _nameEn = TextEditingController(text: widget.category?.nameEn);
  late final _nameAr = TextEditingController(text: widget.category?.nameAr);
  late String _icon = widget.category?.icon ?? 'category';
  late bool _visible = widget.category?.isVisible ?? true;
  Uint8List? _cover;
  bool _saving = false;

  @override
  void dispose() {
    _nameEn.dispose();
    _nameAr.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(adminRepositoryProvider);
    try {
      var coverUrl = widget.category?.coverUrl;
      if (_cover != null) {
        coverUrl = await repo.uploadImage(
          folder: 'categories',
          fileName: '${DateTime.now().millisecondsSinceEpoch}.jpg',
          bytes: _cover!,
        );
      }
      final base = widget.category ?? const Category(id: '', nameEn: '');
      await repo.saveCategory(base.copyWith(
        nameEn: _nameEn.text.trim(),
        nameAr: _nameAr.text.trim(),
        icon: _icon,
        coverUrl: coverUrl,
        isVisible: _visible,
      ));
      if (!mounted) return;
      context.showSnack(context.l10n.saved);
      Navigator.pop(context);
    } catch (e) {
      if (mounted) context.showSnack(context.l10n.errorGeneric, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(widget.category == null ? l.addCategory : l.editCategory)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              key: const Key('cat_name_en'),
              controller: _nameEn,
              decoration: InputDecoration(labelText: l.nameEn),
              validator: (v) => Validators.required(v)?.text(l),
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('cat_name_ar'),
              controller: _nameAr,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(labelText: l.nameAr),
            ),
            const SizedBox(height: 20),
            Text(l.icon, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in categoryIcons.entries)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _icon = e.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _icon == e.key ? AppColors.primary : AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _icon == e.key ? AppColors.primary : AppColors.outline),
                      ),
                      child: Icon(e.value, color: _icon == e.key ? Colors.black : AppColors.textSecondary),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            ImagePickTile(
              label: l.coverImage,
              bytes: _cover,
              url: widget.category?.coverUrl,
              onPick: () async {
                final b = await pickImageBytes();
                if (b != null) setState(() => _cover = b);
              },
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.visibleToViewers),
              value: _visible,
              onChanged: (v) => setState(() => _visible = v),
            ),
            const SizedBox(height: 20),
            GradientButton(key: const Key('cat_save'), label: l.save, loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
