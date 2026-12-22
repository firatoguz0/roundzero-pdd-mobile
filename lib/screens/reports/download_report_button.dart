import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/team_role.dart';
import '../../core/errors/app_failure.dart';
import '../../models/fight_camp.dart';
import '../../models/report.dart';
import '../../providers/report_provider.dart';
import '../../providers/team_provider.dart';
import '../../widgets/auth_form_scaffold.dart' show FormError;
import '../../widgets/confirm_dialog.dart';

/// "PDF indir" (FR-38): önce uyarı, sonra dosya hazırlanır ve kullanıcının
/// seçtiği yere kaydedilip açılır. Hata düğmenin altında yazar.
class DownloadReportButton extends ConsumerStatefulWidget {
  const DownloadReportButton({
    super.key,
    required this.role,
    required this.teamId,
    required this.camp,
    this.fighterName,
  });

  final TeamRole role;
  final String teamId;
  final FightCamp camp;

  /// Verilmezse (dövüşçünün kendi raporu) profilden okunur.
  final String? fighterName;

  @override
  ConsumerState<DownloadReportButton> createState() =>
      _DownloadReportButtonState();
}

class _DownloadReportButtonState extends ConsumerState<DownloadReportButton> {
  bool _busy = false;
  String? _error;

  Future<void> _download() async {
    final content = canSeeBodyReport(widget.role)
        ? 'Dosya kilo, uyku, ağrı ve sakatlık gibi sağlık verileri içerebilir.'
        : 'Dosya dövüşçünün kişisel verilerini içerir.';
    final ok = await confirmAction(
      context,
      title: 'Raporu indir',
      message:
          '$content Nereye kaydettiğine ve kiminle paylaştığına dikkat et.',
      confirmLabel: 'İndir',
    );
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      // Kendi kamp listesinde takım adı kampla gelir; takım rolleri yalnız
      // aktif takımın kamplarını görür.
      final team = ref.read(activeTeamProvider).value;
      final saved = await ref
          .read(reportActionsProvider)
          .downloadPdf(
            role: widget.role,
            teamId: widget.teamId,
            camp: widget.camp,
            fighterName: widget.fighterName,
            teamName:
                widget.camp.teamName ??
                (team?.teamId == widget.teamId ? team?.teamName : null),
          );
      if (saved) {
        messenger.showSnackBar(const SnackBar(content: Text('PDF kaydedildi')));
      }
    } catch (error) {
      if (mounted) setState(() => _error = AppFailure.from(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OutlinedButton.icon(
        onPressed: _busy ? null : _download,
        icon: const Icon(Icons.download_outlined),
        label: Text(_busy ? 'Hazırlanıyor…' : 'PDF indir'),
      ),
      FormError(_error),
    ],
  );
}
