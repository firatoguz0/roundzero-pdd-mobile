import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_failure.dart';
import '../../models/analysis.dart';
import '../../providers/analysis_provider.dart';
import '../../providers/team_provider.dart';
import '../../repositories/analysis_repository.dart';
import '../../widgets/async_view.dart';
import '../../widgets/auth_form_scaffold.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';

const _roundLabels = {
  'tendencies': 'Eğilimleri',
  'strengths': 'Güçlü yanları',
  'weaknesses': 'Zayıf yanları',
  'plan': 'Bu raundun planı',
};

/// S31 — Raunt analizi (S17 "Analiz" sekmesi): antrenör formu, dövüşçü görünümü.
///
/// Kamp bittiyse, iptal edildiyse veya yetki yoksa yalnız okunur. Düğmeleri
/// gizlemek kolaylıktır; asıl kuralı veritabanı (RLS) uygular.
class AnalysisView extends ConsumerWidget {
  const AnalysisView({
    super.key,
    required this.fightId,
    required this.rounds,
    required this.campStatus,
  });

  final String fightId;

  /// Maçın raunt sayısı.
  final int rounds;

  /// Kampın durumu; biten veya iptal edilen kampta analiz değişmez.
  final String campStatus;

  String? get _closedNote => switch (campStatus) {
    'completed' => 'Kamp bitti, analiz değiştirilemez.',
    'cancelled' => 'Kamp iptal edildi, analiz değiştirilemez.',
    _ => null,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(permissionsProvider).value;
    if (permissions == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final allowed = permissions.can('analyses', 'update');
    final canWrite = allowed && _closedNote == null;
    // Not yalnız normalde düzenleyebilene gösterilir.
    final note = allowed ? _closedNote : null;
    return AsyncView<OpponentAnalysis?>(
      value: ref.watch(analysisProvider(fightId)),
      onRetry: () => ref.invalidate(analysisProvider(fightId)),
      data: (analysis) {
        if (canWrite) {
          return _AnalysisForm(
            fightId: fightId,
            rounds: rounds,
            initial: analysis,
          );
        }
        return analysis == null
            ? EmptyState(message: ['Henüz analiz yok.', ?note].join('\n'))
            : _ReadOnly(analysis: analysis, rounds: rounds, note: note);
      },
    );
  }
}

class _ReadOnly extends StatelessWidget {
  const _ReadOnly({required this.analysis, required this.rounds, this.note});

  final OpponentAnalysis analysis;
  final int rounds;

  /// Neden değiştirilemediği.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget field(String title, String value) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(value),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                const Icon(Icons.lock_outline, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(note!)),
              ],
            ),
          ),
        _Status(published: analysis.isPublished),
        field('Özet', analysis.summary),
        if (analysis.gamePlan != null) field('Maç planı', analysis.gamePlan!),
        for (var no = 1; no <= rounds; no++)
          if (!analysis.round(no).isEmpty) ...[
            Text('Raunt $no', style: text.titleMedium),
            for (final e in _roundLabels.entries)
              if (analysis.round(no).toFields()[e.key] case final String value)
                field(e.value, value),
          ],
      ],
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.published});

  final bool published;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Chip(
      avatar: Icon(published ? Icons.visibility : Icons.edit_note),
      label: Text(published ? 'Yayınlandı' : 'Taslak'),
    ),
  );
}

class _AnalysisForm extends ConsumerStatefulWidget {
  const _AnalysisForm({
    required this.fightId,
    required this.rounds,
    required this.initial,
  });

  final String fightId;
  final int rounds;
  final OpponentAnalysis? initial;

  @override
  ConsumerState<_AnalysisForm> createState() => _AnalysisFormState();
}

// Kamp sekmesi değişince yazılan metin silinmesin diye durum canlı tutulur.
class _AnalysisFormState extends ConsumerState<_AnalysisForm>
    with AutomaticKeepAliveClientMixin {
  /// Veritabanı raunt sayısını 1–5 ile sınırlar.
  static const _maxRounds = 5;

  final _formKey = GlobalKey<FormState>();
  final _summary = TextEditingController();
  final _gamePlan = TextEditingController();
  final _rounds = [
    for (var no = 1; no <= _maxRounds; no++)
      {for (final key in _roundLabels.keys) key: TextEditingController()},
  ];

  /// Veritabanında bilinen son hal (kimlikler ve sürümler).
  late OpponentAnalysis _saved;
  int _round = 1;
  bool _busy = false;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load(widget.initial);
  }

  void _load(OpponentAnalysis? analysis) {
    _saved = analysis ?? OpponentAnalysis(fightId: widget.fightId);
    _summary.text = _saved.summary;
    _gamePlan.text = _saved.gamePlan ?? '';
    for (var i = 0; i < _maxRounds; i++) {
      final values = _saved.round(i + 1).toFields();
      for (final e in _rounds[i].entries) {
        e.value.text = values[e.key] as String? ?? '';
      }
    }
  }

  @override
  void dispose() {
    for (final c in [_summary, _gamePlan, ..._rounds.expand((r) => r.values)]) {
      c.dispose();
    }
    super.dispose();
  }

  static String? _textOrNull(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  /// Ekrandaki metinler.
  OpponentAnalysis _draft() => OpponentAnalysis(
    fightId: widget.fightId,
    summary: _summary.text.trim(),
    gamePlan: _textOrNull(_gamePlan),
    rounds: {
      for (var no = 1; no <= widget.rounds; no++)
        no: RoundAnalysis(
          roundNo: no,
          tendencies: _textOrNull(_rounds[no - 1]['tendencies']!),
          strengths: _textOrNull(_rounds[no - 1]['strengths']!),
          weaknesses: _textOrNull(_rounds[no - 1]['weaknesses']!),
          plan: _textOrNull(_rounds[no - 1]['plan']!),
        ),
    },
  );

  Future<void> _save({bool publish = false}) async {
    if (_busy || !_formKey.currentState!.validate()) return;
    if (publish) {
      final ok = await confirmAction(
        context,
        title: 'Planı yayınla',
        message:
            'Dövüşçü planı görecek. Yayın geri alınamaz; sonraki '
            'değişiklikleri de hemen görür.',
        confirmLabel: 'Yayınla',
      );
      if (!ok || !mounted) return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(analysisActionsProvider)
          .save(
            saved: _saved,
            draft: _draft(),
            publish: publish,
            onSaved: (saved) => _saved = saved,
          );
      messenger.showSnackBar(
        SnackBar(content: Text(publish ? 'Yayınlandı' : 'Kaydedildi')),
      );
    } catch (error) {
      // Yazılanlar ekranda kalır.
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reload() async {
    final ok = await confirmAction(
      context,
      title: 'Yenile',
      message:
          'Son kaydedilen hal gelecek, kaydetmediğin yazılar silinecek. '
          'Gerekiyorsa önce kopyala.',
      confirmLabel: 'Yenile',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      final fresh = await ref
          .read(analysisActionsProvider)
          .fetch(widget.fightId);
      if (!mounted) return;
      setState(() {
        _load(fresh);
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    FormFieldValidator<String>? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      enabled: !_busy,
      minLines: 2,
      maxLines: 8,
      textCapitalization: TextCapitalization.sentences,
      validator: validator,
      decoration: InputDecoration(labelText: label, alignLabelWithHint: true),
    ),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final round = _round > widget.rounds ? 1 : _round;
    final stale =
        _error == AnalysisRepository.stale || _error == 'Bu maçın analizi var.';
    return Form(
      key: _formKey,
      // Kaydırınca alanlar silinmesin diye tüm form tek seferde kurulur.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_saved.id.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text('Henüz analiz yok. Özet yazıp kaydet.'),
              )
            else
              _Status(published: _saved.isPublished),
            const SizedBox(height: 8),
            _field(
              _summary,
              'Özet',
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Özet zorunlu.' : null,
            ),
            _field(_gamePlan, 'Maç planı'),
            DefaultTabController(
              key: ValueKey(widget.rounds),
              length: widget.rounds,
              initialIndex: round - 1,
              child: TabBar(
                isScrollable: true,
                onTap: (i) => setState(() => _round = i + 1),
                tabs: [
                  for (var no = 1; no <= widget.rounds; no++)
                    Tab(text: 'Raunt $no'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            KeyedSubtree(
              key: ValueKey(round),
              child: Column(
                children: [
                  for (final e in _roundLabels.entries)
                    _field(_rounds[round - 1][e.key]!, e.value),
                ],
              ),
            ),
            FormError(_error),
            if (stale)
              TextButton.icon(
                onPressed: _busy ? null : _reload,
                icon: const Icon(Icons.refresh),
                label: const Text('Yenile'),
              ),
            SubmitButton(label: 'Kaydet', busy: _busy, onPressed: _save),
            if (!_saved.isPublished) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _save(publish: true),
                icon: const Icon(Icons.send_outlined),
                label: const Text('Yayınla'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
