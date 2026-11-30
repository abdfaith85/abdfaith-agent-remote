import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/agents_screen.dart';
import 'screens/diffs_screen.dart';
import 'screens/logs_screen.dart';
import 'services/api.dart';
import 'services/discovery.dart';
import 'services/notifications.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalNotifier.init();
  runApp(const AgentRemoteApp());
}

/// Holds the currently selected relay. Persisted in SharedPreferences
/// (base URL + token only — never a password, never any account data).
class RelaySettings extends ChangeNotifier {
  static const _urlKey = 'relay_base_url';
  static const _tokenKey = 'relay_token';

  String? baseUrl;
  String? token;

  RelayApi? get api =>
      baseUrl == null ? null : RelayApi(baseUrl: baseUrl!, token: token);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    baseUrl = prefs.getString(_urlKey);
    token = prefs.getString(_tokenKey);
    notifyListeners();
  }

  Future<void> save(String url, String? newToken) async {
    final prefs = await SharedPreferences.getInstance();
    baseUrl = url.trim();
    token = (newToken == null || newToken.isEmpty) ? null : newToken.trim();
    await prefs.setString(_urlKey, baseUrl!);
    if (token == null) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, token!);
    }
    notifyListeners();
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_urlKey);
    await prefs.remove(_tokenKey);
    baseUrl = null;
    token = null;
    notifyListeners();
  }
}

class AgentRemoteApp extends StatefulWidget {
  const AgentRemoteApp({super.key});

  @override
  State<AgentRemoteApp> createState() => _AgentRemoteAppState();
}

class _AgentRemoteAppState extends State<AgentRemoteApp> {
  final RelaySettings _settings = RelaySettings();
  int _tab = 0;
  bool _dark = false;

  @override
  void initState() {
    super.initState();
    _settings.load();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _settings,
      builder: (context, _) {
        final screens = [
          AgentsScreen(settings: _settings),
          DiffsScreen(settings: _settings),
          LogsScreen(settings: _settings),
        ];
        return MaterialApp(
          title: 'Abdfaith Agent Remote',
          debugShowCheckedModeBanner: false,
          // Arabic first, full RTL. English fallback via the same strings
          // in the next milestone (language files).
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0F766E),
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0F766E),
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              appBar: AppBar(
                title: const Text('التحكّم بالوكلاء'),
                actions: [
                  IconButton(
                    icon: Icon(_dark ? Icons.light_mode : Icons.dark_mode),
                    tooltip: 'تبديل المظهر',
                    onPressed: () => setState(() => _dark = !_dark),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings),
                    tooltip: 'إعدادات الوسيط',
                    onPressed: () => _showRelaySettings(context),
                  ),
                ],
              ),
              body: _settings.api == null
                  ? _NoRelayView(
                      settings: _settings,
                      onDiscovered: () => setState(() {}),
                    )
                  : screens[_tab],
              bottomNavigationBar: _settings.api == null
                  ? null
                  : NavigationBar(
                      selectedIndex: _tab,
                      onDestinationSelected: (i) => setState(() => _tab = i),
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.smart_toy_outlined),
                          selectedIcon: Icon(Icons.smart_toy),
                          label: 'الوكلاء',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.difference_outlined),
                          selectedIcon: Icon(Icons.difference),
                          label: 'التعديلات',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.terminal_outlined),
                          selectedIcon: Icon(Icons.terminal),
                          label: 'السجلات',
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  void _showRelaySettings(BuildContext context) {
    final urlController =
        TextEditingController(text: _settings.baseUrl ?? '');
    final tokenController =
        TextEditingController(text: _settings.token ?? '');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعدادات الوسيط'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlController,
              decoration: const InputDecoration(
                labelText: 'عنوان الوسيط',
                hintText: 'http://192.168.1.10:8787',
              ),
              textDirection: TextDirection.ltr,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: tokenController,
              decoration: const InputDecoration(
                labelText: 'الرمز (اختياري)',
                hintText: 'Bearer token من config.json',
              ),
              textDirection: TextDirection.ltr,
              obscureText: true,
            ),
            const SizedBox(height: 12),
            const Text(
              'الرمز يُحفظ على جهازك فقط ولا يُرسَل لأي طرف ثالث.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () async {
              await _settings.save(
                urlController.text,
                tokenController.text.isEmpty ? null : tokenController.text,
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}

/// Shown until a relay is chosen — offers LAN discovery or manual entry.
class _NoRelayView extends StatefulWidget {
  final RelaySettings settings;
  final VoidCallback onDiscovered;

  const _NoRelayView({required this.settings, required this.onDiscovered});

  @override
  State<_NoRelayView> createState() => _NoRelayViewState();
}

class _NoRelayViewState extends State<_NoRelayView> {
  bool _searching = false;
  List<DiscoveredRelay> _found = [];
  String? _error;

  Future<void> _discover() async {
    setState(() {
      _searching = true;
      _error = null;
      _found = [];
    });
    final results = await RelayDiscovery().discover();
    setState(() {
      _searching = false;
      _found = results;
      if (results.isEmpty) {
        _error = 'لم يتم العثور على وسيط. تأكد أن الوسيط يعمل وعلى نفس شبكة Wi-Fi.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.router_outlined, size: 64),
        const SizedBox(height: 16),
        const Text(
          'لم يتم الاتصال بأي وسيط بعد',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'شغّل الوسيط على جهاز التطوير (node server.js) ثم اضغط "بحث في الشبكة"، أو أدخل عنوانه يدوياً من الإعدادات.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _searching ? null : _discover,
          icon: _searching
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.search),
          label: Text(_searching ? 'جارٍ البحث…' : 'بحث في الشبكة المحلية'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Text(_error!, textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red)),
        ],
        for (final relay in _found) ...[
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.computer),
              title: Text(relay.name),
              subtitle: Text('${relay.baseUrl} • v${relay.version}'),
              trailing: FilledButton(
                onPressed: () async {
                  await widget.settings.save(relay.baseUrl, null);
                  widget.onDiscovered();
                },
                child: const Text('اتصال'),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
