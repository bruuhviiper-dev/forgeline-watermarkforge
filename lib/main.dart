import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/billing/purchase_service.dart';
import 'core/common/app_state.dart';
import 'core/theme/app_theme.dart';
import 'navigation/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState();
  await appState.init();
  runApp(WatermarkForgeApp(appState: appState));
}

class WatermarkForgeApp extends StatefulWidget {
  final AppState appState;
  const WatermarkForgeApp({super.key, required this.appState});
  @override
  State<WatermarkForgeApp> createState() => _WatermarkForgeAppState();
}

class _WatermarkForgeAppState extends State<WatermarkForgeApp> {
  late final PurchaseService _purchaseService;

  @override
  void initState() {
    super.initState();
    _purchaseService = PurchaseService();
    _purchaseService.init(widget.appState);
  }

  @override
  void dispose() {
    _purchaseService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.appState),
        ChangeNotifierProvider.value(value: _purchaseService),
      ],
      child: Consumer<AppState>(
        builder: (_, appState, _) => MaterialApp.router(
          title: 'WatermarkForge',
          debugShowCheckedModeBanner: false,
          theme:      AppTheme.light(),
          darkTheme:  AppTheme.dark(),
          themeMode:  appState.themeMode,
          routerConfig: appRouter,
        ),
      ),
    );
  }
}
