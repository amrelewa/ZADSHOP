import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/l10n_ext.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../catalog/domain/person.dart';
import '../../catalog/presentation/widgets/person_widgets.dart';
import 'admin_providers.dart';
import 'admin_widgets.dart';

/// Create / edit an artist, band, person or company. Pops with the saved id.
class PersonFormScreen extends ConsumerStatefulWidget {
  const PersonFormScreen({super.key, this.person});
  final Person? person;

  @override
  ConsumerState<PersonFormScreen> createState() => _PersonFormScreenState();
}

class _PersonFormScreenState extends ConsumerState<PersonFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.person?.name);
  late final _nameAr = TextEditingController(text: widget.person?.nameAr);
  late PersonType _type = widget.person?.type ?? PersonType.artist;
  Uint8List? _photo;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _nameAr.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(adminRepositoryProvider);
    try {
      var photoUrl = widget.person?.photoUrl;
      if (_photo != null) {
        photoUrl = await repo.uploadImage(folder: 'people', fileName: '${DateTime.now().millisecondsSinceEpoch}.jpg', bytes: _photo!);
      }
      final base = widget.person ?? const Person(id: '', name: '');
      final id = await repo.savePerson(base.copyWith(
        name: _name.text.trim(),
        nameAr: _nameAr.text.trim(),
        type: _type,
        photoUrl: photoUrl,
      ));
      if (!mounted) return;
      context.showSnack(context.l10n.saved);
      Navigator.pop(context, id);
    } catch (_) {
      if (mounted) context.showSnack(context.l10n.errorGeneric, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(widget.person == null ? l.newPerson : l.editPerson)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(l.personType, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in PersonType.values)
                ChoiceChip(
                  key: Key('ptype_${t.name}'),
                  avatar: Icon(personTypeIcon(t), size: 18),
                  label: Text(personTypeLabel(l, t)),
                  selected: _type == t,
                  onSelected: (_) => setState(() => _type = t),
                ),
            ]),
            const SizedBox(height: 18),
            TextFormField(
              key: const Key('person_name'),
              controller: _name,
              decoration: InputDecoration(labelText: l.personName),
              validator: (v) => Validators.required(v)?.text(l),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameAr,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(labelText: l.personNameAr),
            ),
            const SizedBox(height: 18),
            Row(children: [
              if (_photo != null)
                CircleAvatar(radius: 34, backgroundImage: MemoryImage(_photo!))
              else
                PersonAvatar(person: (widget.person ?? const Person(id: '', name: '')).copyWith(type: _type), size: 68),
              const SizedBox(width: 16),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: () async {
                    final b = await pickImageBytes();
                    if (b != null) setState(() => _photo = b);
                  },
                  icon: const Icon(Icons.image_outlined),
                  label: Text('${l.photo} · ${l.chooseImage}', maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ]),
            const SizedBox(height: 28),
            GradientButton(key: const Key('person_save'), label: l.save, loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
