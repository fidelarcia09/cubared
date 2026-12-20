// CubaRed Flutter Android application.
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:open_filex/open_filex.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

const blue = Color(0xFF1769E0), navy = Color(0xFF102D55), pale = Color(0xFFEAF2FF), bg = Color(0xFFF4F7FC), muted = Color(0xFF718096);
const supabaseUrl = 'https://auocjrjxauoeyrbrmxhy.supabase.co';
const supabaseKey = 'sb_publishable_4erIFajLhkb8T0iRuNFhxw__o8h8jjQ';
final db = Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  runApp(const CubaRedApp());
}
class CubaRedApp extends StatelessWidget {
  const CubaRedApp({super.key});
  @override Widget build(BuildContext context) => MaterialApp(
    title: 'CubaRed', debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFFF4F7FC),
      colorScheme: ColorScheme.fromSeed(seedColor: blue, primary: blue, surface: Colors.white),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF4F7FC), foregroundColor: navy,
        elevation: 0, centerTitle: false, scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(color: navy, fontSize: 19, fontWeight: FontWeight.w800),
      ),
      cardTheme: CardThemeData(color: Colors.white, elevation: 0, margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFE8EEF7)))),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
        backgroundColor: blue, foregroundColor: Colors.white, elevation: 0,
        minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
        foregroundColor: blue, side: const BorderSide(color: Color(0xFFD8E5F7)),
        minimumSize: const Size(0, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: const Color(0xFFF7F9FD),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: const TextStyle(color: muted, fontSize: 13, fontWeight: FontWeight.w500),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFE4EAF3))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: blue, width: 1.5)),
      ),
      snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    ), home: const UpdateGate());
}

class UpdateGate extends StatefulWidget {
  const UpdateGate({super.key});
  @override State<UpdateGate> createState() => _UpdateGateState();
}
class _UpdateGateState extends State<UpdateGate> {
  @override void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkForUpdate());
  }

  Future<void> _checkForUpdate() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final response = await http.get(
        Uri.parse('https://api.github.com/repos/fidelarcia09/cubared/releases/latest'),
        headers: {'Accept': 'application/vnd.github+json'},
      ).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200 || !mounted) return;
      final release = jsonDecode(response.body) as Map<String, dynamic>;
      final body = release['body']?.toString() ?? '';
      final match = RegExp(r'buildNumber:\s*(\d+)').firstMatch(body);
      final latestBuild = int.tryParse(match?.group(1) ?? '') ?? 0;
      final currentBuild = int.tryParse(info.buildNumber) ?? 0;
      final assets = (release['assets'] as List<dynamic>? ?? const []);
      Map<String, dynamic>? apk;
      for (final asset in assets) {
        final item = asset as Map<String, dynamic>;
        if (item['name'] == 'app-release.apk') { apk = item; break; }
      }
      final url = apk?['browser_download_url']?.toString();
      final size = (apk?['size'] as num?)?.toInt() ?? 0;
      if (latestBuild <= currentBuild || url == null || url.isEmpty || !mounted) return;
      final tag = release['tag_name']?.toString() ?? 'Nueva versión';
      await showDialog<void>(
        context: context, barrierDismissible: false,
        builder: (_) => _UpdateDialog(version: tag, url: url, size: size),
      );
    } catch (_) {
      // A failed version check must never prevent normal app access.
    }
  }

  @override Widget build(BuildContext context) => const AuthGate();
}

class _UpdateDialog extends StatefulWidget {
  final String version, url;
  final int size;
  const _UpdateDialog({required this.version, required this.url, required this.size});
  @override State<_UpdateDialog> createState() => _UpdateDialogState();
}
class _UpdateDialogState extends State<_UpdateDialog> {
  double progress = 0;
  bool downloading = false;
  String? error;
  int downloaded = 0;

  String get _sizeLabel => widget.size >= 1024 * 1024
      ? '${(widget.size / (1024 * 1024)).toStringAsFixed(1)} MB'
      : '${(widget.size / 1024).toStringAsFixed(0)} KB';

  Future<void> _downloadAndInstall() async {
    setState(() { downloading = true; error = null; progress = 0; downloaded = 0; });
    final client = http.Client();
    IOSink? sink;
    try {
      final request = http.Request('GET', Uri.parse(widget.url));
      final response = await client.send(request).timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) throw Exception('No se pudo descargar la actualización.');
      final total = response.contentLength ?? widget.size;
      final file = File('${Directory.systemTemp.path}/cubared-update.apk');
      sink = file.openWrite();
      await for (final chunk in response.stream) {
        sink.add(chunk);
        downloaded += chunk.length;
        if (mounted) setState(() => progress = total > 0 ? downloaded / total : 0);
      }
      await sink.flush();
      await sink.close();
      sink = null;
      if (!mounted) return;
      setState(() => progress = 1);
      final result = await OpenFilex.open(
        file.path, type: 'application/vnd.android.package-archive');
      if (result.type != ResultType.done && mounted) {
        setState(() => error = 'Android no pudo abrir el instalador. Revisa el permiso para instalar aplicaciones de esta fuente.');
      }
    } catch (e) {
      if (mounted) setState(() => error = 'No se pudo completar la descarga. Comprueba tu conexión e inténtalo otra vez.');
    } finally {
      await sink?.close();
      client.close();
      if (mounted) setState(() => downloading = false);
    }
  }

  @override Widget build(BuildContext context) => PopScope(
    canPop: !downloading,
    child: AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(children: const [
        Icon(Icons.system_update_rounded, color: blue),
        SizedBox(width: 9),
        Expanded(child: Text('Nueva versión disponible')),
      ]),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('CubaRed ${widget.version}', style: const TextStyle(color: navy, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text('Actualización: $_sizeLabel', style: const TextStyle(color: muted, fontSize: 12)),
        if (downloading) ...[
          const SizedBox(height: 18),
          LinearProgressIndicator(value: progress, minHeight: 8,
            backgroundColor: pale, color: blue, borderRadius: BorderRadius.circular(20)),
          const SizedBox(height: 8),
          Text('${(progress * 100).toStringAsFixed(0)}%  •  ${(downloaded / (1024 * 1024)).toStringAsFixed(1)} MB de $_sizeLabel',
            style: const TextStyle(color: muted, fontSize: 11)),
        ],
        if (error != null) ...[
          const SizedBox(height: 12),
          Text(error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
        ],
      ]),
      actions: [
        TextButton(
          onPressed: downloading ? null : () => Navigator.pop(context),
          child: const Text('Ahora no')),
        FilledButton.icon(
          onPressed: downloading ? null : _downloadAndInstall,
          icon: downloading
            ? const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white))
            : const Icon(Icons.download_rounded),
          label: Text(downloading ? 'Descargando…' : 'Actualizar')),
      ],
    ),
  );
}


void showImageViewer(BuildContext context, String url) {
  showDialog<void>(context: context, barrierColor: Colors.black, builder: (d) => Dialog.fullscreen(
    backgroundColor: Colors.black,
    child: Stack(children: [
      Positioned.fill(child: Center(child: InteractiveViewer(minScale: 0.8, maxScale: 5, panEnabled: true, child: Image.network(url, fit: BoxFit.contain, errorBuilder: (_,__,___) => const Icon(Icons.broken_image_outlined, color: Colors.white, size: 48))))),
      Positioned(top: 12, right: 12, child: SafeArea(child: IconButton(onPressed: () => Navigator.pop(d), icon: const Icon(Icons.close, color: Colors.white, size: 28), style: IconButton.styleFrom(backgroundColor: Colors.black54)))),
      const Positioned(bottom: 18, left: 0, right: 0, child: Text('Pellizca para acercar · Arrastra para moverte', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 12))),
    ]),
  ));
}
Future<String> uploadWebpImage(File source, String folder) async {
  final bytes = await FlutterImageCompress.compressWithFile(
    source.path, format: CompressFormat.webp, quality: 78,
    minWidth: 1280, minHeight: 1280, keepExif: false);
  if (bytes == null || bytes.isEmpty) throw Exception('No se pudo convertir la imagen a WebP.');
  final uid = db.auth.currentUser!.id;
  final path = '$uid/$folder/${DateTime.now().microsecondsSinceEpoch}.webp';
  await db.storage.from('cubared-images').uploadBinary(
    path, bytes, fileOptions: const FileOptions(
      contentType: 'image/webp', cacheControl: '31536000', upsert: false));
  return db.storage.from('cubared-images').getPublicUrl(path);
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: db.auth.onAuthStateChange,
    builder: (context, snap) {
      final user = snap.data?.session?.user ?? db.auth.currentUser;
      if (user == null) return const LoginPage();
      final admin = user.appMetadata['role'] == 'admin';
      return FutureBuilder<Map<String,dynamic>?>(
        future: db.from('cr_profiles').select().eq('user_id', user.id).maybeSingle(),
        builder: (context, p) {
          if (p.connectionState == ConnectionState.waiting) return const Loading();
          if (p.hasError) return MessagePage('No se pudo cargar el perfil. Revisa la conexión.');
          if (p.data == null) return const MessagePage('Tu perfil se está preparando. Cierra sesión y vuelve a entrar.');
          if (!admin && p.data!['eligibility_status'] != 'approved') return ApprovalPage(status: p.data!['eligibility_status'].toString());
          if (!admin && p.data!['is_suspended'] == true) return const MessagePage('Tu cuenta está suspendida. Contacta al equipo de CubaRed.');
          return MainShell(isAdmin: admin);
        });
    });
}
class Loading extends StatelessWidget { const Loading({super.key}); @override Widget build(BuildContext c) => const Scaffold(body: Center(child: CircularProgressIndicator(color: blue))); }
class MessagePage extends StatelessWidget {
  final String message; const MessagePage(this.message,{super.key});
  @override Widget build(BuildContext c) => Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Brand(), const SizedBox(height: 18), Text(message,textAlign: TextAlign.center,style: const TextStyle(color: navy)),
    const SizedBox(height: 18), OutlinedButton(onPressed: () => db.auth.signOut(), child: const Text('Cerrar sesión'))
  ]))));
}
class ApprovalPage extends StatelessWidget {
  final String status; const ApprovalPage({super.key,required this.status});
  @override Widget build(BuildContext c) => Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Brand(), const SizedBox(height: 18),
    Text(status == 'rejected' ? 'Solicitud no aprobada' : 'Cuenta pendiente de aprobación',style: const TextStyle(color: navy,fontSize: 20,fontWeight: FontWeight.w900)),
    const SizedBox(height: 8), Text(status == 'rejected' ? 'El administrador no aprobó el acceso.' : 'El administrador revisará tu solicitud antes de activar tu cuenta.',textAlign: TextAlign.center,style: const TextStyle(color: muted)),
    const SizedBox(height: 18), OutlinedButton(onPressed: () => db.auth.signOut(),child: const Text('Cerrar sesión'))
  ]))));
}
class LoginPage extends StatefulWidget { const LoginPage({super.key}); @override State<LoginPage> createState()=>_LoginPageState(); }
class _LoginPageState extends State<LoginPage> {
  final email=TextEditingController(), pass=TextEditingController(), name=TextEditingController(), province=TextEditingController(), municipality=TextEditingController();
  bool signup=false, cuban=false, busy=false, hide=true; String? error, info;
  @override void dispose(){email.dispose();pass.dispose();name.dispose();province.dispose();municipality.dispose();super.dispose();}
  Future<void> go() async {
    setState(() { busy = true; error = null; info = null; });
    try {
      if(signup){
        if(!cuban) throw Exception('CubaRed es exclusiva para personas cubanas.');
        if(name.text.trim().isEmpty || province.text.trim().isEmpty) throw Exception('Completa tu nombre y provincia.');
        final r=await db.auth.signUp(email:email.text.trim(),password:pass.text,data:{'full_name':name.text.trim(),'province':province.text.trim(),'municipality':municipality.text.trim(),'cuban_declared':true});
        if(r.session==null) setState(()=>info='Confirma tu correo. Después tu solicitud quedará pendiente de aprobación.');
      } else { await db.auth.signInWithPassword(email:email.text.trim(),password:pass.text); }
    } catch(e){
      final message = e.toString();
      final networkFailure = message.contains('SocketFailed host lookup') || message.contains('Failed host lookup') || message.contains('No address associated with hostname');
      setState(()=>error = networkFailure
        ? 'No se pudo conectar con CubaRed. Comprueba tu conexión a Internet. Si usas VPN o DNS privado, prueba desactivarlo temporalmente y vuelve a intentarlo.'
        : message.replaceFirst('Exception: ',''));
    }
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext c)=>Scaffold(body:SafeArea(child:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(22),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:440),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const SizedBox(height:22),const Brand(size:72),const SizedBox(height:15),
    const Text('CubaRed',textAlign:TextAlign.center,style:TextStyle(color:navy,fontSize:32,fontWeight:FontWeight.w900)),
    const Text('La comunidad de los cubanos',textAlign:TextAlign.center,style:TextStyle(color:muted,fontSize:13)),const SizedBox(height:28),
    Text(signup?'Crear cuenta':'Bienvenido de vuelta',style:const TextStyle(color:navy,fontSize:21,fontWeight:FontWeight.w900)),
    if(signup)...[
      const SizedBox(height:12),TextField(controller:name,decoration:const InputDecoration(labelText:'Nombre y apellidos')),
      const SizedBox(height:10),TextField(controller:province,decoration:const InputDecoration(labelText:'Provincia')),
      const SizedBox(height:10),TextField(controller:municipality,decoration:const InputDecoration(labelText:'Municipio (opcional)')),
    ],
    const SizedBox(height:10),TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Correo electrónico')),
    const SizedBox(height:10),TextField(controller:pass,obscureText:hide,decoration:InputDecoration(labelText:'Contraseña',suffixIcon:IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility_outlined:Icons.visibility_off_outlined)))),
    if(signup) CheckboxListTile(value:cuban,onChanged:(v)=>setState(()=>cuban=v??false),contentPadding:EdgeInsets.zero,controlAffinity:ListTileControlAffinity.leading,title:const Text('Declaro que soy cubano/a y solicito acceso.',style:TextStyle(fontSize:12,color:navy))),
    if(error!=null) Text(error!,style:const TextStyle(color:Colors.red,fontSize:12)),
    if(info!=null) Text(info!,style:const TextStyle(color:blue,fontSize:12)),
    const SizedBox(height:14),FilledButton(onPressed:busy?null:go,style:FilledButton.styleFrom(backgroundColor:blue,minimumSize:const Size.fromHeight(50)),child:busy?const CircularProgressIndicator(color:Colors.white):Text(signup?'Crear cuenta':'Entrar')),
    TextButton(onPressed:()=>setState(() { signup = !signup; error = null; info = null; }),child:Text(signup?'Ya tengo cuenta':'Crear una cuenta')),
  ]))))));
}
class Brand extends StatelessWidget {
  final double size;
  const Brand({super.key, this.size = 48});
  @override
  Widget build(BuildContext c) => Container(
    width:size,height:size,
    decoration:BoxDecoration(
      gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF4AA7FF),Color(0xFF1769D2),Color(0xFF0C438F)]),
      borderRadius:BorderRadius.circular(size*.30),
      boxShadow:[BoxShadow(color:blue.withValues(alpha:.22),blurRadius:15,offset:const Offset(0,6))],
    ),
    child:CustomPaint(painter:_CaimanMarkPainter()),
  );
}
class _CaimanMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas,Size size){
    canvas.save();canvas.scale(size.width/100,size.height/100);
    final white=Paint()..color=Colors.white;
    final pale=Paint()..color=const Color(0xFFBFE0FF);
    final navyPaint=Paint()..color=const Color(0xFF104B9A);
    final head=Path()
      ..moveTo(13,38)..lineTo(20,31)..lineTo(24,17)..lineTo(34,29)
      ..lineTo(44,15)..lineTo(51,28)..lineTo(62,17)..lineTo(67,31)
      ..lineTo(81,34)..quadraticBezierTo(94,37,94,50)
      ..lineTo(94,66)..quadraticBezierTo(92,82,74,84)
      ..lineTo(23,84)..quadraticBezierTo(7,82,7,66)
      ..lineTo(7,53)..quadraticBezierTo(7,42,13,38)..close();
    canvas.drawPath(head,white);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(13,53,74,25),const Radius.circular(11)),pale);
    canvas.drawCircle(const Offset(34,47),7,navyPaint);
    canvas.drawCircle(const Offset(66,47),7,navyPaint);
    canvas.drawCircle(const Offset(32,44),2.2,white);
    canvas.drawCircle(const Offset(64,44),2.2,white);
    canvas.drawCircle(const Offset(28,63),2.5,navyPaint);
    canvas.drawCircle(const Offset(72,63),2.5,navyPaint);
    canvas.drawPath(Path()..moveTo(30,72)..quadraticBezierTo(50,80,70,72),
      Paint()..color=navyPaint.color..style=PaintingStyle.stroke..strokeWidth=3..strokeCap=StrokeCap.round);
    canvas.restore();
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false;
}
class MainShell extends StatefulWidget { final bool isAdmin; const MainShell({super.key,required this.isAdmin}); @override State<MainShell> createState()=>_MainShellState(); }
class _MainShellState extends State<MainShell> {
  int tab = 0;
  static const destinations = <(IconData, String)>[
    (Icons.home_rounded, 'Inicio'),
    (Icons.storefront_rounded, 'Negocios'),
    (Icons.forum_rounded, 'Social'),
    (Icons.store_mall_directory_rounded, 'Mercado'),
    (Icons.person_rounded, 'Cuenta'),
  ];

  @override
  Widget build(BuildContext c) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: IndexedStack(index: tab, children: [
        const FeedPage(), const BusinessesPage(), const ChatsPage(),
        const MarketPage(), AccountPage(isAdmin: widget.isAdmin),
      ]),
    ),
    bottomNavigationBar: Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: Color(0xFFE7EDF6))),
        boxShadow: [BoxShadow(color: const Color(0xFF16365F).withValues(alpha: .06),
          blurRadius: 18, offset: const Offset(0, -5))],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(height: 66, child: Row(
          children: List.generate(destinations.length, (i) {
            final selected = tab == i;
            final item = destinations[i];
            return Expanded(child: InkWell(
              onTap: () => setState(() => tab = i),
              borderRadius: BorderRadius.circular(16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFFEAF2FF) : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(item.$1, size: 21, color: selected ? blue : const Color(0xFF8795A8)),
                  const SizedBox(height: 3),
                  Text(item.$2, maxLines: 1, overflow: TextOverflow.clip,
                    style: TextStyle(fontSize: 9.5, height: 1.1,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected ? blue : const Color(0xFF7D899A))),
                ]),
              ),
            ));
          }),
        )),
      ),
    ),
  );
}
class Header extends StatelessWidget {
  final String title, sub;
  const Header(this.title, this.sub, {super.key});
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 17),
    child: Row(children: [
      const Brand(size: 45),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: navy, fontWeight: FontWeight.w900, fontSize: 21, letterSpacing: -.4)),
        const SizedBox(height: 2),
        Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: muted, fontSize: 11.5, fontWeight: FontWeight.w500)),
      ])),
      Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(20)),
        child: const Text('CUBA', style: TextStyle(color: blue, fontSize: 9,
          fontWeight: FontWeight.w900, letterSpacing: 1.1)),),
    ]),
  );
}
Widget card(Widget child) => Container(
  padding: const EdgeInsets.all(15),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(19),
    border: Border.all(color: const Color(0xFFE7EDF5)),
    boxShadow: [BoxShadow(color: const Color(0xFF16365F).withValues(alpha: .035),
      blurRadius: 14, offset: const Offset(0, 5))],
  ),
  child: child,
);
Widget empty(String title, String sub) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 42),
  child: Column(children: [
    Container(width: 68, height: 68,
      decoration: BoxDecoration(color: pale, borderRadius: BorderRadius.circular(23)),
      child: const Icon(Icons.inbox_rounded, color: blue, size: 31)),
    const SizedBox(height: 15),
    Text(title, textAlign: TextAlign.center,
      style: const TextStyle(color: navy, fontWeight: FontWeight.w900, fontSize: 16)),
    const SizedBox(height: 5),
    Text(sub, textAlign: TextAlign.center,
      style: const TextStyle(color: muted, fontSize: 12, height: 1.4)),
  ]),
);
Future<String?> textDialog(BuildContext c,String title,String label,{String initial=''}) async { final t=TextEditingController(text:initial); final r=await showDialog<String>(context:c,builder:(x)=>AlertDialog(title:Text(title),content:TextField(controller:t,decoration:InputDecoration(labelText:label),minLines:1,maxLines:4),actions:[TextButton(onPressed:()=>Navigator.pop(x),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(x,t.text.trim()),child:const Text('Guardar'))]));t.dispose();return r; }

class FeedPage extends StatefulWidget{const FeedPage({super.key});@override State<FeedPage> createState()=>_FeedPageState();}
class _FeedPageState extends State<FeedPage>{
 late Future<List<Map<String,dynamic>>> future;
 @override void initState(){super.initState();future=load();}
 Future<List<Map<String,dynamic>>> load()async{
  final posts=List<Map<String,dynamic>>.from(await db.from('cr_posts').select().order('created_at',ascending:false).limit(60));if(posts.isEmpty)return posts;
  final ids=posts.map((p)=>p['author_id']).whereType<String>().toSet().toList(),pids=posts.map((p)=>p['id']).whereType<String>().toList();
  final ps=ids.isEmpty?<Map<String,dynamic>>[]:List<Map<String,dynamic>>.from(await db.from('cr_profiles').select('user_id,full_name,province,avatar_url').inFilter('user_id',ids));
  List<Map<String,dynamic>> likes=[], comments=[];
  try{likes=List<Map<String,dynamic>>.from(await db.from('cr_post_likes').select('post_id,user_id').inFilter('post_id',pids));}catch(_){}
  try{comments=List<Map<String,dynamic>>.from(await db.from('cr_post_comments').select('post_id').inFilter('post_id',pids));}catch(_){}
  final byId={for(final x in ps)x['user_id']:x},uid=db.auth.currentUser!.id;
  for(final p in posts){p['profile']=byId[p['author_id']]??{};final ls=likes.where((x)=>x['post_id']==p['id']).toList();p['like_count']=ls.length;p['liked_by_me']=ls.any((x)=>x['user_id']==uid);p['comment_count']=comments.where((x)=>x['post_id']==p['id']).length;}
  return posts;
 }
 Future<void> refresh()async{if(mounted)setState(()=>future=load());}
 Future<void> toggleLike(Map<String,dynamic> p)async{final uid=db.auth.currentUser!.id,was=p['liked_by_me']==true;setState((){p['liked_by_me']=!was;p['like_count']=((p['like_count'] as num?)?.toInt()??0)+(was?-1:1);});try{if(was){await db.from('cr_post_likes').delete().eq('post_id',p['id']).eq('user_id',uid);}else{await db.from('cr_post_likes').insert({'post_id':p['id'],'user_id':uid});}}catch(e){if(mounted)setState((){p['liked_by_me']=was;p['like_count']=((p['like_count'] as num?)?.toInt()??0)+(was?1:-1);});if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('No se pudo dar Me gusta: '+e.toString())));}}
 Future<void> openComments(Map<String,dynamic> p)async{
  final ctl=TextEditingController();List<Map<String,dynamic>> rows=[];Map<String,Map<String,dynamic>> people={};bool sending=false;
  Future<void> loadComments()async{rows=List<Map<String,dynamic>>.from(await db.from('cr_post_comments').select().eq('post_id',p['id']).order('created_at'));final ids=rows.map((x)=>x['user_id']).whereType<String>().toSet().toList();final ps=ids.isEmpty?<Map<String,dynamic>>[]:List<Map<String,dynamic>>.from(await db.from('cr_profiles').select('user_id,full_name').inFilter('user_id',ids));people={for(final x in ps)x['user_id'].toString():x};}
  try{await loadComments();}catch(_){} if(!mounted){ctl.dispose();return;}
  await showModalBottomSheet<void>(context:context,isScrollControlled:true,backgroundColor:Colors.white,shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(22))),builder:(sc)=>StatefulBuilder(builder:(sc,setSheet)=>Padding(padding:EdgeInsets.only(bottom:MediaQuery.of(sc).viewInsets.bottom),child:SizedBox(height:MediaQuery.of(sc).size.height*.72,child:Column(children:[
   const Padding(padding:EdgeInsets.all(16),child:Text('Comentarios',style:TextStyle(color:navy,fontSize:18,fontWeight:FontWeight.w900))),const Divider(height:1),
   Expanded(child:rows.isEmpty?const Center(child:Text('Todavía no hay comentarios.',style:TextStyle(color:muted))):ListView.builder(padding:const EdgeInsets.all(14),itemCount:rows.length,itemBuilder:(c,i){final x=rows[i],name=people[x['user_id'].toString()]?['full_name']?.toString()??'Usuario CubaRed';return Padding(padding:const EdgeInsets.only(bottom:12),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[CircleAvatar(radius:17,backgroundColor:pale,child:Text(name[0].toUpperCase(),style:const TextStyle(color:blue))),const SizedBox(width:9),Expanded(child:Container(padding:const EdgeInsets.all(11),decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(13)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(name,style:const TextStyle(color:navy,fontWeight:FontWeight.w800)),Text(x['body'].toString(),style:const TextStyle(color:navy))])))]));})),
   SafeArea(top:false,child:Padding(padding:const EdgeInsets.all(10),child:Row(children:[Expanded(child:TextField(controller:ctl,minLines:1,maxLines:3,decoration:const InputDecoration(hintText:'Escribe un comentario...'))),IconButton(onPressed:sending?null:()async{final body=ctl.text.trim();if(body.isEmpty)return;setSheet(()=>sending=true);try{await db.from('cr_post_comments').insert({'post_id':p['id'],'user_id':db.auth.currentUser!.id,'body':body});ctl.clear();await loadComments();p['comment_count']=((p['comment_count'] as num?)?.toInt()??0)+1;setSheet(()=>sending=false);}catch(e){setSheet(()=>sending=false);if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('No se pudo comentar: '+e.toString())));}},icon:sending?const CircularProgressIndicator():const Icon(Icons.send,color:blue))])))
  ])))));ctl.dispose();
 }
 Future<void> sharePost(Map<String,dynamic> p)async{final pr=(p['profile'] as Map<String,dynamic>?)??{};final name=pr['full_name']?.toString()??'Usuario CubaRed';final body=p['body']?.toString()??'';final img=p['image_url']?.toString()??'';await Share.share(name+' en CubaRed\n'+body+(img.isEmpty?'':'\n'+img),subject:'Publicación de CubaRed');}
 Future<void> _deletePost(Map<String,dynamic> p)async{final yes=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(title:const Text('Eliminar publicación'),content:const Text('Esta publicación se eliminará permanentemente.'),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Eliminar'))]));if(yes!=true)return;try{final url=p['image_url']?.toString()??'';await db.from('cr_posts').delete().eq('id',p['id']).eq('author_id',db.auth.currentUser!.id);if(url.contains('/storage/v1/object/public/cubared-images/')){final path=Uri.decodeComponent(url.split('/storage/v1/object/public/cubared-images/').last);try{await db.storage.from('cubared-images').remove([path]);}catch(_){}}await refresh();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('No se pudo eliminar: '+e.toString())));}}
 Future<void> add() async {
    final body = TextEditingController();
    String? local;
    final ok = await showDialog<bool>(context: context, builder: (d) => StatefulBuilder(builder: (d, setLocal) => AlertDialog(
      title: const Text('Crear publicación'),
      content: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        const Text('Comparte algo con la comunidad', style: TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 12),
        TextField(controller: body, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: '¿Qué quieres compartir?', alignLabelWithHint: true)),
        const SizedBox(height: 12),
        if (local != null) ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(local!), height: 140, fit: BoxFit.contain)),
        OutlinedButton.icon(onPressed: () async { final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 90); if (x != null) setLocal(() => local = x.path); }, icon: const Icon(Icons.photo_library_outlined), label: Text(local == null ? 'Añadir foto' : 'Cambiar foto')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Publicar'))],
    )));
    if (ok == true) {
      final text = body.text.trim();
      if (text.isNotEmpty || local != null) {
        try { final url = local == null ? null : await uploadWebpImage(File(local!), 'posts'); await db.from('cr_posts').insert({'author_id': db.auth.currentUser!.id, 'body': text, 'image_url': url}); await refresh(); }
        catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo publicar: $e'))); }
      }
    }
    body.dispose();
  }
 @override Widget build(BuildContext c)=>CustomScrollView(slivers:[const SliverToBoxAdapter(child:Header('Inicio','Lo que comparte la comunidad cubana')),SliverToBoxAdapter(child:Padding(padding:const EdgeInsets.fromLTRB(12,0,12,10),child:InkWell(onTap:add,child:card(const Row(children:[Icon(Icons.edit_outlined,color:blue),SizedBox(width:10),Text('Comparte algo con la comunidad...',style:TextStyle(color:muted,fontSize:13))]))))),SliverToBoxAdapter(child:FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(c,s){if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());if(s.hasError)return Column(children:[empty('No se pudo cargar','Comprueba tu conexión.'),TextButton(onPressed:refresh,child:const Text('Reintentar'))]);final rows=s.data??[];if(rows.isEmpty)return empty('Todavía no hay publicaciones','Sé el primero en compartir.');return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:rows.map((p){final pr=(p['profile'] as Map<String,dynamic>?)??{};final img=p['image_url']?.toString()??'';final name=pr['full_name']?.toString().isNotEmpty==true?pr['full_name'].toString():'Usuario CubaRed';final liked=p['liked_by_me']==true;return Container(width:double.infinity,margin:const EdgeInsets.only(bottom:7),color:Colors.white,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 Padding(padding:const EdgeInsets.fromLTRB(13,12,8,8),child:Row(children:[InkWell(onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>PublicProfilePage(userId:p['author_id'].toString()))),child:CircleAvatar(radius:21,backgroundColor:pale,child:Text(name[0].toUpperCase(),style:const TextStyle(color:blue,fontWeight:FontWeight.w900)))),const SizedBox(width:10),Expanded(child:InkWell(onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>PublicProfilePage(userId:p['author_id'].toString()))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(name,style:const TextStyle(color:navy,fontWeight:FontWeight.w900,fontSize:13)),Text((pr['province']??'Cuba').toString()+' · '+_ago(p['created_at']),style:const TextStyle(color:muted,fontSize:10))]))),if(p['author_id']==db.auth.currentUser!.id)IconButton(onPressed:()=>_deletePost(p),icon:const Icon(Icons.more_horiz,color:muted))])),
 if((p['body']?.toString()??'').isNotEmpty)Padding(padding:const EdgeInsets.fromLTRB(13,0,13,10),child:Text(p['body'].toString(),style:const TextStyle(color:navy,height:1.4,fontSize:14))),
 if(img.isNotEmpty)GestureDetector(onTap:()=>showImageViewer(c,img),child:Container(width:MediaQuery.sizeOf(c).width,color:bg,constraints:const BoxConstraints(maxHeight:520),child:Image.network(img,width:MediaQuery.sizeOf(c).width,fit:BoxFit.fitWidth,errorBuilder:(_,__,___)=>const SizedBox(height:120,child:Center(child:Icon(Icons.broken_image_outlined,color:muted,size:32)))))),
 Padding(padding:const EdgeInsets.fromLTRB(13,8,13,3),child:Row(children:[const Icon(Icons.thumb_up,color:blue,size:15),const SizedBox(width:5),Text((p['like_count']??0).toString(),style:const TextStyle(color:muted,fontSize:11)),const Spacer(),Text((p['comment_count']??0).toString()+' comentarios',style:const TextStyle(color:muted,fontSize:11))])),
 const Divider(height:1,color:Color(0xFFE9EDF3)),Row(children:[Expanded(child:TextButton.icon(onPressed:()=>toggleLike(p),icon:Icon(liked?Icons.thumb_up:Icons.thumb_up_outlined,color:liked?blue:muted,size:18),label:Text('Me gusta',style:TextStyle(color:liked?blue:muted,fontSize:12)))),Expanded(child:TextButton.icon(onPressed:()=>openComments(p),icon:const Icon(Icons.mode_comment_outlined,color:muted,size:18),label:const Text('Comentar',style:TextStyle(color:muted,fontSize:12)))),Expanded(child:TextButton.icon(onPressed:()=>sharePost(p),icon:const Icon(Icons.share_outlined,color:muted,size:18),label:const Text('Compartir',style:TextStyle(color:muted,fontSize:12))))])
 ]));}).toList());}))]);}
String _ago(dynamic v){final d=DateTime.tryParse(v?.toString()??'')?.toLocal();if(d==null)return '';final n=DateTime.now().difference(d);if(n.inMinutes<1)return 'Ahora';if(n.inHours<1)return 'Hace '+n.inMinutes.toString()+' min';if(n.inDays<1)return 'Hace '+n.inHours.toString()+' h';return 'Hace '+n.inDays.toString()+' días';}

class BusinessesPage extends StatefulWidget {const BusinessesPage({super.key});@override State<BusinessesPage> createState()=>_BusinessesPageState();}
class _BusinessesPageState extends State<BusinessesPage> {
  late Future<List<Map<String, dynamic>>> future;
  @override
  void initState() { super.initState(); future = load(); }
  Future<List<Map<String, dynamic>>> load() async =>
      List<Map<String, dynamic>>.from(await db.from('cr_businesses').select().eq('status', 'active').order('name', ascending: true));

  Future<void> create() async {
    final existing=await db.from('cr_businesses').select('id').eq('owner_id',db.auth.currentUser!.id).maybeSingle();
    if(existing!=null){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Ya tienes una tienda. Puedes administrarla desde Negocios.')));return;}
    final name = TextEditingController(), desc = TextEditingController(), cat = TextEditingController(), phone=TextEditingController();
    String plan = 'basic';
    final ok = await showDialog<bool>(context: context, builder: (d) => StatefulBuilder(builder: (d, setLocal) => AlertDialog(
      title: const Text('Crear tu negocio'),
      content: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        const Text('Información del escaparate', style: TextStyle(color: blue, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Nombre del negocio', prefixIcon: Icon(Icons.storefront_outlined))),
        const SizedBox(height: 10),
        TextField(controller: cat, decoration: const InputDecoration(labelText: 'Categoría', prefixIcon: Icon(Icons.category_outlined))),
        const SizedBox(height: 10),
        TextField(controller: desc, minLines: 3, maxLines: 5, decoration: const InputDecoration(labelText: 'Descripción', alignLabelWithHint: true)),
        const SizedBox(height: 10),
        TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Número de contacto (opcional)', prefixIcon: Icon(Icons.phone_outlined))),
        const SizedBox(height: 14),
        const Text('Selecciona tu plan', style: TextStyle(color: blue, fontWeight: FontWeight.w800)),
        RadioListTile<String>(contentPadding: EdgeInsets.zero, value: 'basic', groupValue: plan, onChanged: (v) => setLocal(() => plan = v!), title: const Text('Básico · mensual')),
        RadioListTile<String>(contentPadding: EdgeInsets.zero, value: 'premium', groupValue: plan, onChanged: (v) => setLocal(() => plan = v!), title: const Text('Premium · mensual')),
        const Text('El plan se registra; el cobro automático aún no está conectado.', style: TextStyle(color: muted, fontSize: 11)),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Crear negocio'))],
    )));
    if (ok == true && name.text.trim().isNotEmpty) {
      try { await db.from('cr_businesses').insert({'owner_id': db.auth.currentUser!.id, 'name': name.text.trim(), 'category': cat.text.trim(), 'description': desc.text.trim(), 'contact_phone': phone.text.trim(), 'plan_id': plan}); if (mounted) setState(() => future = load()); }
      catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo crear el negocio: $e'))); }
    }
    name.dispose(); desc.dispose(); cat.dispose(); phone.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(slivers: [
      const SliverToBoxAdapter(child: Header('Negocios', 'Escaparates de emprendedores cubanos')),
      SliverToBoxAdapter(child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 0, 0, 13),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(18)),
          child: FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(context,snap){
            final owns=(snap.data??[]).any((b)=>b['owner_id']==db.auth.currentUser!.id);
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(owns?'Tu tienda en CubaRed':'Tu negocio merece su propio espacio.', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
              Text(owns?'Administra tu escaparate y sus productos.':'Elige Básico o Premium y muestra tus productos.', style: const TextStyle(color: Color(0xFFD9E7FC), fontSize: 12)),
              if(!owns) ...[const SizedBox(height: 10),FilledButton(onPressed: create, style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: blue), child: const Text('Crear negocio'))],
            ]);
          }),
        ),
      )),
      SliverToBoxAdapter(child: FutureBuilder<List<Map<String, dynamic>>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) return Column(children:[empty('Error al cargar negocios','Inténtalo de nuevo.'),TextButton(onPressed:()=>setState(()=>future=load()),child:const Text('Reintentar'))]);
          final rows = snapshot.data ?? [];
          if (rows.isEmpty) return empty('Aún no hay negocios', 'Los escaparates aparecerán aquí.');
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(children: rows.map((business) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BusinessPage(business: business))),
                  child: card(Row(children: [
                    const CircleAvatar(backgroundColor: pale, child: Icon(Icons.storefront, color: blue)),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(business['name'].toString(), style: const TextStyle(color: navy, fontWeight: FontWeight.w900)),
                      Text(business['category']?.toString() ?? '', style: const TextStyle(color: muted, fontSize: 11)),
                      Text(business['plan_id'] == 'premium' ? 'Premium' : 'Básico', style: const TextStyle(color: blue, fontSize: 10, fontWeight: FontWeight.w800)),
                    ])),
                    const Icon(Icons.chevron_right, color: muted),
                  ])),
                ),
              );
            }).toList()),
          );
        },
      )),
    ]);
  }
}
class BusinessPage extends StatefulWidget {
  final Map<String,dynamic> business;
  const BusinessPage({super.key,required this.business});
  @override State<BusinessPage> createState()=>_BusinessPageState();
}
class _BusinessPageState extends State<BusinessPage>{
  late Future<List<Map<String,dynamic>>> future;
  @override void initState(){super.initState();future=load();}
  Future<List<Map<String,dynamic>>> load()async=>List<Map<String,dynamic>>.from(await db.from('cr_business_products').select().eq('business_id',widget.business['id']).order('created_at',ascending:false));
  Future<void> editStore()async{
    final name=TextEditingController(text:widget.business['name']?.toString()??'');
    final desc=TextEditingController(text:widget.business['description']?.toString()??'');
    final phone=TextEditingController(text:widget.business['contact_phone']?.toString()??'');
    final category=TextEditingController(text:widget.business['category']?.toString()??'');
    final province=TextEditingController(text:widget.business['province']?.toString()??'');
    final municipality=TextEditingController(text:widget.business['municipality']?.toString()??'');
    String? logoLocal,coverLocal;
    final ok=await showDialog<bool>(context:context,builder:(d)=>StatefulBuilder(builder:(d,setLocal)=>AlertDialog(
      title:const Text('Editar tienda'),
      content:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:name,decoration:const InputDecoration(labelText:'Nombre de la tienda',prefixIcon:Icon(Icons.storefront_outlined))),
        const SizedBox(height:9),TextField(controller:category,decoration:const InputDecoration(labelText:'Categoría',prefixIcon:Icon(Icons.category_outlined))),
        const SizedBox(height:9),TextField(controller:desc,minLines:2,maxLines:4,decoration:const InputDecoration(labelText:'Descripción')),
        const SizedBox(height:9),TextField(controller:phone,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'WhatsApp')),
        const SizedBox(height:9),TextField(controller:province,decoration:const InputDecoration(labelText:'Provincia')),
        const SizedBox(height:9),TextField(controller:municipality,decoration:const InputDecoration(labelText:'Municipio')),
        const SizedBox(height:14),const Text('Foto principal de la tienda',style:TextStyle(color:navy,fontWeight:FontWeight.w800)),
        const SizedBox(height:6),
        if(logoLocal!=null)ClipRRect(borderRadius:BorderRadius.circular(15),child:Image.file(File(logoLocal!),width:88,height:88,fit:BoxFit.cover))
        else if((widget.business['logo_url']??'').toString().isNotEmpty)ClipRRect(borderRadius:BorderRadius.circular(15),child:Image.network(widget.business['logo_url'].toString(),width:88,height:88,fit:BoxFit.cover)),
        OutlinedButton.icon(onPressed:()async{final x=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:88);if(x!=null)setLocal(()=>logoLocal=x.path);},icon:const Icon(Icons.photo_camera_outlined),label:const Text('Cambiar foto principal')),
        const SizedBox(height:12),const Text('Imagen de portada',style:TextStyle(color:navy,fontWeight:FontWeight.w800)),
        const SizedBox(height:6),
        if(coverLocal!=null)ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.file(File(coverLocal!),width:double.infinity,height:85,fit:BoxFit.contain))
        else if((widget.business['cover_url']??'').toString().isNotEmpty)ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.network(widget.business['cover_url'].toString(),width:double.infinity,height:85,fit:BoxFit.contain)),
        OutlinedButton.icon(onPressed:()async{final x=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:88);if(x!=null)setLocal(()=>coverLocal=x.path);},icon:const Icon(Icons.panorama_outlined),label:const Text('Cambiar portada')),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Guardar cambios'))],
    )));
    if(ok==true){
      try{
        String? logo=widget.business['logo_url']?.toString(),cover=widget.business['cover_url']?.toString();
        if(logoLocal!=null)logo=await uploadWebpImage(File(logoLocal!),'store-logos');
        if(coverLocal!=null)cover=await uploadWebpImage(File(coverLocal!),'store-covers');
        final values={'name':name.text.trim(),'category':category.text.trim(),'description':desc.text.trim(),'contact_phone':phone.text.trim(),'province':province.text.trim(),'municipality':municipality.text.trim(),'logo_url':logo,'cover_url':cover};
        await db.from('cr_businesses').update(values).eq('id',widget.business['id']).eq('owner_id',db.auth.currentUser!.id);
        widget.business.addAll(values);
        if(mounted)setState(()=>future=load());
        if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Tienda actualizada.')));
      }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('No se pudieron guardar los cambios: $e')));}
    }
    name.dispose();desc.dispose();phone.dispose();category.dispose();province.dispose();municipality.dispose();
  }
  Future<void> deleteBusinessProduct(Map<String,dynamic> product)async{
    final yes=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(title:const Text('Eliminar producto'),content:const Text('El producto se eliminará permanentemente de la tienda.'),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Eliminar'))]));
    if(yes!=true)return;
    try{
      final url=product['image_url']?.toString()??'';
      await db.from('cr_business_products').delete().eq('id',product['id']).eq('owner_id',db.auth.currentUser!.id);
      if(url.contains('/storage/v1/object/public/cubared-images/')){final path=Uri.decodeComponent(url.split('/storage/v1/object/public/cubared-images/').last);await db.storage.from('cubared-images').remove([path]);}
      if(mounted)setState(()=>future=load());
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('No se pudo eliminar: $e')));}
  }
  Future<void> add()async{
    final n=TextEditingController(),p=TextEditingController(),description=TextEditingController(),categoryCtl=TextEditingController(text:'General');
    String? local;
    final ok=await showDialog<bool>(context:context,builder:(d)=>StatefulBuilder(builder:(d,setLocal)=>AlertDialog(
      title:const Text('Añadir producto'),
      content:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:n,decoration:const InputDecoration(labelText:'Nombre del producto',prefixIcon:Icon(Icons.inventory_2_outlined))),
        const SizedBox(height:10),TextField(controller:p,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Precio en CUP',prefixIcon:Icon(Icons.payments_outlined))),
        const SizedBox(height:10),TextField(controller:description,minLines:2,maxLines:4,decoration:const InputDecoration(labelText:'Descripción')),
        const SizedBox(height:10),TextField(controller:categoryCtl,decoration:const InputDecoration(labelText:'Categoría')),
        const SizedBox(height:10),if(local!=null)ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.file(File(local!),height:130,fit:BoxFit.contain)),
        OutlinedButton.icon(onPressed:()async{final x=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:90);if(x!=null)setLocal(()=>local=x.path);},icon:const Icon(Icons.photo_outlined),label:Text(local==null?'Añadir foto':'Cambiar foto')),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Guardar producto'))],
    )));
    if(ok==true&&n.text.trim().isNotEmpty){
      try{final imageUrl=local==null?null:await uploadWebpImage(File(local!),'business-products');await db.from('cr_business_products').insert({'business_id':widget.business['id'],'owner_id':db.auth.currentUser!.id,'name':n.text.trim(),'description':description.text.trim(),'category':categoryCtl.text.trim().isEmpty?'General':categoryCtl.text.trim(),'price':double.tryParse(p.text.trim().replaceAll(',','.'))??0,'image_url':imageUrl});if(mounted)setState(()=>future=load());}
      catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('No se pudo guardar: $e')));}
    }
    n.dispose();p.dispose();description.dispose();categoryCtl.dispose();
  }
  Widget productCard(Map<String,dynamic> product){
    final mine=product['owner_id']==db.auth.currentUser!.id;
    final image=(product['image_url']??'').toString();
    return Container(
      decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16),border:Border.all(color:const Color(0xFFE7EDF5))),
      clipBehavior:Clip.antiAlias,
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Expanded(child:GestureDetector(
          onTap:image.isEmpty?null:()=>showImageViewer(context,image),
          child:Container(width:double.infinity,color:pale,child:image.isEmpty
            ?const Center(child:Icon(Icons.inventory_2_outlined,color:blue,size:38))
            :Image.network(image,width:double.infinity,height:double.infinity,fit:BoxFit.cover,
              errorBuilder:(_,__,___)=>const Center(child:Icon(Icons.broken_image_outlined,color:muted,size:30)))),
        )),
        Padding(padding:const EdgeInsets.fromLTRB(11,9,11,10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(product['name'].toString(),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:navy,fontWeight:FontWeight.w900,fontSize:13)),
          const SizedBox(height:3),
          Text('${product['price']} CUP',style:const TextStyle(color:blue,fontWeight:FontWeight.w900,fontSize:13)),
          if(mine)Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:()=>deleteBusinessProduct(product),icon:const Icon(Icons.delete_outline,size:15),label:const Text('Eliminar',style:TextStyle(fontSize:10)))),
          SizedBox(width:double.infinity,height:35,child:FilledButton(onPressed:mine?null:()=>openPrivateChat(context,product['owner_id'].toString(),widget.business['name'].toString()),child:const Text('Comprar',style:TextStyle(fontSize:11,fontWeight:FontWeight.w800)))),
        ])),
      ]),
    );
  }
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(widget.business['name'].toString())),
    floatingActionButton:widget.business['owner_id']==db.auth.currentUser!.id?FloatingActionButton(onPressed:add,backgroundColor:blue,child:const Icon(Icons.add,color:Colors.white)):null,
    body:CustomScrollView(slivers:[
      SliverToBoxAdapter(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Container(
          height:178,width:double.infinity,color:pale,
          child:(widget.business['cover_url']??'').toString().isNotEmpty
            ?Image.network(widget.business['cover_url'].toString(),width:double.infinity,height:178,fit:BoxFit.contain,
              errorBuilder:(_,__,___)=>const Center(child:Icon(Icons.panorama_outlined,color:blue,size:38)))
            :const Center(child:Icon(Icons.storefront_rounded,color:blue,size:42)),
        ),
        Transform.translate(offset:const Offset(0,-25),child:Padding(
          padding:const EdgeInsets.fromLTRB(14,0,14,0),
          child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Container(padding:const EdgeInsets.all(3),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(18),boxShadow:[BoxShadow(color:navy.withValues(alpha:.13),blurRadius:12,offset:const Offset(0,3))]),child:ClipRRect(borderRadius:BorderRadius.circular(15),child:SizedBox(width:82,height:82,child:(widget.business['logo_url']??'').toString().isNotEmpty?Image.network(widget.business['logo_url'].toString(),fit:BoxFit.cover,errorBuilder:(_,__,___)=>const Icon(Icons.storefront,color:blue,size:34)):Container(color:pale,child:const Icon(Icons.storefront,color:blue,size:34))))),
            const SizedBox(width:11),
            Expanded(child:Padding(padding:const EdgeInsets.only(top:27),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(widget.business['name'].toString(),maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:navy,fontSize:18,fontWeight:FontWeight.w900)),
              if((widget.business['category']??'').toString().isNotEmpty)Text(widget.business['category'].toString(),style:const TextStyle(color:blue,fontWeight:FontWeight.w800,fontSize:11)),
              if((widget.business['description']??'').toString().isNotEmpty)Text(widget.business['description'].toString(),maxLines:3,overflow:TextOverflow.ellipsis,style:const TextStyle(color:muted,fontSize:11,height:1.3)),
            ]))),
            if(widget.business['owner_id']==db.auth.currentUser!.id)Padding(padding:const EdgeInsets.only(top:23),child:IconButton(onPressed:editStore,tooltip:'Editar tienda',icon:const Icon(Icons.edit_outlined,color:blue))),
          ]),
        )),
        Padding(padding:const EdgeInsets.fromLTRB(16,0,16,14),child:Wrap(spacing:9,runSpacing:8,children:[
          if((widget.business['contact_phone']??'').toString().isNotEmpty)FilledButton.icon(onPressed:()=>_openBusinessWhatsApp(widget.business['contact_phone'].toString()),icon:const Icon(Icons.chat,color:Colors.white),label:const Text('WhatsApp')),
          if(widget.business['owner_id']!=db.auth.currentUser!.id)OutlinedButton.icon(onPressed:()=>openPrivateChat(context,widget.business['owner_id'].toString(),widget.business['name'].toString()),icon:const Icon(Icons.chat_bubble_outline,color:blue),label:const Text('Chat con la tienda')),
        ])),
      ])),
      SliverToBoxAdapter(child:Padding(padding:const EdgeInsets.fromLTRB(16,2,16,10),child:Row(children:[const Expanded(child:Text('Productos',style:TextStyle(color:navy,fontSize:18,fontWeight:FontWeight.w900))),Text('Catálogo de la tienda',style:TextStyle(color:muted,fontSize:10))]))),
      FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(context,snapshot){
        if(snapshot.connectionState==ConnectionState.waiting)return const SliverToBoxAdapter(child:Padding(padding:EdgeInsets.all(25),child:Center(child:CircularProgressIndicator())));
        if(snapshot.hasError)return SliverToBoxAdapter(child:empty('No se pudieron cargar los productos','Inténtalo de nuevo.'));
        final rows=snapshot.data??[];
        if(rows.isEmpty)return SliverToBoxAdapter(child:empty('Este negocio no tiene productos','Aquí solo aparecerán productos de este negocio.'));
        return SliverPadding(padding:const EdgeInsets.fromLTRB(12,0,12,18),sliver:SliverGrid(
          gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,crossAxisSpacing:9,mainAxisSpacing:10,childAspectRatio:.57),
          delegate:SliverChildBuilderDelegate((context,index)=>productCard(rows[index]),childCount:rows.length)));
      }),
      SliverToBoxAdapter(child:Padding(padding:const EdgeInsets.fromLTRB(16,6,16,8),child:const Text('Reseñas',style:TextStyle(color:navy,fontSize:18,fontWeight:FontWeight.w900)))),
      SliverToBoxAdapter(child:BusinessReviews(businessId:widget.business['id'].toString(),ownerId:widget.business['owner_id'].toString())),
      const SliverToBoxAdapter(child:SizedBox(height:80)),
    ]),
  );
}
Future<void> _openBusinessWhatsApp(String phone)async{final digits=phone.replaceAll(RegExp(r'[^0-9]'),'');if(digits.isNotEmpty)await launchUrl(Uri.parse('https://wa.me/$digits'),mode:LaunchMode.externalApplication);}
class BusinessReviews extends StatefulWidget{
  final String businessId,ownerId;
  const BusinessReviews({super.key,required this.businessId,required this.ownerId});
  @override State<BusinessReviews> createState()=>_BusinessReviewsState();
}
class _BusinessReviewsState extends State<BusinessReviews>{
  late Future<List<Map<String,dynamic>>> future;
  int rating=5;final body=TextEditingController();bool sending=false;
  @override void initState(){super.initState();future=load();}
  @override void dispose(){body.dispose();super.dispose();}
  Future<List<Map<String,dynamic>>> load()async=>List<Map<String,dynamic>>.from(await db.from('cr_business_reviews').select('id,reviewer_id,rating,body,created_at').eq('business_id',widget.businessId).order('created_at',ascending:false));
  Future<void> submit()async{
    setState(()=>sending=true);
    try{await db.from('cr_business_reviews').upsert({'business_id':widget.businessId,'reviewer_id':db.auth.currentUser!.id,'rating':rating,'body':body.text.trim()},onConflict:'business_id,reviewer_id');body.clear();if(mounted)setState(()=>future=load());if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Tu reseña fue publicada.')));}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('No se pudo publicar la reseña: $e')));}
    finally{if(mounted)setState(()=>sending=false);}
  }
  @override Widget build(BuildContext context)=>FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(context,s){
    final rows=s.data??[];
    final avg=rows.isEmpty?0.0:rows.fold<int>(0,(v,r)=>v+(r['rating'] as num).toInt())/rows.length;
    final own=rows.any((r)=>r['reviewer_id']==db.auth.currentUser!.id);
    final counts=List<int>.generate(5,(i)=>rows.where((r)=>(r['rating'] as num).toInt()==5-i).length);
    return Padding(padding:const EdgeInsets.fromLTRB(14,0,14,16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
          Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(avg.toStringAsFixed(1),style:const TextStyle(color:navy,fontSize:38,fontWeight:FontWeight.w900,height:1)),Row(children:List.generate(5,(i)=>Icon(i<avg.round()?Icons.star_rounded:Icons.star_outline_rounded,color:const Color(0xFFFFB323),size:17))),Text('${rows.length} opiniones',style:const TextStyle(color:muted,fontSize:10))]),
          const SizedBox(width:18),Expanded(child:Column(children:List.generate(5,(i)=>Padding(padding:const EdgeInsets.symmetric(vertical:2),child:Row(children:[SizedBox(width:10,child:Text('${5-i}',style:const TextStyle(color:muted,fontSize:9))),const Icon(Icons.star_rounded,color:Color(0xFFFFB323),size:12),const SizedBox(width:5),Expanded(child:ClipRRect(borderRadius:BorderRadius.circular(6),child:LinearProgressIndicator(value:rows.isEmpty?0:counts[i]/rows.length,minHeight:7,backgroundColor:const Color(0xFFE8EEF7),valueColor:const AlwaysStoppedAnimation<Color>(blue)))),const SizedBox(width:6),SizedBox(width:17,child:Text(counts[i].toString(),textAlign:TextAlign.end,style:const TextStyle(color:muted,fontSize:9)))]))))),
        ]),
        if(widget.ownerId!=db.auth.currentUser!.id&&!own)...[
          const Divider(height:22),const Text('Califica esta tienda',style:TextStyle(color:navy,fontWeight:FontWeight.w800,fontSize:13)),
          Row(children:List.generate(5,(i)=>IconButton(onPressed:()=>setState(()=>rating=i+1),visualDensity:VisualDensity.compact,padding:const EdgeInsets.symmetric(horizontal:3),icon:Icon(i<rating?Icons.star_rounded:Icons.star_outline_rounded,color:const Color(0xFFFFB323),size:29)))),
          TextField(controller:body,minLines:2,maxLines:4,decoration:const InputDecoration(hintText:'Cuenta cómo fue tu experiencia',filled:true,fillColor:bg,border:OutlineInputBorder(borderSide:BorderSide.none))),
          const SizedBox(height:9),SizedBox(width:double.infinity,child:FilledButton(onPressed:sending?null:submit,child:Text(sending?'Publicando…':'Enviar reseña'))),
        ],
      ])),
      if(s.connectionState==ConnectionState.waiting)const Padding(padding:EdgeInsets.all(16),child:Center(child:CircularProgressIndicator())),
      if(rows.isEmpty&&s.connectionState==ConnectionState.done)Padding(padding:const EdgeInsets.only(top:12),child:card(const Text('Todavía no hay reseñas. Sé el primero en valorar esta tienda.',style:TextStyle(color:muted,fontSize:12)))),
      ...rows.take(20).map((r)=>Padding(padding:const EdgeInsets.only(top:8),child:card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const CircleAvatar(radius:17,backgroundColor:pale,child:Icon(Icons.person_outline,color:blue,size:19)),const SizedBox(width:9),const Expanded(child:Text('Cliente de CubaRed',style:TextStyle(color:navy,fontWeight:FontWeight.w800,fontSize:12))),Text(_ago(r['created_at']),style:const TextStyle(color:muted,fontSize:10))]),
        const SizedBox(height:7),Row(children:List.generate(5,(i)=>Icon(i<(r['rating'] as num).toInt()?Icons.star_rounded:Icons.star_outline_rounded,color:const Color(0xFFFFB323),size:16))),
        if((r['body']??'').toString().trim().isNotEmpty)Padding(padding:const EdgeInsets.only(top:6),child:Text(r['body'].toString(),style:const TextStyle(color:navy,fontSize:12,height:1.4))),
      ])))),
    ]));
  });
}
class MarketPage extends StatefulWidget { const MarketPage({super.key}); @override State<MarketPage> createState() => _MarketPageState(); }
class _MarketPageState extends State<MarketPage> {
  late Future<List<Map<String,dynamic>>> future;
  String category='Todas';
  @override void initState(){super.initState();future=load();}
  Future<List<Map<String,dynamic>>> load() async => List<Map<String,dynamic>>.from(await db.from('cr_business_products')
    .select('*, cr_businesses!inner(id,name,category,cover_url,contact_phone,status)')
    .eq('cr_businesses.status','active').order('created_at',ascending:false));
  @override Widget build(BuildContext context)=>FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(context,snapshot){
    if(snapshot.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());
    if(snapshot.hasError)return Column(children:[empty('No se pudo cargar Mercado','Inténtalo de nuevo.'),TextButton(onPressed:()=>setState(()=>future=load()),child:const Text('Reintentar'))]);
    final rows=snapshot.data??[];
    final cats=<String>{'Todas',...rows.map((p)=>(p['category']??(p['cr_businesses']?['category']??'General')).toString())}.toList();
    final filtered=category=='Todas'?rows:rows.where((p)=>(p['category']??(p['cr_businesses']?['category']??'General')).toString()==category).toList();
    return CustomScrollView(slivers:[
      const SliverToBoxAdapter(child:Header('Mercado','Productos disponibles en las tiendas')),
      SliverToBoxAdapter(child:SizedBox(height:48,child:ListView.separated(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:10),itemCount:cats.length,separatorBuilder:(_,__)=>const SizedBox(width:7),itemBuilder:(c,i)=>ChoiceChip(label:Text(cats[i]),selected:category==cats[i],onSelected:(_)=>setState(()=>category=cats[i]),selectedColor:pale,labelStyle:TextStyle(color:category==cats[i]?blue:navy,fontWeight:FontWeight.w700))))),
      if(filtered.isEmpty)SliverToBoxAdapter(child:empty('No hay productos en esta categoría','Los productos publicados por las tiendas aparecerán aquí.')),
      SliverPadding(padding:const EdgeInsets.fromLTRB(0,8,0,18),sliver:SliverGrid(
        delegate:SliverChildBuilderDelegate((context,index){
          final p=filtered[index],store=(p['cr_businesses'] as Map<String,dynamic>?)??{},owner=p['owner_id'].toString(),img=p['image_url']?.toString()??'';
          return Container(decoration:BoxDecoration(color:Colors.white,border:Border.all(color:const Color(0xFFE7EDF5))),clipBehavior:Clip.antiAlias,
            child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Expanded(child:GestureDetector(onTap:img.isEmpty?null:()=>showImageViewer(context,img),child:Container(width:double.infinity,color:pale,child:img.isEmpty?const Center(child:Icon(Icons.inventory_2_outlined,color:blue,size:34)):Image.network(img,width:double.infinity,height:double.infinity,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const Center(child:Icon(Icons.broken_image_outlined,color:muted)))))),
              Padding(padding:const EdgeInsets.fromLTRB(11,9,11,10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(p['name'].toString(),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:navy,fontWeight:FontWeight.w900,fontSize:13)),
                const SizedBox(height:3),Text('${p['price']??0} CUP',style:const TextStyle(color:blue,fontWeight:FontWeight.w900,fontSize:13)),
                SizedBox(width:double.infinity,height:35,child:FilledButton(onPressed:owner==db.auth.currentUser!.id?null:()=>openPrivateChat(context,owner,store['name']?.toString()??'Tienda'),child:const Text('Comprar',style:TextStyle(fontSize:11,fontWeight:FontWeight.w800)))),
              ])),
            ]));
        },childCount:filtered.length),
        gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,crossAxisSpacing:1,mainAxisSpacing:1,childAspectRatio:.67))),
    ]);
  });
}
class ChatsPage extends StatefulWidget { const ChatsPage({super.key}); @override State<ChatsPage> createState() => _ChatsPageState(); }
class _ChatsPageState extends State<ChatsPage> {
  int section = 0;
  late Future<List<Map<String,dynamic>>> chatsFuture;
  late Future<Map<String,List<Map<String,dynamic>>>> friendsFuture;
  @override void initState() { super.initState(); chatsFuture = loadChats(); friendsFuture = loadFriends(); }
  Future<List<Map<String,dynamic>>> loadChats() async {
    final uid = db.auth.currentUser!.id;
    final members = List<Map<String,dynamic>>.from(await db.from('cr_conversation_members').select('conversation_id').eq('user_id',uid));
    final ids = members.map((e)=>e['conversation_id']).toList();
    if (ids.isEmpty) return [];
    return List<Map<String,dynamic>>.from(await db.from('cr_conversations').select('id,created_at,cr_messages(body,created_at)').inFilter('id',ids).order('created_at',ascending:false));
  }
  Future<Map<String,List<Map<String,dynamic>>>> loadFriends() async {
    final uid = db.auth.currentUser!.id;
    final requests = List<Map<String,dynamic>>.from(await db.from('cr_friend_requests').select('id,sender_id,receiver_id,status,created_at').or('sender_id.eq.$uid,receiver_id.eq.$uid').order('created_at',ascending:false));
    final people = List<Map<String,dynamic>>.from(await db.from('cr_profiles').select('user_id,full_name,province,avatar_url').neq('user_id',uid).eq('eligibility_status','approved').limit(100));
    return {'requests':requests,'people':people};
  }
  Future<void> refreshAll() async { setState(() { chatsFuture=loadChats(); friendsFuture=loadFriends(); }); }
  Future<void> startChat(Map<String,dynamic> person) async {
    final uid=db.auth.currentUser!.id;
    final conv=await db.from('cr_conversations').insert({'created_by':uid}).select('id').single();
    await db.from('cr_conversation_members').insert([{'conversation_id':conv['id'],'user_id':uid},{'conversation_id':conv['id'],'user_id':person['user_id']}]);
    if(!mounted)return;
    await Navigator.push(context,MaterialPageRoute(builder:(_)=>ChatPage(id:conv['id'],title:person['full_name']?.toString()??'Chat')));
    refreshAll();
  }
  Future<void> sendRequest(String userId) async {
    try {
      await db.from('cr_friend_requests').insert({'sender_id':db.auth.currentUser!.id,'receiver_id':userId});
      refreshAll();
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Solicitud enviada')));
    } catch (_) { if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Ya existe una solicitud o ya son amigos.'))); }
  }
  Future<void> answerRequest(Map<String,dynamic> request,bool accept) async {
    await db.from('cr_friend_requests').update({'status':accept?'accepted':'declined'}).eq('id',request['id']).eq('receiver_id',db.auth.currentUser!.id);
    refreshAll();
  }
  @override Widget build(BuildContext context) => CustomScrollView(slivers:[
    const SliverToBoxAdapter(child:Header('Social','Conecta y conversa con la comunidad')),
    SliverToBoxAdapter(child:Padding(padding:const EdgeInsets.fromLTRB(12,0,12,12),child:Container(padding:const EdgeInsets.all(4),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(15),border:Border.all(color:const Color(0xFFE5ECF5))),child:Row(children:[
      Expanded(child:FilledButton(onPressed:()=>setState(()=>section=0),style:FilledButton.styleFrom(backgroundColor:section==0?blue:Colors.white,foregroundColor:section==0?Colors.white:navy),child:const Text('Chats'))),
      const SizedBox(width:5),
      Expanded(child:FilledButton(onPressed:()=>setState(()=>section=1),style:FilledButton.styleFrom(backgroundColor:section==1?blue:Colors.white,foregroundColor:section==1?Colors.white:navy),child:const Text('Amigos'))),
    ])))),
    if(section==0) SliverToBoxAdapter(child:Padding(padding:const EdgeInsets.fromLTRB(12,0,12,12),child:FilledButton.icon(onPressed:()async{
      final data=await loadFriends();
      final uid=db.auth.currentUser!.id;
      final ids=data['requests']!.where((r)=>r['status']=='accepted')
        .map((r)=>r['sender_id']==uid?r['receiver_id'].toString():r['sender_id'].toString()).toSet();
      final people=data['people']!.where((p)=>ids.contains(p['user_id'].toString())).toList();
      if(!context.mounted)return;
      final person=await showModalBottomSheet<Map<String,dynamic>>(context:context,builder:(x){
        if(people.isEmpty)return const SizedBox(height:180,child:Center(child:Text('Agrega amigos en Social para iniciar un chat.')));
        return ListView(children:[
          const ListTile(title:Text('Nuevo chat · Amigos',style:TextStyle(fontWeight:FontWeight.w900))),
          ...people.map((p)=>ListTile(
            leading:const CircleAvatar(backgroundColor:pale,child:Icon(Icons.person,color:blue)),
            title:Text(p['full_name']?.toString()??'Usuario'),
            subtitle:Text(p['province']?.toString()??''),
            onTap:()=>Navigator.pop(x,p),
          )),
        ]);
      });
      if(person!=null)await startChat(person);
    },icon:const Icon(Icons.edit_square),label:const Text('Nuevo chat')))),
    if(section==0) SliverToBoxAdapter(child:FutureBuilder<List<Map<String,dynamic>>>(future:chatsFuture,builder:(c,s){
      if(s.connectionState==ConnectionState.waiting)return const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator()));
      if(s.hasError)return empty('No se pudieron cargar los chats','Desliza para volver a intentar.');
      final rows=s.data??[];
      if(rows.isEmpty)return empty('Tu bandeja está vacía','Inicia una conversación con alguien de CubaRed.');
      return Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Column(children:rows.map((r){
        final msgs=List<Map<String,dynamic>>.from(r['cr_messages']??[]);
        final last=msgs.isEmpty?'Nueva conversación':msgs.last['body'].toString();
        return Padding(padding:const EdgeInsets.only(bottom:9),child:InkWell(onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>ChatPage(id:r['id'],title:'Conversación'))),child:card(Row(children:[const CircleAvatar(backgroundColor:pale,child:Icon(Icons.forum,color:blue)),const SizedBox(width:10),Expanded(child:Text(last,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:navy))),const Icon(Icons.chevron_right,color:muted)]))));
      }).toList()));
    })),
    if(section==1) SliverToBoxAdapter(child:FutureBuilder<Map<String,List<Map<String,dynamic>>>>(future:friendsFuture,builder:(c,s){
      if(s.connectionState==ConnectionState.waiting)return const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator()));
      if(s.hasError)return empty('No se pudo cargar Amigos','Inténtalo de nuevo.');
      final data=s.data??{'requests':<Map<String,dynamic>>[],'people':<Map<String,dynamic>>[]};
      final requests=data['requests']??[];
      final people=data['people']??[];
      final uid=db.auth.currentUser!.id;
      final incoming=requests.where((r)=>r['receiver_id']==uid&&r['status']=='pending').toList();
      final outgoing=requests.where((r)=>r['sender_id']==uid&&r['status']=='pending').toList();
      final accepted=requests.where((r)=>r['status']=='accepted').toList();
      final known=<String>{...accepted.map((r)=>r['sender_id']==uid?r['receiver_id'].toString():r['sender_id'].toString())};
      return Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        if(incoming.isNotEmpty) ...[
          const Padding(padding:EdgeInsets.fromLTRB(4,4,4,8),child:Text('Solicitudes recibidas',style:TextStyle(color:navy,fontWeight:FontWeight.w900,fontSize:15))),
          ...incoming.map((r){final p=people.where((x)=>x['user_id']==r['sender_id']).firstOrNull;final name=p?['full_name']?.toString()??'Usuario CubaRed';return Padding(padding:const EdgeInsets.only(bottom:8),child:card(Row(children:[const CircleAvatar(backgroundColor:pale,child:Icon(Icons.person_add_alt_1,color:blue)),const SizedBox(width:9),Expanded(child:Text(name,style:const TextStyle(color:navy,fontWeight:FontWeight.w800))),IconButton(onPressed:()=>answerRequest(r,false),icon:const Icon(Icons.close,color:muted)),IconButton(onPressed:()=>answerRequest(r,true),icon:const Icon(Icons.check_circle,color:blue))])));}),
        ],
        if(outgoing.isNotEmpty) ...[
          const Padding(padding:EdgeInsets.fromLTRB(4,12,4,8),child:Text('Solicitudes enviadas',style:TextStyle(color:navy,fontWeight:FontWeight.w900,fontSize:15))),
          ...outgoing.map((r)=>ListTile(leading:const Icon(Icons.schedule,color:muted),title:Text(people.where((p)=>p['user_id']==r['receiver_id']).firstOrNull?['full_name']?.toString()??'Usuario'),subtitle:const Text('Pendiente de respuesta'))),
        ],
        if(accepted.isNotEmpty) ...[
          const Padding(padding:EdgeInsets.fromLTRB(4,12,4,8),child:Text('Tus amigos',style:TextStyle(color:navy,fontWeight:FontWeight.w900,fontSize:15))),
          ...accepted.map((r){final id=r['sender_id']==uid?r['receiver_id'].toString():r['sender_id'].toString();final p=people.where((x)=>x['user_id']==id).firstOrNull;return ListTile(leading:const CircleAvatar(backgroundColor:pale,child:Icon(Icons.people,color:blue)),title:Text(p?['full_name']?.toString()??'Amigo'),trailing:IconButton(onPressed:()=>startChat(p??{'user_id':id,'full_name':'Amigo'}),icon:const Icon(Icons.chat_bubble_outline,color:blue)));}),
        ],
        const Padding(padding:EdgeInsets.fromLTRB(4,14,4,8),child:Text('Personas en CubaRed',style:TextStyle(color:navy,fontWeight:FontWeight.w900,fontSize:15))),
        ...people.where((p)=>!known.contains(p['user_id'].toString())&&!requests.any((r)=>r['sender_id']==uid&&r['receiver_id']==p['user_id']&&r['status']=='pending')).map((p)=>ListTile(leading:const CircleAvatar(backgroundColor:pale,child:Icon(Icons.person_outline,color:blue)),title:Text(p['full_name']?.toString()??'Usuario'),subtitle:Text(p['province']?.toString()??''),trailing:FilledButton.tonal(onPressed:()=>sendRequest(p['user_id'].toString()),child:const Text('Agregar')))),
      ]));
    })),
  ]);
}

class ChatPage extends StatefulWidget{final dynamic id;final String title;const ChatPage({super.key,required this.id,required this.title});@override State<ChatPage> createState()=>_ChatPageState();}
class _ChatPageState extends State<ChatPage>{final t=TextEditingController();@override void dispose(){t.dispose();super.dispose();}Future<void> send()async{if(t.text.trim().isEmpty)return;await db.from('cr_messages').insert({'conversation_id':widget.id,'sender_id':db.auth.currentUser!.id,'body':t.text.trim()});t.clear();}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:Text(widget.title)),body:Column(children:[Expanded(child:StreamBuilder<List<Map<String,dynamic>>>(stream:db.from('cr_messages').stream(primaryKey:['id']).eq('conversation_id',widget.id).order('created_at'),builder:(c,s){final rows=s.data??[];return ListView(padding:const EdgeInsets.all(14),children:rows.map((m){final own=m['sender_id']==db.auth.currentUser!.id;return Align(alignment:own?Alignment.centerRight:Alignment.centerLeft,child:Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(12),constraints:const BoxConstraints(maxWidth:280),decoration:BoxDecoration(color:own?blue:Colors.white,borderRadius:BorderRadius.circular(15),border:own?null:Border.all(color:const Color(0xFFE5EAF2))),child:Text(m['body'].toString(),style:TextStyle(color:own?Colors.white:navy))));}).toList());})),SafeArea(top:false,child:Padding(padding:const EdgeInsets.all(9),child:Row(children:[Expanded(child:TextField(controller:t,decoration:const InputDecoration(hintText:'Escribe un mensaje...'))),IconButton(onPressed:send,icon:const Icon(Icons.send,color:blue))])))]));}

Future<void> openPrivateChat(BuildContext context, String userId, String name) async {
  final uid = db.auth.currentUser!.id;
  final conversation = await db.from('cr_conversations')
    .insert({'created_by': uid}).select('id').single();
  await db.from('cr_conversation_members').insert([
    {'conversation_id': conversation['id'], 'user_id': uid},
    {'conversation_id': conversation['id'], 'user_id': userId},
  ]);
  if (!context.mounted) return;
  await Navigator.push(context, MaterialPageRoute(
    builder: (_) => ChatPage(id: conversation['id'], title: name)));
}

class PublicProfilePage extends StatefulWidget {
  final String userId;
  const PublicProfilePage({super.key, required this.userId});
  @override State<PublicProfilePage> createState() => _PublicProfilePageState();
}
class _PublicProfilePageState extends State<PublicProfilePage> {
  late Future<Map<String,dynamic>> future;
  late Future<Map<String,dynamic>?> friendRequest;
  @override void initState() { super.initState(); future = load(); friendRequest=loadFriendRequest(); }
  Future<Map<String,dynamic>?> loadFriendRequest() async {
    final uid=db.auth.currentUser!.id;
    final rows=List<Map<String,dynamic>>.from(await db.from('cr_friend_requests')
      .select('id,sender_id,receiver_id,status').or('sender_id.eq.$uid,receiver_id.eq.$uid')
      .or('sender_id.eq.${widget.userId},receiver_id.eq.${widget.userId}').order('created_at',ascending:false).limit(1));
    return rows.isEmpty?null:rows.first;
  }
  Future<void> requestFriend() async {
    final uid=db.auth.currentUser!.id;
    final old=await db.from('cr_friend_requests').select('id,status')
      .eq('sender_id',uid).eq('receiver_id',widget.userId).maybeSingle();
    if(old==null) await db.from('cr_friend_requests').insert({'sender_id':uid,'receiver_id':widget.userId});
    if(mounted)setState(()=>friendRequest=loadFriendRequest());
  }
  Future<Map<String,dynamic>> load() async => Map<String,dynamic>.from(
    await db.from('cr_profiles').select('user_id,full_name,province,municipality,avatar_url,is_online,last_seen_at')
      .eq('user_id', widget.userId).single());
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Perfil')),
    body: FutureBuilder<Map<String,dynamic>>(future: future, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child:CircularProgressIndicator());
      if (snapshot.hasError || !snapshot.hasData) return empty('No se pudo cargar el perfil','Inténtalo de nuevo.');
      final p = snapshot.data!;
      final online = p['is_online'] == true;
      final name = p['full_name']?.toString().isNotEmpty == true ? p['full_name'].toString() : 'Usuario CubaRed';
      return ListView(padding: const EdgeInsets.all(18), children: [
        card(Column(children: [
          CircleAvatar(radius: 42, backgroundColor: pale,
            child: Text(name.isNotEmpty ? name.substring(0,1).toUpperCase() : 'C',
              style: const TextStyle(color:blue,fontSize:30,fontWeight:FontWeight.w900))),
          const SizedBox(height:12),
          Text(name, style: const TextStyle(color:navy,fontSize:20,fontWeight:FontWeight.w900)),
          Text([p['municipality'],p['province']].where((v)=>v!=null && v.toString().isNotEmpty).join(', '),
            style: const TextStyle(color:muted,fontSize:12)),
          const SizedBox(height:12),
          Row(mainAxisAlignment:MainAxisAlignment.center, children: [
            Icon(Icons.circle,size:10,color:online?Colors.green:muted),
            const SizedBox(width:6),
            Text(online?'En línea':'Offline',style:TextStyle(color:online?Colors.green:muted,fontWeight:FontWeight.w800)),
          ]),
          const SizedBox(height:16),
          if(widget.userId != db.auth.currentUser!.id)
            SizedBox(width:double.infinity,child:FilledButton.icon(
              onPressed:()=>openPrivateChat(context,widget.userId,name),
              icon:const Icon(Icons.chat_bubble_outline),label:const Text('Chatear'))),
          if(widget.userId != db.auth.currentUser!.id)
            FutureBuilder<Map<String,dynamic>?>(future:friendRequest,builder:(context,fs){
              final r=fs.data,uid=db.auth.currentUser!.id;
              if(r==null)return SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:requestFriend,icon:const Icon(Icons.person_add_alt_1),label:const Text('Agregar amigo')));
              if(r['status']=='accepted')return const Padding(padding:EdgeInsets.only(top:8),child:Text('Ya son amigos',textAlign:TextAlign.center,style:TextStyle(color:blue,fontWeight:FontWeight.w800)));
              if(r['status']=='pending'&&r['sender_id']==uid)return const Padding(padding:EdgeInsets.only(top:8),child:Text('Solicitud enviada',textAlign:TextAlign.center,style:TextStyle(color:muted,fontWeight:FontWeight.w700)));
              if(r['status']=='pending')return SizedBox(width:double.infinity,child:FilledButton.tonal(onPressed:()async{await db.from('cr_friend_requests').update({'status':'accepted'}).eq('id',r['id']);if(mounted)setState(()=>friendRequest=loadFriendRequest());},child:const Text('Aceptar solicitud')));
              return SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:requestFriend,icon:const Icon(Icons.person_add_alt_1),label:const Text('Agregar amigo')));
            }),
          if(widget.userId == db.auth.currentUser!.id)
            const Text('Este es tu perfil',style:TextStyle(color:muted,fontSize:12,fontWeight:FontWeight.w700)),
        ])),
      ]);
    }),
  );
}

class AccountPage extends StatefulWidget {
  final bool isAdmin;
  const AccountPage({super.key,required this.isAdmin});
  @override State<AccountPage> createState()=>_AccountPageState();
}
class _AccountPageState extends State<AccountPage> {
  late Future<Map<String,dynamic>> profile;
  @override void initState(){super.initState();profile=load();}
  Future<Map<String,dynamic>> load()async=>Map<String,dynamic>.from(await db.from('cr_profiles').select().eq('user_id',db.auth.currentUser!.id).single());
  Future<void> togglePresence(bool online)async{await db.from('cr_profiles').update({'is_online':online,'last_seen_at':DateTime.now().toUtc().toIso8601String()}).eq('user_id',db.auth.currentUser!.id);if(mounted)setState(()=>profile=load());}
  @override Widget build(BuildContext c){
    final u=db.auth.currentUser!;
    return CustomScrollView(slivers:[
      const SliverToBoxAdapter(child:Header('Mi cuenta','Tu perfil y preferencias')),
      SliverToBoxAdapter(child:Padding(padding:const EdgeInsets.fromLTRB(14,0,14,12),child:FutureBuilder<Map<String,dynamic>>(future:profile,builder:(context,s){
        if(s.connectionState==ConnectionState.waiting)return card(const Center(child:CircularProgressIndicator()));
        final p=s.data??<String,dynamic>{},name=p['full_name']?.toString().trim().isNotEmpty==true?p['full_name'].toString():'Completa tu perfil',avatar=p['avatar_url']?.toString()??'',online=p['is_online']==true;
        return card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            CircleAvatar(radius:34,backgroundColor:pale,backgroundImage:avatar.isNotEmpty?NetworkImage(avatar):null,child:avatar.isEmpty?Text(name[0].toUpperCase(),style:const TextStyle(color:blue,fontSize:25,fontWeight:FontWeight.w900)):null),
            const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(name,style:const TextStyle(color:navy,fontSize:18,fontWeight:FontWeight.w900)),
              Text([p['municipality'],p['province']].where((v)=>v!=null&&v.toString().isNotEmpty).join(', '),style:const TextStyle(color:muted,fontSize:11)),
              Text(u.email??'',style:const TextStyle(color:muted,fontSize:10)),
            ])),
            IconButton(tooltip:'Editar perfil',onPressed:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const EditProfilePage())).then((_){if(mounted)setState(()=>profile=load());}),icon:const Icon(Icons.edit_outlined,color:blue)),
          ]),
          if((p['description']??'').toString().trim().isNotEmpty)Padding(padding:const EdgeInsets.only(top:12),child:Text(p['description'].toString(),style:const TextStyle(color:navy,fontSize:13,height:1.4))),
          if(widget.isAdmin)const Padding(padding:EdgeInsets.only(top:8),child:Text('Administrador',style:TextStyle(color:blue,fontSize:11,fontWeight:FontWeight.w800))),
          const Divider(height:23),
          Row(children:[Icon(Icons.circle,size:10,color:online?Colors.green:muted),const SizedBox(width:7),Expanded(child:Text(online?'Estás en línea':'Estás offline',style:TextStyle(color:online?Colors.green:muted,fontWeight:FontWeight.w800,fontSize:12))),OutlinedButton(onPressed:()=>togglePresence(!online),child:Text(online?'Pasar a offline':'Ponerte en línea'))]),
          const SizedBox(height:7),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const EditProfilePage())).then((_){if(mounted)setState(()=>profile=load());}),icon:const Icon(Icons.manage_accounts_outlined),label:const Text('Configurar perfil'))),
        ]));
      }))),
      SliverPadding(padding:const EdgeInsets.symmetric(horizontal:14),sliver:SliverList(delegate:SliverChildListDelegate([
        card(ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.settings_outlined,color:blue),title:const Text('Configuración',style:TextStyle(color:navy,fontWeight:FontWeight.w900)),subtitle:const Text('Datos personales y seguridad'),trailing:const Icon(Icons.chevron_right,color:muted),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>SettingsPage(isAdmin:widget.isAdmin))))),
        const SizedBox(height:8),
        if(widget.isAdmin)card(ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.admin_panel_settings_outlined,color:blue),title:const Text('Administración',style:TextStyle(color:navy,fontWeight:FontWeight.w900)),subtitle:const Text('Gestionar usuarios y accesos'),trailing:const Icon(Icons.chevron_right,color:muted),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const AdminPage())))),
        const SizedBox(height:8),
        card(ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.logout,color:Colors.red),title:const Text('Cerrar sesión',style:TextStyle(color:Colors.red,fontWeight:FontWeight.w800)),onTap:()=>db.auth.signOut())),
        const SizedBox(height:20),
      ]))),
    ]);
  }
}
class SettingsPage extends StatelessWidget{
  final bool isAdmin;
  const SettingsPage({super.key,required this.isAdmin});
  @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Configuración')),body:ListView(padding:const EdgeInsets.all(15),children:[
    card(ListTile(leading:const Icon(Icons.badge_outlined,color:blue),title:const Text('Datos personales',style:TextStyle(color:navy,fontWeight:FontWeight.w800)),subtitle:const Text('Nombre, descripción, foto y ubicación'),trailing:const Icon(Icons.chevron_right,color:muted),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const EditProfilePage())))),
    const SizedBox(height:9),
    card(ListTile(leading:const Icon(Icons.shield_outlined,color:blue),title:const Text('Seguridad',style:TextStyle(color:navy,fontWeight:FontWeight.w800)),subtitle:const Text('Actualizar tu contraseña'),trailing:const Icon(Icons.chevron_right,color:muted),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const SecurityPage())))),
    if(isAdmin)...[const SizedBox(height:9),card(ListTile(leading:const Icon(Icons.admin_panel_settings_outlined,color:blue),title:const Text('Administración'),subtitle:const Text('Usuarios y accesos'),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const AdminPage()))))],
  ]));
}
class EditProfilePage extends StatefulWidget{const EditProfilePage({super.key});@override State<EditProfilePage> createState()=>_EditProfilePageState();}
class _EditProfilePageState extends State<EditProfilePage>{
  final n=TextEditingController(),p=TextEditingController(),m=TextEditingController(),d=TextEditingController();
  bool ready=false,saving=false;String? avatarLocal;
  @override void initState(){super.initState();load();}
  Future<void> load()async{final r=await db.from('cr_profiles').select().eq('user_id',db.auth.currentUser!.id).single();n.text=r['full_name']??'';p.text=r['province']??'';m.text=r['municipality']??'';d.text=r['description']??'';if(mounted)setState(()=>ready=true);}
  @override void dispose(){n.dispose();p.dispose();m.dispose();d.dispose();super.dispose();}
  @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Datos personales')),body:ready?ListView(padding:const EdgeInsets.all(17),children:[
    Center(child:Column(children:[
      if(avatarLocal!=null)CircleAvatar(radius:43,backgroundImage:FileImage(File(avatarLocal!)))
      else FutureBuilder<Map<String,dynamic>>(future:db.from('cr_profiles').select('avatar_url').eq('user_id',db.auth.currentUser!.id).single().then((x)=>Map<String,dynamic>.from(x)),builder:(c,s){final url=s.data?['avatar_url']?.toString()??'';return CircleAvatar(radius:43,backgroundColor:pale,backgroundImage:url.isNotEmpty?NetworkImage(url):null,child:url.isEmpty?const Icon(Icons.person_outline,color:blue,size:36):null);}),
      const SizedBox(height:8),OutlinedButton.icon(onPressed:()async{final x=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:88);if(x!=null)setState(()=>avatarLocal=x.path);},icon:const Icon(Icons.photo_camera_outlined),label:const Text('Cambiar foto de perfil')),
    ])),
    const SizedBox(height:17),TextField(controller:n,decoration:const InputDecoration(labelText:'Nombre y apellidos')),
    const SizedBox(height:10),TextField(controller:d,minLines:3,maxLines:5,maxLength:180,decoration:const InputDecoration(labelText:'Descripción',hintText:'Cuéntale a la comunidad quién eres…')),
    const SizedBox(height:10),TextField(controller:p,decoration:const InputDecoration(labelText:'Provincia')),
    const SizedBox(height:10),TextField(controller:m,decoration:const InputDecoration(labelText:'Municipio')),
    const SizedBox(height:16),FilledButton(onPressed:saving?null:()async{setState(()=>saving=true);try{String? avatar;if(avatarLocal!=null)avatar=await uploadWebpImage(File(avatarLocal!),'profile-avatars');await db.from('cr_profiles').update({'full_name':n.text.trim(),'province':p.text.trim(),'municipality':m.text.trim(),'description':d.text.trim(),if(avatar!=null)'avatar_url':avatar}).eq('user_id',db.auth.currentUser!.id);if(c.mounted)Navigator.pop(c);}catch(e){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text('No se pudo guardar: $e')));}finally{if(mounted)setState(()=>saving=false);}},child:Text(saving?'Guardando…':'Guardar cambios')),
  ]):const Center(child:CircularProgressIndicator()));
}
class SecurityPage extends StatefulWidget{const SecurityPage({super.key});@override State<SecurityPage> createState()=>_SecurityPageState();}
class _SecurityPageState extends State<SecurityPage>{final p=TextEditingController(),r=TextEditingController();@override void dispose(){p.dispose();r.dispose();super.dispose();}@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Seguridad')),body:ListView(padding:const EdgeInsets.all(17),children:[TextField(controller:p,obscureText:true,decoration:const InputDecoration(labelText:'Nueva contraseña')),TextField(controller:r,obscureText:true,decoration:const InputDecoration(labelText:'Repetir contraseña')),const SizedBox(height:15),FilledButton(onPressed:()async{if(p.text.length<8||p.text!=r.text){ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Las contraseñas deben coincidir y tener 8 caracteres.')));return;}await db.auth.updateUser(UserAttributes(password:p.text));if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Contraseña actualizada.')));},child:const Text('Actualizar contraseña'))]));}

class AdminPage extends StatefulWidget{const AdminPage({super.key});@override State<AdminPage> createState()=>_AdminPageState();}
class _AdminPageState extends State<AdminPage>{
 late Future<List<Map<String,dynamic>>> future;
 @override void initState(){super.initState();future=load();}
 Future<List<Map<String,dynamic>>> load()async{
   final r=await db.functions.invoke('cubared-admin-users',method:HttpMethod.get);
   if(r.status<200||r.status>=300)throw Exception('HTTP ${r.status}: ${r.data}');
   if(r.data is! Map)throw Exception('Respuesta inesperada del servidor: ${r.data}');
   final data=Map<String,dynamic>.from(r.data as Map);
   if(data['error']!=null)throw Exception(data['error'].toString());
   return List<Map<String,dynamic>>.from(data['users']??[]);
 }
 Future<void> action(Map<String,dynamic> u,String action,{String? status,bool? suspended})async{
   try{
     final r=await db.functions.invoke('cubared-admin-users',body:{'action':action,'user_id':u['id'],if(status!=null)'status':status,if(suspended!=null)'suspended':suspended});
     if(r.status<200||r.status>=300)throw Exception('HTTP ${r.status}: ${r.data}');
     if(mounted)setState(()=>future=load());
   }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('No se pudo actualizar: $e')));}
 }
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Usuarios CubaRed'),actions:[IconButton(tooltip:'Actualizar',onPressed:()=>setState(()=>future=load()),icon:const Icon(Icons.refresh))]),body:FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(c,s){if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());if(s.hasError)return Center(child:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.error_outline,color:Colors.red,size:36),const SizedBox(height:10),Text('No se pudieron cargar los usuarios: ${s.error}',textAlign:TextAlign.center),const SizedBox(height:12),FilledButton.icon(onPressed:()=>setState(()=>future=load()),icon:const Icon(Icons.refresh),label:const Text('Reintentar'))])));final rows=s.data??[];return ListView(padding:const EdgeInsets.all(13),children:rows.map((u){final admin=u['role']=='admin',status=u['eligibility_status']??'pending',suspended=u['is_suspended']==true;return Padding(padding:const EdgeInsets.only(bottom:10),child:card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(u['full_name']?.toString().isNotEmpty==true?u['full_name'].toString():'Sin nombre',style:const TextStyle(color:navy,fontWeight:FontWeight.w900)),Text(u['email']?.toString()??'',style:const TextStyle(color:muted,fontSize:11)),Text('Acceso: '+status.toString()+(suspended?' · Suspendido':''),style:const TextStyle(color:blue,fontSize:11,fontWeight:FontWeight.w800)),if(!admin)Wrap(spacing:4,children:[TextButton(onPressed:()=>action(u,'set_eligibility',status:'approved'),child:const Text('Aprobar')),TextButton(onPressed:()=>action(u,'set_eligibility',status:'rejected'),child:const Text('Rechazar')),TextButton(onPressed:()=>action(u,'set_eligibility',status:'pending'),child:const Text('Pendiente')),TextButton(onPressed:()=>action(u,'set_suspended',suspended:!suspended),child:Text(suspended?'Reactivar':'Suspender'))])])));}).toList());}));
}
