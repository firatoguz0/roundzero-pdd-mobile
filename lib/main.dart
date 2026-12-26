import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/config/env.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'providers/dashboard_provider.dart';
import 'providers/session_provider.dart';
import 'providers/theme_provider.dart';
import 'services/secure_session_storage.dart';
import 'services/supabase_service.dart';
import 'widgets/error_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');

  if (!Env.isConfigured) {
    // env.json verilmeden çalıştırılmış; bağlanmayı denemek yerine nedenini söyle.
    runApp(
      const _StartupErrorApp(
        'Supabase ayarı bulunamadı.\n'
        'Uygulamayı şu komutla çalıştır:\n'
        'flutter run --dart-define-from-file=env.json',
      ),
    );
    return;
  }

  try {
    // Kayıtlı oturum varsa burada geri yüklenir.
    await SupabaseService.initialize();
  } on Object {
    // Bozuk kayıtlı oturum uygulamayı her açılışta çökertmesin: kaydı sil,
    // kullanıcıya söyle; yeniden açınca giriş ekranı gelir.
    await const SecureSessionStorage().removePersistedSession();
    runApp(
      const _StartupErrorApp(
        'Uygulama başlatılamadı.\nKapatıp yeniden aç; giriş yapman gerekebilir.',
      ),
    );
    return;
  }

  // ProviderScope: Riverpod'un tüm durumunu tutan kök bileşen.
  // retry: başarısız yüklemeyi kendiliğinden tekrarlama; kullanıcı "Tekrar dene"
  // ile karar verir.
  runApp(ProviderScope(retry: (_, _) => null, child: const RoundZeroApp()));
}

class RoundZeroApp extends ConsumerStatefulWidget {
  const RoundZeroApp({super.key});

  @override
  ConsumerState<RoundZeroApp> createState() => _RoundZeroAppState();
}

class _RoundZeroAppState extends ConsumerState<RoundZeroApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Uygulama ön plana gelince üyelik ve izinler yenilenir; rol değişmiş veya
  /// kullanıcı takımdan çıkarılmış olabilir (docs/03). Ana sayfa da yenilenir:
  /// gün değişmiş veya yeni bayrak konmuş olabilir.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ref.read(sessionProvider).phase == SessionPhase.ready) {
      refreshSession(ref);
      refreshDashboard(ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'RoundZero',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}

/// Uygulama başlayamadığında (ayar eksik, depo bozuk) gösterilen tek ekran.
class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: Scaffold(
        body: SafeArea(child: ErrorState(message: message)),
      ),
    );
  }
}
