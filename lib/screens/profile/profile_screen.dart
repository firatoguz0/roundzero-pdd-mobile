import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../core/validators.dart';
import '../../models/fighter_profile.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/async_view.dart';
import '../../widgets/auth_form_scaffold.dart';

/// S07 — Profil. Ad ve telefon; dövüşçüde sportif bilgiler de vardır.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(authUserIdProvider);
    final memberships = ref.watch(membershipsProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            tooltip: 'Ayarlar',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: userId == null || memberships == null
          ? const SizedBox.shrink()
          : _body(
              ref,
              (
                userId: userId,
                // Sportif bilgiler kişiye aittir: herhangi bir takımda dövüşçü
                // olan kişi, aktif takımı başka olsa da görür.
                isFighter: memberships.any((m) => m.role == TeamRole.fighter),
              ),
            ),
    );
  }

  Widget _body(WidgetRef ref, ProfileFormKey key) {
    return AsyncView<ProfileFormData>(
      value: ref.watch(profileFormProvider(key)),
      onRetry: () => ref.invalidate(profileFormProvider(key)),
      data: (data) => _ProfileForm(key: ValueKey(key), data: data),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({super.key, required this.data});

  final ProfileFormData data;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final _profile = widget.data.profile;
  late var _fighter = widget.data.fighter;
  late final _name = TextEditingController(text: _profile.fullName);
  late final _phone = TextEditingController(text: _profile.phone ?? '');
  late final _nickname = TextEditingController(text: _fighter?.nickname ?? '');
  late final _height = TextEditingController(text: '${_fighter?.heightCm ?? ''}');
  late final _reach = TextEditingController(text: '${_fighter?.reachCm ?? ''}');
  late final _wins = TextEditingController(text: '${_fighter?.wins ?? 0}');
  late final _losses = TextEditingController(text: '${_fighter?.losses ?? 0}');
  late final _draws = TextEditingController(text: '${_fighter?.draws ?? 0}');
  late int? _weightClassId = _fighter?.weightClassId;
  late String? _stance = _fighter?.stance;
  bool _busy = false;
  String? _error;

  /// Kaydettikten sonra form yeni veriyle devam eder: rekor bu arada maç
  /// sonucuyla değiştiyse, elle değiştirilmemiş alan yeni değeri gösterir.
  @override
  void didUpdateWidget(_ProfileForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = _fighter;
    final after = widget.data.fighter;
    if (before == null || after == null || identical(before, after)) return;
    void follow(TextEditingController field, int old, int current) {
      if (field.text == '$old') field.text = '$current';
    }

    follow(_wins, before.wins, after.wins);
    follow(_losses, before.losses, after.losses);
    follow(_draws, before.draws, after.draws);
    _fighter = after;
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _phone,
      _nickname,
      _height,
      _reach,
      _wins,
      _losses,
      _draws,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    String? textOrNull(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final before = _fighter;
    try {
      await ref.read(profileActionsProvider).save(
        fullName: _name.text.trim(),
        phone: textOrNull(_phone),
        fighterBefore: before,
        fighter: before == null
            ? null
            : FighterProfile(
                userId: before.userId,
                nickname: textOrNull(_nickname),
                weightClassId: _weightClassId,
                heightCm: int.tryParse(_height.text),
                reachCm: int.tryParse(_reach.text),
                stance: _stance,
                wins: int.parse(_wins.text),
                losses: int.parse(_losses.text),
                draws: int.parse(_draws.text),
              ),
      );
      messenger.showSnackBar(const SnackBar(content: Text('Kaydedildi')));
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Form(
      key: _formKey,
      // Kaydırınca alanlar silinmesin diye tüm form tek seferde kurulur.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _name,
              enabled: !_busy,
              textCapitalization: TextCapitalization.words,
              validator: Validators.fullName,
              decoration: const InputDecoration(labelText: 'Ad soyad'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              enabled: !_busy,
              keyboardType: TextInputType.phone,
              validator: Validators.phone,
              decoration: const InputDecoration(
                labelText: 'Telefon (isteğe bağlı)',
                helperText: 'Takımındakiler görür.',
              ),
            ),
            if (_fighter != null) ...[
              const SizedBox(height: 24),
              Text('Dövüşçü bilgileri', style: text.titleMedium),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nickname,
                enabled: !_busy,
                decoration: const InputDecoration(labelText: 'Lakap'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _weightClassId,
                decoration: const InputDecoration(labelText: 'Sıklet'),
                items: [
                  for (final w in widget.data.weightClasses)
                    DropdownMenuItem(
                      value: w.id,
                      child: Text('${w.name} (${_kg(w.limitKg)} kg)'),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _weightClassId = value),
              ),
              const SizedBox(height: 12),
              _number(_height, 'Boy (cm)', Validators.heightCm),
              const SizedBox(height: 12),
              _number(_reach, 'Reach (cm)', Validators.reachCm),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _stance,
                decoration: const InputDecoration(labelText: 'Duruş'),
                items: [
                  for (final entry in stanceLabels.entries)
                    DropdownMenuItem(value: entry.key, child: Text(entry.value)),
                ],
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _stance = value),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _number(_wins, 'Galibiyet', _record)),
                  const SizedBox(width: 8),
                  Expanded(child: _number(_losses, 'Mağlubiyet', _record)),
                  const SizedBox(width: 8),
                  Expanded(child: _number(_draws, 'Beraberlik', _record)),
                ],
              ),
            ],
            const SizedBox(height: 24),
            FormError(_error),
            SubmitButton(label: 'Kaydet', busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }

  static String? _record(String? value) => Validators.intRange(value, 0, 999);

  static String _kg(double kg) =>
      kg == kg.roundToDouble() ? '${kg.round()}' : '$kg';

  Widget _number(
    TextEditingController controller,
    String label,
    FormFieldValidator<String> validator,
  ) {
    return TextFormField(
      controller: controller,
      enabled: !_busy,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: validator,
      decoration: InputDecoration(labelText: label, errorMaxLines: 3),
    );
  }
}
