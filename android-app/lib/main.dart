// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'cuba_config.dart';
import 'features.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabasePublishableKey,
  );
  runApp(const CubaRedApp());
}

class CubaRedApp extends StatelessWidget {
  const CubaRedApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CubaRed',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: cubaBlue,
          primary: cubaBlue,
          secondary: cubaRed,
          surface: Colors.white,
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: cubaBlueDeep,
          elevation: 0,
          centerTitle: false,
          surfaceTintColor: Colors.transparent,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: cubaPaper,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xFFE5EAF0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: cubaBlue, width: 1.4),
          ),
        ),
      ),
      home: const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int selectedIndex = 0;
  Session? session;
  late final Stream<AuthState> authChanges;

  @override
  void initState() {
    super.initState();
    session = supabase.auth.currentSession;
    authChanges = supabase.auth.onAuthStateChange;
    authChanges.listen((event) {
      if (!mounted) return;
      final wasAdmin = session?.user.appMetadata['role'] == 'admin';
      final becomesAdmin = event.session?.user.appMetadata['role'] == 'admin';
      setState(() {
        session = event.session;
        if (wasAdmin != becomesAdmin && selectedIndex >= 2) {
          selectedIndex += becomesAdmin ? 1 : -1;
        }
        if (selectedIndex < 0) selectedIndex = 0;
      });
    });
  }

  void goTo(int index) => setState(() => selectedIndex = index);

  @override
  Widget build(BuildContext context) {
    final isAdmin = session?.user.appMetadata['role'] == 'admin';
    final panelIndex = isAdmin ? 3 : 2;
    final accountIndex = isAdmin ? 4 : 3;
    final pages = [
      HomeHubScreen(
        onExplore: () => goTo(1),
        onPanel: () => goTo(panelIndex),
        onSignIn: () => goTo(accountIndex),
      ),
      const StoresHubScreen(),
      if (isAdmin) AdminHubScreen(session: session),
      OwnerPanelScreen(session: session, onSignIn: () => goTo(accountIndex)),
      AccountScreen(session: session),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: const CubaRedBrand(),
        actions: [
          IconButton(
            tooltip: 'Notificaciones',
            onPressed: () => _showComingSoon(context),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(index: selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: goTo,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFEAF1F9),
        elevation: 8,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          const NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'Tiendas',
          ),
          if (isAdmin)
            const NavigationDestination(
              icon: Icon(Icons.admin_panel_settings_outlined),
              selectedIcon: Icon(Icons.admin_panel_settings_rounded),
              label: 'Admin',
            ),
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Panel',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Mi cuenta',
          ),
        ],
      ),
    );
  }
}

class CubaRedBrand extends StatelessWidget {
  const CubaRedBrand({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 31,
          height: 31,
          decoration: BoxDecoration(
            color: cubaBlue,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _bar(11, Colors.white),
              const SizedBox(width: 2),
              _bar(17, const Color(0xFFE84A57)),
              const SizedBox(width: 2),
              _bar(8, Colors.white),
            ],
          ),
        ),
        const SizedBox(width: 9),
        const Text.rich(
          TextSpan(
            style: TextStyle(
              color: cubaBlue,
              fontWeight: FontWeight.w800,
              fontSize: 20,
              letterSpacing: -0.8,
            ),
            children: [
              TextSpan(text: 'Cuba'),
              TextSpan(text: 'Red', style: TextStyle(color: cubaRed)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bar(double height, Color color) => Container(
        width: 3,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
      );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.onExplore,
    required this.onPanel,
    super.key,
  });

  final VoidCallback onExplore;
  final VoidCallback onPanel;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cubaPaper,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Eyebrow('EL COMERCIO CUBANO, CONECTADO'),
              const SizedBox(height: 15),
              const Text(
                'Tu negocio,\nconectado con Cuba.',
                style: TextStyle(
                  color: cubaBlueDeep,
                  fontSize: 34,
                  height: 1.08,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.4,
                ),
              ),
              const SizedBox(height: 13),
              const Text(
                'Descubre tiendas, encuentra productos y lleva tu negocio al siguiente nivel con CubaRed.',
                style: TextStyle(color: Color(0xFF637184), height: 1.6),
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: onExplore,
                style: FilledButton.styleFrom(
                  backgroundColor: cubaBlue,
                  minimumSize: const Size.fromHeight(49),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: const Text('Explorar tiendas'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: onPanel,
                style: OutlinedButton.styleFrom(
                  foregroundColor: cubaBlue,
                  minimumSize: const Size.fromHeight(47),
                  side: const BorderSide(color: Color(0xFFD6E0EB)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: const Text('Gestionar mi negocio'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        const _SectionTitle(
          title: 'CubaRed en tu bolsillo',
          subtitle: 'Las secciones principales de la plataforma, en una sola app.',
        ),
        const SizedBox(height: 15),
        const _FeatureTile(
          icon: Icons.storefront_outlined,
          title: 'Tiendas cubanas',
          description: 'Explora negocios y sus catálogos.',
        ),
        const _FeatureTile(
          icon: Icons.inventory_2_outlined,
          title: 'Tu panel',
          description: 'Administra tu tienda y tus productos.',
        ),
        const _FeatureTile(
          icon: Icons.person_outline_rounded,
          title: 'Tu cuenta',
          description: 'Accede con la misma cuenta que usas en la web.',
        ),
      ],
    );
  }
}

class StoresScreen extends StatefulWidget {
  const StoresScreen({super.key});

  @override
  State<StoresScreen> createState() => _StoresScreenState();
}

class _StoresScreenState extends State<StoresScreen> {
  late Future<List<Map<String, dynamic>>> storesFuture;

  @override
  void initState() {
    super.initState();
    storesFuture = _loadStores();
  }

  Future<List<Map<String, dynamic>>> _loadStores() async {
    final rows = await supabase
        .from('stores')
        .select(
          'id,name,description,province,municipality,cover_image_path,whatsapp',
        )
        .eq('is_published', true)
        .order('created_at', ascending: false)
        .limit(50);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> _refresh() async {
    final future = _loadStores();
    setState(() => storesFuture = future);
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: storesFuture,
      builder: (context, snapshot) {
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
            children: [
              const _SectionTitle(
                title: 'Tiendas',
                subtitle: 'Descubre negocios y productos de Cuba.',
              ),
              const SizedBox(height: 18),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (snapshot.hasError)
                _MessageCard(
                  title: 'No se pudieron cargar las tiendas',
                  message: 'Comprueba tu conexión e inténtalo de nuevo.',
                  action: 'Reintentar',
                  onPressed: _refresh,
                )
              else if ((snapshot.data ?? []).isEmpty)
                const _MessageCard(
                  title: 'Todavía no hay tiendas publicadas',
                  message: 'Cuando los negocios publiquen sus tiendas, aparecerán aquí.',
                )
              else
                ...(snapshot.data ?? []).map(
                  (store) => _StoreCard(store: store),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({required this.store});

  final Map<String, dynamic> store;

  @override
  Widget build(BuildContext context) {
    final path = store['cover_image_path'] as String?;
    final imageUrl = path == null || path.isEmpty
        ? null
        : supabase.storage.from(storeMediaBucket).getPublicUrl(path);
    final location = [
      store['municipality'],
      store['province'],
    ].where((value) => value != null && value.toString().trim().isNotEmpty).join(', ');

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE5EAF0)),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Color(0x080D2D55), blurRadius: 18, offset: Offset(0, 6)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 8,
            child: imageUrl == null
                ? Container(
                    color: cubaPaper,
                    child: const Icon(Icons.storefront_rounded, color: cubaBlue, size: 42),
                  )
                : Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: cubaPaper,
                      child: const Icon(Icons.storefront_rounded, color: cubaBlue, size: 42),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(store['name']?.toString() ?? 'Tienda',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: cubaBlueDeep)),
                if (location.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(location, style: const TextStyle(fontSize: 12, color: Color(0xFF7A8796))),
                ],
                if ((store['description'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(store['description'].toString(),
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF637184))),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PanelScreen extends StatelessWidget {
  const PanelScreen({required this.session, required this.onSignIn, super.key});

  final Session? session;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    if (session == null) {
      return _CenteredState(
        icon: Icons.lock_outline_rounded,
        title: 'Accede a tu cuenta',
        message: 'Inicia sesión con tu cuenta de CubaRed para administrar tu negocio.',
        action: 'Iniciar sesión',
        onPressed: onSignIn,
      );
    }
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: supabase
          .from('stores')
          .select('id,name,description,province,municipality,cover_image_path,is_published')
          .eq('owner_id', session!.user.id)
          .limit(1),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const _CenteredState(
            icon: Icons.cloud_off_outlined,
            title: 'No se pudo cargar tu panel',
            message: 'Comprueba tu conexión e inténtalo de nuevo.',
          );
        }
        final stores = snapshot.data ?? [];
        if (stores.isEmpty) {
          return const _CenteredState(
            icon: Icons.storefront_outlined,
            title: 'Crea tu tienda',
            message: 'Esta sección se conectará al flujo de creación de tienda de CubaRed.',
          );
        }
        final store = stores.first;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const _SectionTitle(title: 'Panel', subtitle: 'Administra tu negocio desde CubaRed.'),
            const SizedBox(height: 18),
            _StoreCard(store: store),
            const _MessageCard(
              title: 'Tu tienda está conectada',
              message: 'La administración de productos, planes, pedidos y edición de portada se incorporará en las siguientes etapas.',
            ),
          ],
        );
      },
    );
  }
}

class AccountScreen extends StatefulWidget {
  const AccountScreen({required this.session, super.key});

  final Session? session;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool isLogin = true;
  bool busy = false;
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (isLogin) {
        await supabase.auth.signInWithPassword(
          email: email.text.trim(),
          password: password.text,
        );
      } else {
        await supabase.auth.signUp(
          email: email.text.trim(),
          password: password.text,
          data: {'display_name': name.text.trim()},
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isLogin ? 'Sesión iniciada.' : 'Revisa tu correo para confirmar tu cuenta, si se solicita.')),
        );
      }
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo completar la operación. Inténtalo de nuevo.')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> resetPassword() async {
    final address = email.text.trim();
    if (address.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escribe tu correo electrónico primero.')),
      );
      return;
    }
    setState(() => busy = true);
    try {
      await supabase.auth.resetPasswordForEmail(address);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Te enviamos un enlace de recuperación. Revisa tu correo.')),
        );
      }
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo enviar el enlace. Inténtalo de nuevo.')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.session;
    if (active != null) {
      final user = active.user;
      final displayName = user.userMetadata?['display_name']?.toString() ??
          user.email?.split('@').first ?? 'Usuario CubaRed';
      return ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const _SectionTitle(title: 'Mi cuenta', subtitle: 'Tu acceso a CubaRed.'),
          const SizedBox(height: 18),
          CircleAvatar(
            radius: 30,
            backgroundColor: const Color(0xFFEAF1F9),
            child: Text(displayName.isNotEmpty ? displayName[0].toUpperCase() : 'C',
                style: const TextStyle(color: cubaBlue, fontWeight: FontWeight.w800, fontSize: 22)),
          ),
          const SizedBox(height: 12),
          Text(displayName, style: const TextStyle(fontSize: 20, color: cubaBlueDeep, fontWeight: FontWeight.w800)),
          Text(user.email ?? '', style: const TextStyle(color: Color(0xFF758294))),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: () async => supabase.auth.signOut(),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Cerrar sesión'),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
      children: [
        const _SectionTitle(title: 'Mi cuenta', subtitle: 'Usa la misma cuenta de CubaRed web.'),
        const SizedBox(height: 22),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Iniciar sesión')),
            ButtonSegment(value: false, label: Text('Crear cuenta')),
          ],
          selected: {isLogin},
          onSelectionChanged: (value) => setState(() => isLogin = value.first),
        ),
        const SizedBox(height: 18),
        if (!isLogin) ...[
          TextField(controller: name, textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre')),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(labelText: 'Correo electrónico'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: password,
          obscureText: true,
          autofillHints: [isLogin ? AutofillHints.password : AutofillHints.newPassword],
          decoration: const InputDecoration(labelText: 'Contraseña'),
        ),
        if (isLogin)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: busy ? null : resetPassword,
              child: const Text('¿Olvidaste tu contraseña?'),
            ),
          ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: busy ? null : submit,
          style: FilledButton.styleFrom(
            backgroundColor: cubaBlue,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: busy
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(isLogin ? 'Entrar' : 'Crear cuenta'),
        ),
      ],
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          color: cubaRed,
          fontWeight: FontWeight.w800,
          fontSize: 10,
          letterSpacing: 1.2,
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: cubaBlueDeep, letterSpacing: -0.7)),
          const SizedBox(height: 5),
          Text(subtitle, style: const TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF718093))),
        ],
      );
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.icon, required this.title, required this.description});
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE5EAF0)),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: const Color(0xFFEAF1F9), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: cubaBlue),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: cubaBlueDeep)),
                const SizedBox(height: 3),
                Text(description, style: const TextStyle(fontSize: 12, color: Color(0xFF718093))),
              ]),
            ),
          ],
        ),
      );
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.title, required this.message, this.action, this.onPressed});
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: cubaPaper,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xFFE5EAF0)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: cubaBlueDeep, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(message, style: const TextStyle(color: Color(0xFF718093), fontSize: 12, height: 1.5)),
          if (action != null && onPressed != null) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onPressed, child: Text(action!)),
          ],
        ]),
      );
}

class _CenteredState extends StatelessWidget {
  const _CenteredState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onPressed,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 48, color: cubaBlue),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, color: cubaBlueDeep, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF718093))),
            if (action != null && onPressed != null) ...[
              const SizedBox(height: 18),
              FilledButton(onPressed: onPressed, child: Text(action!)),
            ],
          ]),
        ),
      );
}

void _showComingSoon(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Las notificaciones se incorporarán en una próxima etapa.')),
  );
}
