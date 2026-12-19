import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const channel = MethodChannel('cubared/transfer_capture');
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
String? startupError;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
      startupError = 'Falta la configuración de conexión.';
    } else {
      await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
      Supabase.instance.client.auth.onAuthStateChange.listen((state) {
        final session = state.session;
        if (session != null) {
          channel.invokeMethod<void>('saveAuthTokens', {'accessToken': session.accessToken, 'refreshToken': session.refreshToken}).catchError((_) {});
        } else {
          channel.invokeMethod<void>('clearAuthTokens').catchError((_) {});
        }
      });
    }
  } catch (e) {
    startupError = 'Error al iniciar la conexión: $e';
  }
  runApp(const CubaRedApp());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    channel.invokeMethod<void>('initializeBackgroundSync').catchError((_) {});
  });
}

class CubaRedApp extends StatelessWidget {
  const CubaRedApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CubaRed Automatización',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1769C2)), useMaterial3: true),
    home: startupError == null ? const SessionGate() : StartupErrorScreen(message: startupError!),
  );
}

class StartupErrorScreen extends StatelessWidget {
  const StartupErrorScreen({super.key, required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('CubaRed Automatización')),
    body: Center(child: Padding(padding: const EdgeInsets.all(24), child: SelectableText('La aplicación abrió, pero falló una inicialización.\n\n$message', textAlign: TextAlign.center))),
  );
}

class SessionGate extends StatelessWidget {
  const SessionGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: Supabase.instance.client.auth.onAuthStateChange,
    builder: (context, snapshot) => Supabase.instance.client.auth.currentSession == null ? const LoginScreen() : const HomeScreen(),
  );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  String? error;
  Future<void> login() async {
    setState(() { busy = true; error = null; });
    try {
      final response = await Supabase.instance.client.auth.signInWithPassword(email: email.text.trim(), password: password.text);
      final session = response.session;
      if (session != null) await channel.invokeMethod<void>('saveAuthTokens', {'accessToken': session.accessToken, 'refreshToken': session.refreshToken});
    } on AuthException catch (e) {
      setState(() => error = e.message);
    } catch (_) {
      setState(() => error = 'No se pudo iniciar sesión. Comprueba la conexión.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('CubaRed Automatización')),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.admin_panel_settings_outlined, size: 56),
      Text('Acceso de administrador', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 18),
      TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Correo')),
      TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña'), onSubmitted: (_) => busy ? null : login()),
      if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
      const SizedBox(height: 18),
      FilledButton(onPressed: busy ? null : login, child: Text(busy ? 'Entrando…' : 'Iniciar sesión')),
    ]),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}
class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  bool busy = false;
  bool access = false;
  int pending = 0;
  String status = 'Cola local preparada.';
  Timer? retryTimer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refresh();
    unawaited(syncQueue());
    retryTimer = Timer.periodic(const Duration(seconds: 30), (_) => unawaited(syncQueue()));
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) { refresh(); unawaited(syncQueue()); }
  }
  @override
  void dispose() { retryTimer?.cancel(); WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  Future<void> refresh() async {
    try {
      final enabled = await channel.invokeMethod<bool>('isNotificationAccessEnabled') ?? false;
      final rows = await channel.invokeMethod<List<dynamic>>('getPendingEvents') ?? [];
      if (mounted) setState(() { access = enabled; pending = rows.length; });
    } catch (_) {}
  }
  Future<void> syncQueue() async {
    if (busy) return;
    setState(() => busy = true);
    var acknowledgedCount = 0;
    try {
      final deviceId = await channel.invokeMethod<String>('getDeviceId');
      if (deviceId == null || deviceId.isEmpty) throw StateError('Device ID no disponible');
      while (true) {
        final raw = await channel.invokeMethod<List<dynamic>>('getPendingEvents') ?? [];
        final batch = raw.take(50).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        if (batch.isEmpty) break;
        final ids = <int>[];
        final events = <Map<String, dynamic>>[];
        for (final row in batch) { final id = row.remove('localId'); if (id is int) { ids.add(id); events.add(row); } }
        if (events.isEmpty) break;
        final response = await Supabase.instance.client.functions.invoke('cubared-transfer-sync', body: {'deviceId': deviceId, 'events': events});
        if (response.status < 200 || response.status >= 300) throw StateError('HTTP ${response.status}');
        final payload = Map<String, dynamic>.from(response.data as Map);
        final results = (payload['results'] as List? ?? []).cast<Map>();
        final ack = <int>[];
        for (var i = 0; i < results.length && i < ids.length; i++) {
          const terminalStatuses = {'PENDING', 'MATCHED', 'AMBIGUOUS', 'QUEUED', 'DUPLICATE', 'RECIPIENT_MISMATCH', 'INVALID_OR_IGNORED'};
          if (terminalStatuses.contains(results[i]['status'])) ack.add(ids[i]);
        }
        if (ack.isNotEmpty) { await channel.invokeMethod<void>('ackEvents', {'localIds': ack}); acknowledgedCount += ack.length; }
        if (ack.length != events.length) break;
      }
      if (mounted) setState(() => status = 'Sincronización terminada. Eventos enviados o ya registrados: $acknowledgedCount.');
    } catch (_) {
      if (mounted) setState(() => status = 'Sin conexión o error temporal. Los eventos siguen guardados para reintentar.');
    } finally {
      if (mounted) setState(() => busy = false);
      await refresh();
    }
  }
  Future<void> openSettings() async { await channel.invokeMethod<void>('openNotificationAccessSettings'); await refresh(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('CubaRed Automatización'), actions: [
      IconButton(onPressed: () async { await Supabase.instance.client.auth.signOut(); await channel.invokeMethod<void>('clearAuthTokens'); }, icon: const Icon(Icons.logout)),
    ]),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      Card(child: ListTile(
        leading: Icon(access ? Icons.notifications_active : Icons.notifications_off, color: access ? Colors.green : Colors.orange),
        title: const Text('Google Messages'), subtitle: Text(access ? 'Acceso habilitado' : 'Falta habilitar acceso a notificaciones'),
        trailing: access ? const Icon(Icons.check_circle, color: Colors.green) : TextButton(onPressed: openSettings, child: const Text('Configurar')),
      )),
      Card(child: ListTile(leading: const Icon(Icons.storage), title: const Text('Cola local persistente'), subtitle: Text('Eventos pendientes: $pending'))),
      const SizedBox(height: 18),
      FilledButton.icon(onPressed: busy ? null : syncQueue, icon: const Icon(Icons.sync), label: Text(busy ? 'Sincronizando…' : 'Sincronizar ahora')),
      const SizedBox(height: 14), Text(status), const SizedBox(height: 12),
      const Text('Sincronización en segundo plano: Android WorkManager reintenta con conexión disponible, tras cada captura y periódicamente. La cola permanece guardada hasta recibir confirmación del servidor. Solo se procesan notificaciones de Google Messages con formato PAGOxMOVIL; no se solicitan permisos de lectura de SMS.'),
    ]),
  );
}
