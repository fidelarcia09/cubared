import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

const url = 'https://auocjrjxauoeyrbrmxhy.supabase.co';
const key = 'sb_publishable_4erIFajLhkb8T0iRuNFhxw__o8h8jjQ';
const blue = Color(0xFF1769C2), navy = Color(0xFF123B70), red = Color(0xFFD62839);
const ink = Color(0xFF182332), muted = Color(0xFF788596), paper = Color(0xFFF5F7FA);
final db = Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: url, publishableKey: key);
  runApp(const CubaRedApp());
}
class CubaRedApp extends StatefulWidget {
  const CubaRedApp({super.key});
  @override State<CubaRedApp> createState() => _CubaRedAppState();
}
class _CubaRedAppState extends State<CubaRedApp> {
  StreamSubscription<AuthState>? subscription;
  @override void initState() {
    super.initState();
    subscription = db.auth.onAuthStateChange.listen((_) { if (mounted) setState(() {}); });
  }
  @override void dispose() { subscription?.cancel(); super.dispose(); }
  @override Widget build(BuildContext context) => MaterialApp(
    title: 'CubaRed', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(seedColor: blue, primary: blue),
      textTheme: GoogleFonts.dmSansTextTheme(),
      appBarTheme: const AppBarTheme(backgroundColor: paper, foregroundColor: ink, elevation: 0)),
    home: const MainShell(),
  );
}
String? storePhoto(Map s) {
  final p = s['image_path']?.toString() ?? '';
  return p.isEmpty ? null : db.storage.from('store-images').getPublicUrl(p);
}
String? productPhoto(Map p) {
  final path = p['image_path']?.toString() ?? '';
  if (path.isNotEmpty) return db.storage.from('cubared-store-media').getPublicUrl(path);
  final external = p['image_url']?.toString() ?? '';
  return external.isEmpty ? null : external;
}
void message(BuildContext c, String s) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(s), behavior: SnackBarBehavior.floating));
Future<void> whatsapp(String? phone, String text) async {
  final number = (phone ?? '').replaceAll(RegExp('[^0-9]'), '');
  if (number.isEmpty) return;
  await launchUrl(Uri.parse('https://wa.me/' + number + '?text=' + Uri.encodeComponent(text)), mode: LaunchMode.externalApplication);
}
Widget photo(String? src, {double h = 90, double w = 90, double radius = 14}) => ClipRRect(
  borderRadius: BorderRadius.circular(radius), child: src == null ? Container(height: h, width: w, color: const Color(0xFFEAF1F9), child: const Icon(Icons.storefront, color: navy)) :
  Image.network(src, height: h, width: w, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(height: h, width: w, color: const Color(0xFFEAF1F9), child: const Icon(Icons.image_not_supported_outlined))),
);
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override State<MainShell> createState() => _MainShellState();
}
class _MainShellState extends State<MainShell> {
  int index = 0;
  final cart = <String, Map<String, dynamic>>{};
  void add(Map<String, dynamic> p) { setState(() { final id = p['id'].toString(); final old = cart[id]; cart[id] = {...p, 'qty': ((old?['qty'] ?? 0) as int) + 1}; }); message(context, 'Producto añadido al carrito.'); }
  void openCart() => Navigator.push(context, MaterialPageRoute(builder: (_) => CartPage(items: cart, changed: (v) => setState(() { cart..clear()..addAll(v); }))));
  @override Widget build(BuildContext context) {
    final admin = db.auth.currentUser?.appMetadata['role'] == 'admin';
    return Scaffold(
      appBar: AppBar(title: Row(children: [
        Container(width: 31, height: 31, decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(10)), child: const Center(child: Text('CR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11)))),
        const SizedBox(width: 9), const Text('CubaRed', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -.5)),
      ]), actions: [IconButton(onPressed: openCart, icon: Badge(isLabelVisible: cart.isNotEmpty, label: Text(cart.length.toString()), child: const Icon(Icons.shopping_bag_outlined)))]),
      body: IndexedStack(index: index, children: [
        HomePage(add: add, cart: openCart),
        const PlansPage(),
        StoresPage(add: add),
        AccountPage(panel: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StorePanelPage()))),
      ]),
      floatingActionButton: admin ? FloatingActionButton.small(backgroundColor: navy, foregroundColor: Colors.white, onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminPage())), child: const Icon(Icons.admin_panel_settings_outlined)) : null,
      bottomNavigationBar: NavigationBar(height: 70, selectedIndex: index, onDestinationSelected: (v) => setState(() => index = v), backgroundColor: Colors.white, indicatorColor: const Color(0xFFEAF3FF), destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Inicio'),
        NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'ShopCR'),
        NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Tiendas'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Cuenta'),
      ]),
    );
  }
}
class HomePage extends StatefulWidget {
  final void Function(Map<String, dynamic>) add; final VoidCallback cart;
  const HomePage({super.key, required this.add, required this.cart});
  @override State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  String query = '', category = 'Todos';
  late Future<List<dynamic>> future;
  @override void initState() { super.initState(); future = load(); }
  Future<List<dynamic>> load() async => Future.wait([
    db.from('products').select('id,store_id,owner_id,name,category,price,description,image_path,image_url,created_at').order('created_at', ascending: false).limit(30),
    db.from('stores').select('id,name,province,municipality,image_path').order('created_at', ascending: false).limit(20),
  ]);
  @override Widget build(BuildContext context) => FutureBuilder<List<dynamic>>(
    future: future,
    builder: (context, snap) {
      final products = snap.data == null ? <Map<String,dynamic>>[] : (snap.data![0] as List).cast<Map<String,dynamic>>();
      final stores = snap.data == null ? <Map<String,dynamic>>[] : (snap.data![1] as List).cast<Map<String,dynamic>>();
      final visible = products.where((p) => (category == 'Todos' || p['category'] == category) && (query.isEmpty || (p['name'].toString().toLowerCase().contains(query.toLowerCase())))).toList();
      return RefreshIndicator(onRefresh: () async => setState(() { future = load(); }), child: ListView(padding: const EdgeInsets.only(bottom: 22), children: [
        Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: TextField(onChanged: (v) => setState(() => query = v), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar productos y negocios'))),
        Container(height: 166, margin: const EdgeInsets.symmetric(horizontal: 12), padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue, Color(0xFF53A6D9)]), borderRadius: BorderRadius.circular(22), boxShadow: const [BoxShadow(color: Color(0x22123B70), blurRadius: 18, offset: Offset(0, 8))]), child: Stack(children: [
          const Align(alignment: Alignment.centerRight, child: Icon(Icons.shopping_bag_rounded, size: 102, color: Color(0x33FFFFFF))),
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('CUBARED · CERCA DE TI', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
            Spacer(), Text('Compra local.\\nApoya lo nuestro.', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, height: 1.05)),
            SizedBox(height: 7), Text('Descubre productos y negocios cubanos.', style: TextStyle(color: Color(0xFFE5F2FF), fontSize: 11)),
          ]),
        ])),
        SizedBox(height: 55, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), children: [
          for (final c in ['Todos','Alimentos','Belleza','Ropa','Tecnología','Hogar','Artesanía','Otros'])
            Padding(padding: const EdgeInsets.only(right: 7), child: ChoiceChip(label: Text(c), selected: category == c, onSelected: (_) => setState(() => category = c), selectedColor: blue, labelStyle: TextStyle(color: category == c ? Colors.white : muted, fontSize: 11, fontWeight: FontWeight.w700))),
        ])),
        _Heading('Productos destacados'),
        if (snap.connectionState == ConnectionState.waiting) const Center(child: CircularProgressIndicator())
        else if (snap.hasError || visible.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('Todavía no hay productos publicados.', textAlign: TextAlign.center, style: TextStyle(color: muted)))
        else SizedBox(height: 232, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [for (final p in visible) SizedBox(width: 165, child: ProductCard(p: p, add: () => widget.add(p)))])),
        _Heading('Tiendas de CubaRed'),
        if (stores.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('Las tiendas aparecerán aquí cuando se publiquen.', textAlign: TextAlign.center, style: TextStyle(color: muted)))
        else SizedBox(height: 88, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [for (final s in stores) Container(width: 185, margin: const EdgeInsets.only(right: 9), padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFFE9EDF2))), child: Row(children: [photo(storePhoto(s), h: 48, w: 48), const SizedBox(width: 8), Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(s['name'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)), Text((s['municipality'] ?? '') .toString() + ', ' + (s['province'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: muted))]))]))])),
      ]));
    },
  );
}
class _Heading extends StatelessWidget {
  final String title; const _Heading(this.title);
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(14, 19, 14, 11), child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: -.4)));
}
class ProductCard extends StatelessWidget {
  final Map<String,dynamic> p; final VoidCallback add;
  const ProductCard({super.key, required this.p, required this.add});
  @override Widget build(BuildContext context) => Container(width: 165, margin: const EdgeInsets.only(right: 10, bottom: 4), clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFFE9EDF2))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Expanded(child: SizedBox(width: double.infinity, child: photo(productPhoto(p), h: 130, w: 165, radius: 0))),
    Padding(padding: const EdgeInsets.fromLTRB(9, 6, 8, 6), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(p['name'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
      Row(children: [Expanded(child: Text(p['price'].toString() + ' CUP', style: const TextStyle(color: blue, fontWeight: FontWeight.w900, fontSize: 13))), IconButton(onPressed: add, visualDensity: VisualDensity.compact, style: IconButton.styleFrom(backgroundColor: blue, foregroundColor: Colors.white), icon: const Icon(Icons.add, size: 17))]),
    ])),
  ]));
}
class StoresPage extends StatefulWidget {
  final void Function(Map<String,dynamic>) add;
  const StoresPage({super.key, required this.add});
  @override State<StoresPage> createState() => _StoresPageState();
}
class _StoresPageState extends State<StoresPage> {
  String search = '';
  late Future<List<Map<String,dynamic>>> future;
  @override void initState() { super.initState(); future = loadStores(); }
  Future<List<Map<String,dynamic>>> loadStores() => db.from('stores').select('id,owner_id,name,province,municipality,description,whatsapp,image_path,cover_image_path,plan_id').order('created_at', ascending: false);
  @override Widget build(BuildContext context) => FutureBuilder<List<Map<String,dynamic>>>(
    future: future,
    builder: (context, snap) {
      final list = (snap.data ?? []).where((s) => (s['name'].toString() + ' ' + (s['province'] ?? '').toString() + ' ' + (s['municipality'] ?? '').toString()).toLowerCase().contains(search.toLowerCase())).toList();
      return RefreshIndicator(onRefresh: () async => setState(() {}), child: ListView(padding: const EdgeInsets.all(14), children: [
        const Text('Tiendas', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
        const Text('Descubre los negocios creados en CubaRed.', style: TextStyle(fontSize: 12, color: muted)),
        const SizedBox(height: 15), TextField(onChanged: (v) => setState(() => search = v), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar por nombre, provincia o municipio')),
        const SizedBox(height: 12),
        if (snap.connectionState == ConnectionState.waiting) const Center(child: CircularProgressIndicator())
        else if (snap.hasError || list.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('No hay tiendas que coincidan con la búsqueda.', textAlign: TextAlign.center, style: TextStyle(color: muted)))
        else for (final s in list) Card(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFE9EDF2))), child: ListTile(contentPadding: const EdgeInsets.all(10), leading: photo(storePhoto(s), h: 56, w: 56), title: Text(s['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)), subtitle: Text((s['province'] ?? '').toString() + ' · ' + (s['municipality'] ?? '').toString(), style: const TextStyle(color: muted, fontSize: 10)), trailing: const Icon(Icons.chevron_right, color: blue), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StoreDetailPage(store: s, add: widget.add)))),
      ]));
    },
  );
}
class StoreDetailPage extends StatefulWidget {
  final Map<String,dynamic> store; final void Function(Map<String,dynamic>) add;
  const StoreDetailPage({super.key, required this.store, required this.add});
  @override State<StoreDetailPage> createState() => _StoreDetailPageState();
}
class _StoreDetailPageState extends State<StoreDetailPage> {
  late Future<List<dynamic>> detailFuture;
  @override void initState() { super.initState(); detailFuture = loadDetail(); }
  Future<List<dynamic>> loadDetail() => Future.wait([
    db.from('products').select('id,store_id,owner_id,name,category,price,description,image_path,image_url').eq('store_id', widget.store['id']).order('created_at', ascending: false),
    db.from('store_reviews').select('id,rating,comment,created_at').eq('store_id', widget.store['id']).order('created_at', ascending: false),
  ]);
  Future<void> review() async {
    final user = db.auth.currentUser;
    if (user == null) { message(context, 'Inicia sesión para publicar una reseña.'); return; }
    int rating = 5; final note = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (c) => StatefulBuilder(builder: (c, setD) => AlertDialog(title: const Text('Valorar tienda'), content: Column(mainAxisSize: MainAxisSize.min, children: [
      DropdownButtonFormField<int>(value: rating, items: [1,2,3,4,5].map((v) => DropdownMenuItem(value: v, child: Text('$v estrellas'))).toList(), onChanged: (v) => setD(() => rating = v ?? 5)),
      TextField(controller: note, maxLines: 3, maxLength: 500, decoration: const InputDecoration(hintText: 'Tu comentario')),
    ]), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Publicar'))])));
    if (ok != true) return;
    try { await db.from('store_reviews').insert({'store_id': widget.store['id'], 'reviewer_id': user.id, 'rating': rating, 'comment': note.text.trim().isEmpty ? null : note.text.trim()}); if (mounted) { message(context, 'Reseña publicada.'); setState(() { detailFuture = loadDetail(); }); } }
    catch (_) { if (mounted) message(context, 'No se pudo publicar la reseña.'); }
  }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.store['name'].toString())), body: FutureBuilder<List<dynamic>>(
    future: detailFuture,
    builder: (context, snap) {
      final products = snap.data == null ? <Map<String,dynamic>>[] : (snap.data![0] as List).cast<Map<String,dynamic>>();
      final reviews = snap.data == null ? <Map<String,dynamic>>[] : (snap.data![1] as List).cast<Map<String,dynamic>>();
      return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        SizedBox(height: 150, width: double.infinity, child: photo(widget.store['cover_image_path'] == null ? null : db.storage.from('store-images').getPublicUrl(widget.store['cover_image_path']), h: 150, w: double.infinity, radius: 0)),
        Padding(padding: const EdgeInsets.all(15), child: Row(children: [photo(storePhoto(widget.store), h: 60, w: 60), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.store['name'].toString(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)), Text((widget.store['municipality'] ?? '').toString() + ', ' + (widget.store['province'] ?? '').toString(), style: const TextStyle(color: muted, fontSize: 11))]))])),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text((widget.store['description'] ?? '').toString(), style: const TextStyle(fontSize: 12, height: 1.5))),
        Padding(padding: const EdgeInsets.all(14), child: FilledButton.icon(onPressed: () => whatsapp(widget.store['whatsapp']?.toString(), 'Hola, vi tu tienda en CubaRed.'), icon: const Icon(Icons.chat), label: const Text('Contactar por WhatsApp'))),
        const _Heading('Productos'),
        if (snap.connectionState == ConnectionState.waiting) const Center(child: CircularProgressIndicator())
        else if (products.isEmpty) const Text('Esta tienda todavía no tiene productos.', textAlign: TextAlign.center, style: TextStyle(color: muted))
        else GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 12), itemCount: products.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .76), itemBuilder: (_, i) => ProductCard(p: products[i], add: () => widget.add(products[i]))),
        Padding(padding: const EdgeInsets.fromLTRB(15, 20, 15, 8), child: Row(children: [const Expanded(child: Text('Reseñas de clientes', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900))), TextButton(onPressed: review, child: const Text('Escribir'))])),
        for (final r in reviews) ListTile(leading: const Icon(Icons.star, color: Color(0xFFE6A817)), title: Text(r['rating'].toString() + '/5', style: const TextStyle(fontWeight: FontWeight.w900)), subtitle: Text((r['comment'] ?? 'Sin comentario').toString())),
      ]);
    },
  ));
}
class PlansPage extends StatefulWidget {
  const PlansPage({super.key});
  @override State<PlansPage> createState() => _PlansPageState();
}
class _PlansPageState extends State<PlansPage> {
  String period = 'monthly';
  final plans = const [
    ['free','Gratis','Acceso permanente','5'],
    ['basic','Básico','500 CUP','10'],
    ['entrepreneur','Emprendedor','1 150 CUP','25'],
    ['professional','Profesional','2 700 CUP','55'],
    ['ultra','Ultra','4 200 CUP','100'],
  ];
  Future<void> buy(List<String> p) async {
    final user = db.auth.currentUser;
    if (user == null) { message(context, 'Inicia sesión y crea tu tienda para solicitar un plan.'); return; }
    try {
      final store = await db.from('stores').select('id').eq('owner_id', user.id).maybeSingle();
      if (store == null) { message(context, 'Primero crea tu tienda desde Cuenta.'); return; }
      final existing = await db.from('store_plan_requests').select('id,order_code,amount_cup,plan_id,billing_period,payment_transaction_number').eq('store_id', store['id']).eq('status', 'pending').order('created_at', ascending: false).limit(1);
      Map<String,dynamic>? order = existing.isEmpty ? null : existing.first;
      if (order == null) order = await db.from('store_plan_requests').insert({'store_id': store['id'], 'user_id': user.id, 'plan_id': p[0], 'billing_period': period, 'status': 'pending'}).select('id,order_code,amount_cup,plan_id,billing_period,payment_transaction_number').single();
      else if (order['plan_id'] != p[0] || order['billing_period'] != period) { message(context, 'Ya tienes una solicitud pendiente.'); return; }
      final tx = TextEditingController(text: order['payment_transaction_number']?.toString() ?? '');
      if (!mounted) return;
      await showModalBottomSheet(context: context, isScrollControlled: true, builder: (c) => Padding(padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(c).viewInsets.bottom + 20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Solicitud de plan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8), Text('Orden: ' + (order!['order_code'] ?? 'Pendiente').toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
        Text('Total: ' + (order['amount_cup'] ?? '0').toString() + ' CUP', style: const TextStyle(color: blue, fontSize: 18, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8), const Text('Envía el pago por el método indicado por CubaRed y escribe el número de transacción para revisión.', style: TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 10), TextField(controller: tx, decoration: const InputDecoration(labelText: 'Número de transacción')),
        const SizedBox(height: 12), SizedBox(width: double.infinity, child: FilledButton(onPressed: () async {
          if (tx.text.trim().length < 3) { message(context, 'Escribe un número válido.'); return; }
          try { await db.from('store_plan_requests').update({'payment_transaction_number': tx.text.trim()}).eq('id', order!['id']).eq('user_id', user.id); if (c.mounted) Navigator.pop(c); if (mounted) message(context, 'Transacción enviada para revisión.'); }
          catch (_) { if (mounted) message(context, 'No se pudo enviar la transacción.'); }
        }, child: const Text('Enviar número'))),
      ])));
    } catch (_) { if (mounted) message(context, 'No se pudo preparar la solicitud.'); }
  }
  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(14), children: [
    const Text('Crece con tu tienda.', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
    const Text('Compara la capacidad y las herramientas de cada plan.', style: TextStyle(color: muted, fontSize: 12)),
    const SizedBox(height: 14),
    SegmentedButton<String>(segments: const [ButtonSegment(value: 'monthly', label: Text('Mensual')), ButtonSegment(value: 'annual', label: Text('Anual'))], selected: {period}, onSelectionChanged: (s) => setState(() => period = s.first)),
    for (final p in plans) Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(top: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: p[0] == 'professional' ? blue : const Color(0xFFE9EDF2))), child: Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(p[1], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
      Text(p[0] == 'free' ? 'Gratis · Permanente' : (period == 'annual' ? (p[0] == 'basic' ? '5 000' : p[0] == 'entrepreneur' ? '11 500' : p[0] == 'professional' ? '27 000' : '42 000') + ' CUP / año' : p[2] + ' / mes'), style: const TextStyle(color: blue, fontWeight: FontWeight.w900, fontSize: 16)),
      Text('Hasta ' + p[3] + ' productos publicados', style: const TextStyle(color: muted, fontSize: 11)),
      const SizedBox(height: 8), const Text('Administración de tienda, catálogo, fotos, categorías, WhatsApp y reseñas. Los planes superiores añaden más diseños y personalización.', style: TextStyle(fontSize: 11, height: 1.45)),
      const SizedBox(height: 10), SizedBox(width: double.infinity, child: p[0] == 'free' ? const OutlinedButton(onPressed: null, child: Text('Incluido · Permanente')) : FilledButton(onPressed: () => buy(p), child: const Text('Solicitar plan'))),
    ]))),
    const Padding(padding: EdgeInsets.all(8), child: Text('Las solicitudes quedan pendientes hasta que el equipo de CubaRed confirme el pago.', style: TextStyle(color: muted, fontSize: 10))),
  ]);
}
class AccountPage extends StatefulWidget {
  final VoidCallback panel; const AccountPage({super.key, required this.panel});
  @override State<AccountPage> createState() => _AccountPageState();
}
class _AccountPageState extends State<AccountPage> {
  bool register = false, reset = false, busy = false;
  final email = TextEditingController(), password = TextEditingController();
  @override void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  Future<void> submit() async {
    setState(() => busy = true);
    try {
      if (reset) { await db.auth.resetPasswordForEmail(email.text.trim()); if (mounted) message(context, 'Si el correo existe, recibirás el enlace de recuperación.'); }
      else if (register) { await db.auth.signUp(email: email.text.trim(), password: password.text); if (mounted) message(context, 'Cuenta creada. Revisa tu correo si se requiere confirmación.'); }
      else { await db.auth.signInWithPassword(email: email.text.trim(), password: password.text); }
    } on AuthException catch (e) { if (mounted) message(context, e.message); }
    catch (_) { if (mounted) message(context, 'No se pudo completar la operación.'); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override Widget build(BuildContext context) {
    final user = db.auth.currentUser;
    if (user == null) return ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE9EDF2))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(15)), child: const Center(child: Text('CR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)))),
        const SizedBox(height: 14), Text(reset ? 'Recuperar cuenta' : register ? 'Crear cuenta' : 'Bienvenido a CubaRed', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
        const SizedBox(height: 14), TextField(controller: email, decoration: const InputDecoration(labelText: 'Correo electrónico', prefixIcon: Icon(Icons.mail_outline))),
        if (!reset) ...[const SizedBox(height: 10), TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña', prefixIcon: Icon(Icons.lock_outline)))],
        const SizedBox(height: 14), SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : submit, child: Text(busy ? 'Procesando…' : reset ? 'Enviar enlace' : register ? 'Crear cuenta' : 'Iniciar sesión'))),
        TextButton(onPressed: () => setState(() { reset = false; register = !register; }), child: Text(register ? 'Ya tengo una cuenta' : 'Crear una cuenta')),
        TextButton(onPressed: () => setState(() { reset = !reset; register = false; }), child: Text(reset ? 'Volver al inicio de sesión' : '¿Olvidaste tu contraseña?')),
      ])),
    ]);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(21)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const CircleAvatar(backgroundColor: Color(0x33FFFFFF), child: Icon(Icons.person, color: Colors.white)),
        const SizedBox(height: 12), Text(user.email ?? 'Cuenta CubaRed', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
        const Text('Cuenta activa en CubaRed', style: TextStyle(color: Color(0xFFD8EAFF), fontSize: 11)),
      ])),
      const SizedBox(height: 12),
      ListTile(tileColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.storefront_outlined, color: navy), title: const Text('Mi negocio'), subtitle: const Text('Crear y administrar tu tienda'), onTap: widget.panel),
      ListTile(tileColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.notifications_none, color: navy), title: const Text('Novedades'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage()))),
      ListTile(tileColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.star_outline, color: navy), title: const Text('Valorar CubaRed'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlatformReviewPage()))),
      ListTile(tileColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.logout, color: red), title: const Text('Cerrar sesión'), onTap: () => db.auth.signOut()),
    ]);
  }
}
class StorePanelPage extends StatefulWidget {
  const StorePanelPage({super.key});
  @override State<StorePanelPage> createState() => _StorePanelPageState();
}
class _StorePanelPageState extends State<StorePanelPage> {
  Map<String,dynamic>? store; List<Map<String,dynamic>> products = []; bool loading = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    final u = db.auth.currentUser; if (u == null) { setState(() => loading = false); return; }
    try { final s = await db.from('stores').select('id,owner_id,name,province,municipality,description,whatsapp,image_path,cover_image_path,plan_id,plan_period,plan_status').eq('owner_id', u.id).maybeSingle();
      final p = s == null ? <Map<String,dynamic>>[] : await db.from('products').select('id,store_id,owner_id,name,category,price,description,image_path,image_url').eq('store_id', s['id']).order('created_at', ascending: false);
      if (mounted) setState(() { store = s; products = p; loading = false; });
    } catch (_) { if (mounted) setState(() => loading = false); }
  }
  Future<Uint8List?> pick() async { final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 1600); return f == null ? null : f.readAsBytes(); }
  Future<void> editStore() async {
    final u = db.auth.currentUser; if (u == null) return;
    final name = TextEditingController(text: store?['name']?.toString() ?? ''), province = TextEditingController(text: store?['province']?.toString() ?? ''), municipality = TextEditingController(text: store?['municipality']?.toString() ?? ''), desc = TextEditingController(text: store?['description']?.toString() ?? ''), phone = TextEditingController(text: store?['whatsapp']?.toString() ?? '');
    Uint8List? image, cover;
    final ok = await showDialog<bool>(context: context, builder: (c) => StatefulBuilder(builder: (c, setD) => AlertDialog(title: Text(store == null ? 'Crear tienda' : 'Editar tienda'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: name, decoration: const InputDecoration(labelText: 'Nombre')), TextField(controller: province, decoration: const InputDecoration(labelText: 'Provincia')), TextField(controller: municipality, decoration: const InputDecoration(labelText: 'Municipio')), TextField(controller: desc, maxLines: 3, decoration: const InputDecoration(labelText: 'Descripción')), TextField(controller: phone, decoration: const InputDecoration(labelText: 'WhatsApp')),
      OutlinedButton(onPressed: () async { image = await pick(); setD(() {}); }, child: Text(image == null ? 'Foto de tienda' : 'Foto seleccionada')),
      OutlinedButton(onPressed: () async { cover = await pick(); setD(() {}); }, child: Text(cover == null ? 'Portada' : 'Portada seleccionada')),
    ])), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Guardar'))])));
    if (ok != true || name.text.trim().isEmpty) return;
    try {
      String? imagePath = store?['image_path']?.toString(), coverPath = store?['cover_image_path']?.toString();
      if (image != null) { imagePath = u.id + '/store-profile-' + DateTime.now().millisecondsSinceEpoch.toString() + '.jpg'; await db.storage.from('store-images').uploadBinary(imagePath, image!, fileOptions: const FileOptions(contentType: 'image/jpeg')); }
      if (cover != null) { coverPath = u.id + '/store-cover-' + DateTime.now().millisecondsSinceEpoch.toString() + '.jpg'; await db.storage.from('store-images').uploadBinary(coverPath, cover!, fileOptions: const FileOptions(contentType: 'image/jpeg')); }
      final payload = {'owner_id': u.id, 'name': name.text.trim(), 'province': province.text.trim(), 'municipality': municipality.text.trim(), 'description': desc.text.trim(), 'whatsapp': phone.text.trim(), 'image_path': imagePath, 'cover_image_path': coverPath};
      if (store == null) await db.from('stores').insert(payload); else await db.from('stores').update(payload).eq('id', store!['id']).eq('owner_id', u.id);
      if (mounted) { message(context, 'Tienda guardada.'); await load(); }
    } catch (_) { if (mounted) message(context, 'No se pudo guardar la tienda.'); }
  }
  Future<void> addProduct() async {
    final u = db.auth.currentUser; if (u == null || store == null) { message(context, 'Primero crea tu tienda.'); return; }
    final name = TextEditingController(), cat = TextEditingController(text: 'Otros'), price = TextEditingController(), desc = TextEditingController(); Uint8List? image;
    final ok = await showDialog<bool>(context: context, builder: (c) => StatefulBuilder(builder: (c, setD) => AlertDialog(title: const Text('Añadir producto'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: name, decoration: const InputDecoration(labelText: 'Nombre')), TextField(controller: cat, decoration: const InputDecoration(labelText: 'Categoría')), TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Precio CUP')), TextField(controller: desc, maxLines: 3, decoration: const InputDecoration(labelText: 'Descripción')),
      OutlinedButton(onPressed: () async { image = await pick(); setD(() {}); }, child: Text(image == null ? 'Foto del producto' : 'Foto seleccionada')),
    ])), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Publicar'))])));
    if (ok != true) return;
    final value = double.tryParse(price.text.replaceAll(',', '.')); if (name.text.trim().isEmpty || value == null || value < 0) { message(context, 'Revisa el nombre y el precio.'); return; }
    final limits = {'free': 5, 'basic': 10, 'entrepreneur': 25, 'professional': 55, 'ultra': 100}; final limit = limits[store!['plan_id']?.toString() ?? 'free'] ?? 5;
    if (products.length >= limit) { message(context, 'Has alcanzado el límite de tu plan.'); return; }
    try {
      String? path;
      if (image != null) { path = u.id + '/' + DateTime.now().millisecondsSinceEpoch.toString() + '.jpg'; await db.storage.from('cubared-store-media').uploadBinary(path, image!, fileOptions: const FileOptions(contentType: 'image/jpeg')); }
      await db.from('products').insert({'store_id': store!['id'], 'owner_id': u.id, 'name': name.text.trim(), 'category': cat.text.trim().isEmpty ? 'Otros' : cat.text.trim(), 'price': value, 'description': desc.text.trim(), 'image_path': path});
      if (mounted) { message(context, 'Producto publicado.'); await load(); }
    } catch (_) { if (mounted) message(context, 'No se pudo publicar el producto.'); }
  }
  Future<void> remove(Map p) async {
    try { await db.from('products').delete().eq('id', p['id']).eq('owner_id', db.auth.currentUser!.id); final path = p['image_path']?.toString(); if (path != null && path.isNotEmpty) await db.storage.from('cubared-store-media').remove([path]); if (mounted) { message(context, 'Producto eliminado.'); await load(); } }
    catch (_) { if (mounted) message(context, 'No se pudo eliminar.'); }
  }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Centro de control')), body: loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.all(14), children: [
    Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(20)), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('CUBARED · CENTRO DE CONTROL', style: TextStyle(color: Color(0xFFD8EAFF), fontSize: 9, fontWeight: FontWeight.w900)), SizedBox(height: 9), Text('Tu negocio,\\nen tus manos.', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)), SizedBox(height: 7), Text('Gestiona tu tienda y tu catálogo.', style: TextStyle(color: Color(0xFFE5F2FF), fontSize: 11))])),
    const SizedBox(height: 12), FilledButton.icon(onPressed: editStore, icon: const Icon(Icons.storefront), label: Text(store == null ? 'Crear mi tienda' : 'Editar mi tienda')),
    if (store != null) ...[
      Row(children: [const Expanded(child: Text('Mis productos', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900))), FilledButton.tonalIcon(onPressed: addProduct, icon: const Icon(Icons.add), label: const Text('Añadir'))]),
      for (final p in products) Card(color: Colors.white, elevation: 0, child: ListTile(leading: photo(productPhoto(p), h: 48, w: 48), title: Text(p['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text(p['price'].toString() + ' CUP'), trailing: IconButton(onPressed: () => remove(p), icon: const Icon(Icons.delete_outline, color: red)))),
    ],
  ]));
}
class CartPage extends StatefulWidget {
  final Map<String,Map<String,dynamic>> items; final ValueChanged<Map<String,Map<String,dynamic>>> changed;
  const CartPage({super.key, required this.items, required this.changed});
  @override State<CartPage> createState() => _CartPageState();
}
class _CartPageState extends State<CartPage> {
  late Map<String,Map<String,dynamic>> items = Map.from(widget.items);
  double get total => items.values.fold(0, (v,p) => v + (double.tryParse(p['price'].toString()) ?? 0) * (p['qty'] as int));
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Mi carrito')), body: items.isEmpty ? const Center(child: Text('Tu carrito está vacío.', style: TextStyle(color: muted))) : ListView(padding: const EdgeInsets.all(14), children: [
    for (final e in items.entries) Card(color: Colors.white, elevation: 0, child: ListTile(leading: photo(productPhoto(e.value), h: 48, w: 48), title: Text(e.value['name'].toString()), subtitle: Text(e.value['price'].toString() + ' CUP'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(onPressed: () => setState(() { final n = (e.value['qty'] as int) - 1; if (n < 1) { items.remove(e.key); } else { items[e.key] = {...e.value, 'qty': n}; } widget.changed(items); }), icon: const Icon(Icons.remove_circle_outline)),
      Text((e.value['qty']).toString()),
      IconButton(onPressed: () => setState(() { items[e.key] = {...e.value, 'qty': (e.value['qty'] as int) + 1}; widget.changed(items); }), icon: const Icon(Icons.add_circle_outline)),
    ]))),
    Padding(padding: const EdgeInsets.all(12), child: Text('Total: ' + total.toStringAsFixed(2) + ' CUP', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
    FilledButton.icon(onPressed: () async {
      final ids = items.values.map((p) => p['store_id'].toString()).toSet();
      if (ids.length != 1) { message(context, 'Envía un pedido de una tienda a la vez.'); return; }
      final first = items.values.first; final s = await db.from('stores').select('name,whatsapp').eq('id', first['store_id']).maybeSingle();
      if (s == null) { message(context, 'No se encontró la tienda.'); return; }
      final lines = items.values.map((p) => p['name'].toString() + ' x' + p['qty'].toString() + ' — ' + p['price'].toString() + ' CUP').join('\\n');
      await whatsapp(s['whatsapp']?.toString(), 'Hola, quiero realizar este pedido en ' + s['name'].toString() + ':\\n' + lines + '\\nTotal: ' + total.toStringAsFixed(2) + ' CUP');
    }, icon: const Icon(Icons.chat), label: const Text('Enviar pedido por WhatsApp')),
  ]));
}
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Novedades')), body: FutureBuilder<List<Map<String,dynamic>>>(future: db.from('platform_notifications').select('id,title,body,created_at').order('created_at', ascending: false).limit(50), builder: (context, snap) {
    final rows = snap.data ?? [];
    if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
    if (rows.isEmpty) return const Center(child: Text('Todavía no hay novedades.'));
    return ListView(padding: const EdgeInsets.all(14), children: [for (final n in rows) Card(color: Colors.white, elevation: 0, child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(n['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w900)), const SizedBox(height: 6), Text(n['body'].toString(), style: const TextStyle(fontSize: 12, height: 1.45))])))]);
  }));
}
class PlatformReviewPage extends StatefulWidget {
  const PlatformReviewPage({super.key});
  @override State<PlatformReviewPage> createState() => _PlatformReviewPageState();
}
class _PlatformReviewPageState extends State<PlatformReviewPage> {
  int rating = 5; final note = TextEditingController(); bool busy = false;
  @override void dispose() { note.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Valorar CubaRed')), body: ListView(padding: const EdgeInsets.all(16), children: [
    const Text('Tu opinión nos ayuda a mejorar.', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
    DropdownButtonFormField<int>(value: rating, items: [1,2,3,4,5].map((v) => DropdownMenuItem(value: v, child: Text(v.toString() + ' estrellas'))).toList(), onChanged: (v) => setState(() => rating = v ?? 5)),
    const SizedBox(height: 10), TextField(controller: note, maxLines: 4, maxLength: 1000, decoration: const InputDecoration(hintText: 'Escribe tu comentario')),
    const SizedBox(height: 10), FilledButton(onPressed: busy ? null : () async { final u = db.auth.currentUser; if (u == null) { message(context, 'Inicia sesión para publicar.'); return; } setState(() => busy = true); try { await db.from('platform_reviews').insert({'reviewer_id': u.id, 'rating': rating, 'comment': note.text.trim().isEmpty ? null : note.text.trim()}); if (context.mounted) { message(context, '¡Gracias por tu reseña!'); Navigator.pop(context); } } catch (_) { if (context.mounted) message(context, 'No se pudo publicar.'); } finally { if (mounted) setState(() => busy = false); } }, child: const Text('Publicar reseña')),
  ]));
}
class AdminPage extends StatefulWidget {
  const AdminPage({super.key});
  @override State<AdminPage> createState() => _AdminPageState();
}
class _AdminPageState extends State<AdminPage> {
  final title = TextEditingController(), body = TextEditingController();
  @override void dispose() { title.dispose(); body.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    if (db.auth.currentUser?.appMetadata['role'] != 'admin') return const Scaffold(body: Center(child: Text('Acceso reservado al administrador.')));
    return Scaffold(appBar: AppBar(title: const Text('Administración')), body: ListView(padding: const EdgeInsets.all(14), children: [
      const Text('Publicar novedad', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
      TextField(controller: title, decoration: const InputDecoration(labelText: 'Título', counterText: '')),
      TextField(controller: body, maxLines: 3, maxLength: 1000, decoration: const InputDecoration(labelText: 'Mensaje')),
      FilledButton(onPressed: () async { if (title.text.trim().length < 2 || body.text.trim().length < 2) return; try { await db.from('platform_notifications').insert({'title': title.text.trim(), 'body': body.text.trim(), 'created_by': db.auth.currentUser!.id}); title.clear(); body.clear(); if (mounted) message(context, 'Novedad publicada.'); } catch (_) { if (mounted) message(context, 'No se pudo publicar.'); } }, child: const Text('Publicar')),
      const SizedBox(height: 18), const Text('Solicitudes de planes', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
      FutureBuilder<List<Map<String,dynamic>>>(future: db.from('store_plan_requests').select('id,plan_id,billing_period,order_code,amount_cup,payment_transaction_number,stores(name)').eq('status', 'pending').order('created_at', ascending: true), builder: (context, snap) {
        final rows = snap.data ?? [];
        if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        return Column(children: [for (final r in rows) Card(color: Colors.white, elevation: 0, child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(((r['stores'] as Map?)?['name'] ?? 'Tienda').toString() + ' · ' + r['plan_id'].toString(), style: const TextStyle(fontWeight: FontWeight.w900)),
          Text(r['billing_period'].toString() + ' · ' + r['amount_cup'].toString() + ' CUP · ' + (r['order_code'] ?? '').toString(), style: const TextStyle(fontSize: 10, color: muted)),
          Text('Transacción: ' + (r['payment_transaction_number'] ?? 'No enviada').toString(), style: const TextStyle(fontSize: 11)),
          Row(children: [Expanded(child: FilledButton(onPressed: () => decide(r['id'].toString(), true), child: const Text('Aprobar'))), const SizedBox(width: 8), Expanded(child: OutlinedButton(onPressed: () => decide(r['id'].toString(), false), child: const Text('Rechazar')))]),
        ])))]);
      }),
    ]));
  }
  Future<void> decide(String id, bool approve) async {
    try { await db.rpc('review_store_plan_request', params: {'p_request_id': id, 'p_approve': approve}); if (mounted) { message(context, approve ? 'Plan activado.' : 'Solicitud rechazada.'); setState(() {}); } }
    catch (_) { if (mounted) message(context, 'No se pudo revisar la solicitud.'); }
  }
}
