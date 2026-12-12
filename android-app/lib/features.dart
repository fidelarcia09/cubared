import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'cuba_config.dart';

class HomeHubScreen extends StatelessWidget {
  const HomeHubScreen({required this.onExplore,required this.onPanel,required this.onSignIn,super.key});
  final VoidCallback onExplore,onPanel,onSignIn;
  @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(20),children:[
    Container(padding:const EdgeInsets.all(23),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(21)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('EL COMERCIO CUBANO, CONECTADO',style:TextStyle(color:cubaRed,fontSize:10,fontWeight:FontWeight.w800,letterSpacing:1.1)),
      const SizedBox(height:14),Text('Tu negocio,\nconectado con Cuba.',style:TextStyle(fontSize:34,height:1.08,fontWeight:FontWeight.w800,color:Theme.of(context).colorScheme.onSurface,letterSpacing:-1.2)),
      const SizedBox(height:12),Text('Descubre tiendas, encuentra productos y lleva tu negocio al siguiente nivel con CubaRed.',style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant,height:1.6)),
      const SizedBox(height:20),FilledButton(onPressed:onExplore,style:_primary(),child:const Text('Explorar tiendas')),
      const SizedBox(height:8),OutlinedButton(onPressed:onPanel,child:const Text('Gestionar mi negocio')),
    ])),
    const SizedBox(height:24),const _Heading('Todo CubaRed, en un solo lugar','Herramientas para conectar negocios y clientes.'),
    const SizedBox(height:10),const _Feature(Icons.storefront_outlined,'Tiendas cubanas','Explora negocios y sus catálogos.'),
    const _Feature(Icons.inventory_2_outlined,'Tu panel','Administra tu tienda y tus productos.'),
    const _Feature(Icons.verified_outlined,'Planes para crecer','Amplía la capacidad de tu catálogo.'),
    const SizedBox(height:22),_Plans(onSignIn:onSignIn),
    const SizedBox(height:22),_PlatformReviews(onSignIn:onSignIn),
    const SizedBox(height:18),_AssistantEntry(onSignIn:onSignIn),
  ]);
}

class StoresHubScreen extends StatefulWidget{const StoresHubScreen({super.key});@override State<StoresHubScreen> createState()=>_StoresHubScreenState();}
class _StoresHubScreenState extends State<StoresHubScreen>{
  final search=TextEditingController();String province='';late Future<List<Map<String,dynamic>>> future;
  @override void initState(){super.initState();future=load();search.addListener(()=>setState((){}));}
  @override void dispose(){search.dispose();super.dispose();}
  Future<List<Map<String,dynamic>>> load()async{final rows=await supabase.from('stores').select('id,owner_id,name,description,province,municipality,cover_image_path,whatsapp,email,review_style').eq('is_published',true).order('created_at',ascending:false);return List<Map<String,dynamic>>.from(rows);}
  Future<void> refresh()async{final next=load();setState(()=>future=next);await next;}
  @override Widget build(BuildContext context)=>FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(context,s){
    final rows=s.data??[];final q=search.text.toLowerCase().trim();
    final filtered=rows.where((x)=>(province.isEmpty||x['province']==province)&&(q.isEmpty||[x['name'],x['description'],x['province'],x['municipality']].join(' ').toLowerCase().contains(q))).toList();
    return RefreshIndicator(onRefresh:refresh,child:ListView(padding:const EdgeInsets.all(18),children:[
      const _Heading('Tiendas','Descubre negocios y productos de Cuba.'),const SizedBox(height:14),
      TextField(controller:search,decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Buscar tienda o municipio')),
      const SizedBox(height:9),DropdownButtonFormField<String>(value:province,decoration:const InputDecoration(labelText:'Provincia'),items:[const DropdownMenuItem(value:'',child:Text('Todas las provincias')),...cubaProvinces.map((p)=>DropdownMenuItem(value:p,child:Text(p)))],onChanged:(v)=>setState(()=>province=v??'')),
      const SizedBox(height:14),
      if(s.connectionState==ConnectionState.waiting)const Center(child:Padding(padding:EdgeInsets.all(30),child:CircularProgressIndicator()))
      else if(s.hasError)const _Empty(Icons.cloud_off,'No se pudieron cargar las tiendas','Comprueba tu conexión.')
      else if(filtered.isEmpty)_Empty(Icons.storefront,rows.isEmpty?'Todavía no hay tiendas':'Sin resultados',rows.isEmpty?'Las tiendas publicadas aparecerán aquí.':'Prueba otra búsqueda.')
      else ...filtered.map((x)=>_StoreCard(store:x,onTap:()=>showModalBottomSheet<void>(context:context,isScrollControlled:true,useSafeArea:true,builder:(_)=>StoreDetailsSheet(store:x)))),
    ]));
  });
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({required this.store, required this.onTap});
  final Map<String, dynamic> store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final image = publicImageUrl(store['cover_image_path']?.toString());
    final location = [store['municipality'], store['province']]
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .join(', ');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(.55)),
        borderRadius: BorderRadius.circular(15),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: SizedBox(
                width: 76,
                height: 76,
                child: image.isEmpty
                    ? const _Placeholder()
                    : Image.network(image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const _Placeholder()),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(store['name']?.toString() ?? 'Tienda', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Theme.of(context).colorScheme.onSurface)),
                if (location.isNotEmpty) Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(location, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ),
                if ((store['description'] ?? '').toString().isNotEmpty) Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(store['description'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ),
              ]),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded, color: cubaBlue),
          ]),
        ),
      ),
    );
  }
}

class StoreDetailsSheet extends StatefulWidget{const StoreDetailsSheet({required this.store,super.key});final Map<String,dynamic> store;@override State<StoreDetailsSheet> createState()=>_StoreDetailsSheetState();}
class _StoreDetailsSheetState extends State<StoreDetailsSheet>{
  List<Map<String,dynamic>> products=[],reviews=[];final Map<String,int> cart={};bool loading=true,sending=false;int rating=5;final author=TextEditingController(),comment=TextEditingController();
  @override void initState(){super.initState();final u=supabase.auth.currentUser;author.text=u?.userMetadata?['display_name']?.toString()??u?.email?.split('@').first??'';load();}
  @override void dispose(){author.dispose();comment.dispose();super.dispose();}
  Future<void> load()async{try{final p=await supabase.from('products').select('id,name,description,price_label,image_path').eq('store_id',widget.store['id']).order('created_at',ascending:false);final r=await supabase.from('store_reviews').select('id,user_id,author_name,rating,comment,created_at').eq('store_id',widget.store['id']).order('created_at',ascending:false);if(mounted)setState(() { products=List<Map<String,dynamic>>.from(p); reviews=List<Map<String,dynamic>>.from(r); loading=false; });}catch(_){if(mounted)setState(()=>loading=false);}}
  void addToCart(Map<String,dynamic> product){final id=product['id'].toString();setState(()=>cart.update(id,(quantity)=>quantity+1,ifAbsent:()=>1));_msg(context,'Producto añadido al carrito.');}
  void changeCartQuantity(String id,int delta){setState((){final next=(cart[id]??0)+delta;if(next<=0){cart.remove(id);}else{cart[id]=next;}});}
  double? orderPrice(String raw){var value=raw.replaceAll(RegExp(r'[^0-9,.-]'),'');if(value.isEmpty||!RegExp(r'[0-9]').hasMatch(value))return null;final comma=value.lastIndexOf(','),dot=value.lastIndexOf('.');if(comma>=0&&dot>=0){final decimal=comma>dot?comma:dot;final whole=value.substring(0,decimal).replaceAll(RegExp(r'[,.]'),'');final fraction=value.substring(decimal+1).replaceAll(RegExp(r'[,.]'),'');value=whole+(fraction.isEmpty?'':'.'+fraction);}else if(comma>=0||dot>=0){final separator=comma>=0?',':'.';final parts=value.split(separator);if(parts.length>2||parts.last.length==3){value=parts.join();}else if(parts.length==2){value=parts.first+'.'+parts.last;}}final parsed=double.tryParse(value);return parsed!=null&&parsed.isFinite?parsed:null;}
  Future<void> sendOrderToWhatsApp()async{final phone=(widget.store['whatsapp']??'').toString().replaceAll(RegExp(r'[^0-9]'),'');if(phone.isEmpty){_msg(context,'Esta tienda no tiene WhatsApp disponible.');return;}final selected=products.where((p)=>cart.containsKey(p['id'].toString())).toList();if(selected.isEmpty)return;final lines=<String>[];var total=0.0;var allPriced=true;for(var i=0;i<selected.length;i++){final p=selected[i];final qty=cart[p['id'].toString()]??0;final label=(p['price_label']??'Consultar').toString();final price=orderPrice(label);lines.add('${i+1}. ${p['name']} × $qty\n   Precio: $label');if(price==null){allPriced=false;}else{final subtotal=price*qty;total+=subtotal;lines.add('   Subtotal: '+subtotal.toStringAsFixed(2));}}final message='Hola, quiero realizar este pedido en ${widget.store['name']}:\n\n'+lines.join('\n')+(allPriced?'\n\nTotal estimado: '+total.toStringAsFixed(2):'\n\nTotal: por confirmar con el vendedor')+'\n\n¿Podrían confirmarme disponibilidad y detalles de entrega? Gracias.';final uri=Uri.parse('https://wa.me/$phone?text=${Uri.encodeComponent(message)}');await launchUrl(uri,mode:LaunchMode.externalApplication);}
  Future<void> publish()async{final u=supabase.auth.currentUser;if(u==null){_msg(context,'Inicia sesión para publicar tu opinión.');return;}if(author.text.trim().length<2||comment.text.trim().length<5){_msg(context,'Revisa tu nombre y comentario.');return;}setState(()=>sending=true);try{await supabase.from('store_reviews').upsert({'store_id':widget.store['id'],'user_id':u.id,'author_name':author.text.trim(),'rating':rating,'comment':comment.text.trim()},onConflict:'store_id,user_id');comment.clear();await load();if(mounted)_msg(context,'Tu reseña se guardó.');}catch(_){if(mounted)_msg(context,'No se pudo publicar. Comprueba que no sea tu propia tienda.');}finally{if(mounted)setState(()=>sending=false);}}
  @override Widget build(BuildContext context){final s=widget.store;final url=publicImageUrl(s['cover_image_path']?.toString());final u=supabase.auth.currentUser;final owner=u?.id==s['owner_id'];final phone=(s['whatsapp']??'').toString().replaceAll(RegExp(r'[^0-9]'),'');final avg=reviews.isEmpty?0.0:reviews.fold<double>(0,(a,b)=>a+(b['rating'] as num).toDouble())/reviews.length;
    return DraggableScrollableSheet(initialChildSize:.92,minChildSize:.6,maxChildSize:.98,expand:false,builder:(context,sc)=>Container(decoration:BoxDecoration(color:Theme.of(context).colorScheme.surface,borderRadius:const BorderRadius.vertical(top:Radius.circular(22))),child:loading?const Center(child:CircularProgressIndicator()):ListView(controller:sc,padding:const EdgeInsets.all(18),children:[
      ClipRRect(borderRadius:BorderRadius.circular(15),child:AspectRatio(aspectRatio:16/8,child:url.isEmpty?const _Placeholder():Image.network(url,fit:BoxFit.cover))),
      const SizedBox(height:14),Text(s['name'].toString(),style:const TextStyle(fontSize:23,fontWeight:FontWeight.w800,color:cubaBlueDeep)),
      Text((s['municipality']??'').toString()+', '+(s['province']??'').toString(),style:const TextStyle(color:Color(0xFF788597))),
      if((s['description']??'').toString().isNotEmpty)Padding(padding:const EdgeInsets.only(top:10),child:Text(s['description'].toString())),
      if(phone.isNotEmpty)Padding(padding:const EdgeInsets.only(top:12),child:FilledButton.icon(onPressed:()=>launchUrl(Uri.parse('https://wa.me/'+phone),mode:LaunchMode.externalApplication),icon:const Icon(Icons.chat),label:const Text('Contactar por WhatsApp'),style:_primary())),
      const SizedBox(height:20),const _Heading('Productos','Catálogo de esta tienda.'),
      if(products.isEmpty)const _Empty(Icons.inventory_2,'Aún no hay productos','Esta tienda todavía no ha publicado productos.')
      else ...products.map((p)=>_ProductRow(p,onAdd:()=>addToCart(p))),
      if(cart.isNotEmpty)...[
        const SizedBox(height:14),
        Card(color:cubaPaper,elevation:0,child:Padding(padding:const EdgeInsets.all(13),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('Tu carrito',style:TextStyle(fontWeight:FontWeight.w800,fontSize:17,color:cubaBlueDeep)),
          ...products.where((p)=>cart.containsKey(p['id'].toString())).map((p){final id=p['id'].toString();final quantity=cart[id]??0;return ListTile(contentPadding:EdgeInsets.zero,title:Text(p['name'].toString()),subtitle:Text((p['price_label']??'Consultar').toString()),trailing:Row(mainAxisSize:MainAxisSize.min,children:[IconButton(onPressed:()=>changeCartQuantity(id,-1),icon:const Icon(Icons.remove_circle_outline)),Text(quantity.toString(),style:const TextStyle(fontWeight:FontWeight.w800)),IconButton(onPressed:()=>changeCartQuantity(id,1),icon:const Icon(Icons.add_circle_outline))]));}),
          FilledButton.icon(onPressed:sendOrderToWhatsApp,style:_primary(),icon:const Icon(Icons.chat),label:const Text('Enviar pedido por WhatsApp'))
        ])))
      ],
      const SizedBox(height:20),_Heading('Opiniones',reviews.isEmpty?'Aún sin reseñas':avg.toStringAsFixed(1)+' ★ · '+reviews.length.toString()+' opiniones'),
      if(reviews.isEmpty)const _Empty(Icons.star_border,'Sé la primera opinión','Comparte tu experiencia con esta tienda.')
      else ...reviews.map((r)=>_ReviewRow(r)),
      if(!owner)...[
        const SizedBox(height:12),const Text('Comparte tu experiencia',style:TextStyle(fontWeight:FontWeight.w800,color:cubaBlueDeep)),
        TextField(controller:author,decoration:const InputDecoration(labelText:'Tu nombre')),
        const SizedBox(height:8),DropdownButtonFormField<int>(value:rating,decoration:const InputDecoration(labelText:'Valoración'),items:[5,4,3,2,1].map((v)=>DropdownMenuItem(value:v,child:Text(List.filled(v,'★').join()+' · '+v.toString()+'/5'))).toList(),onChanged:(v)=>setState(()=>rating=v??5)),
        const SizedBox(height:8),TextField(controller:comment,minLines:3,maxLines:5,maxLength:1000,decoration:const InputDecoration(labelText:'Tu opinión')),
        const SizedBox(height:8),FilledButton(onPressed:sending?null:publish,style:_primary(),child:Text(sending?'Publicando…':'Publicar reseña')),
      ],
    ])));
  }
}

class OwnerPanelScreen extends StatefulWidget{const OwnerPanelScreen({required this.session,required this.onSignIn,super.key});final Session? session;final VoidCallback onSignIn;@override State<OwnerPanelScreen> createState()=>_OwnerPanelScreenState();}
class _OwnerPanelScreenState extends State<OwnerPanelScreen>{
  final name=TextEditingController(),description=TextEditingController(),email=TextEditingController(),whatsapp=TextEditingController(),municipality=TextEditingController();String province='';Map<String,dynamic>? store;List<Map<String,dynamic>> products=[];int limit=5;String plan='Gratis';bool loading=true,busy=false;
  @override void initState(){super.initState();load();}
  @override void didUpdateWidget(covariant OwnerPanelScreen old){super.didUpdateWidget(old);if(old.session?.user.id!=widget.session?.user.id)load();}
  @override void dispose(){name.dispose();description.dispose();email.dispose();whatsapp.dispose();municipality.dispose();super.dispose();}
  Future<void> load()async{if(widget.session==null){if(mounted)setState(() { loading=false; store=null; products=[]; });return;}setState(()=>loading=true);try{final id=widget.session!.user.id;final found=await supabase.from('stores').select('id,owner_id,name,description,email,whatsapp,province,municipality,cover_image_path,is_published,review_style').eq('owner_id',id).maybeSingle();var max=5;var label='Gratis';final sub=await supabase.from('plan_subscriptions').select('plan_code,product_limit,expires_at').eq('user_id',id).maybeSingle();if(sub!=null&&DateTime.tryParse(sub['expires_at'].toString())?.isAfter(DateTime.now())==true){final code=sub['plan_code'].toString();label={'basico':'Básico','pro':'Pro','ultra':'Ultra','socio':'Socio'}[code]??'Gratis';max=(sub['product_limit'] as num?)?.toInt()??({'basico':20,'pro':45,'ultra':80}[code]??5);}var items=<Map<String,dynamic>>[];if(found!=null){final rows=await supabase.from('products').select('id,store_id,name,description,price_label,image_path,created_at').eq('store_id',found['id']).order('created_at',ascending:false);items=List<Map<String,dynamic>>.from(rows);}if(!mounted)return;setState(() { store=found; products=items; limit=max; plan=label; loading=false; });if(found!=null){name.text=found['name']?.toString()??'';description.text=found['description']?.toString()??'';email.text=found['email']?.toString()??'';whatsapp.text=found['whatsapp']?.toString()??'';municipality.text=found['municipality']?.toString()??'';province=found['province']?.toString()??'';}}catch(_){if(mounted){setState(()=>loading=false);_msg(context,'No se pudo cargar el panel.');}}}
  bool valid()=>name.text.trim().length>=2&&municipality.text.trim().length>=2&&province.isNotEmpty&&whatsapp.text.trim().length>=7;
  Map<String,dynamic> values()=>{'name':name.text.trim(),'description':description.text.trim(),'email':email.text.trim().isEmpty?null:email.text.trim(),'whatsapp':whatsapp.text.trim(),'province':province,'municipality':municipality.text.trim()};
  Future<void> create()async{if(!valid()){_msg(context,'Completa nombre, provincia, municipio y WhatsApp.');return;}setState(()=>busy=true);try{await supabase.from('stores').insert({'owner_id':widget.session!.user.id,...values(),'is_published':true});await load();if(mounted)_msg(context,'Tu tienda se creó correctamente.');}catch(_){if(mounted)_msg(context,'No se pudo crear la tienda. Revisa los datos.');}finally{if(mounted)setState(()=>busy=false);}}
  Future<void> save()async{if(store==null||!valid()){_msg(context,'Revisa los datos obligatorios.');return;}setState(()=>busy=true);try{await supabase.from('stores').update(values()).eq('id',store!['id']).eq('owner_id',widget.session!.user.id);await load();if(mounted)_msg(context,'Datos de tienda actualizados.');}catch(_){if(mounted)_msg(context,'No se pudieron guardar los cambios.');}finally{if(mounted)setState(()=>busy=false);}}
  Future<void> cover()async{if(store==null)return;final file=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:88,maxWidth:1800);if(file==null)return;if(await file.length()>5*1024*1024){if(mounted)_msg(context,'La imagen no puede superar 5 MB.');return;}final ext=file.name.contains('.')?file.name.split('.').last.toLowerCase():'jpg';if(!['jpg','jpeg','png','webp','avif'].contains(ext)){if(mounted)_msg(context,'Formato de imagen no compatible.');return;}setState(()=>busy=true);final path=widget.session!.user.id+'/'+store!['id'].toString()+'/cover-'+DateTime.now().microsecondsSinceEpoch.toString()+'.'+ext;try{await supabase.storage.from(storeMediaBucket).uploadBinary(path,await file.readAsBytes(),fileOptions:FileOptions(contentType:_mime(ext),upsert:false));final old=store!['cover_image_path']?.toString();await supabase.from('stores').update({'cover_image_path':path}).eq('id',store!['id']).eq('owner_id',widget.session!.user.id);if(old!=null&&old.isNotEmpty)await supabase.storage.from(storeMediaBucket).remove([old]);await load();if(mounted)_msg(context,'Portada actualizada.');}catch(_){await supabase.storage.from(storeMediaBucket).remove([path]);if(mounted)_msg(context,'No se pudo cambiar la portada.');}finally{if(mounted)setState(()=>busy=false);}}
  Future<void> addProduct()async{if(store==null)return;if(products.length>=limit){_msg(context,'Alcanzaste el límite de productos de tu plan.');return;}final n=TextEditingController(),d=TextEditingController(),price=TextEditingController(text:'Consultar');XFile? photo;final ok=await showDialog<bool>(context:context,builder:(dialog)=>StatefulBuilder(builder:(context,setDialog)=>AlertDialog(title:const Text('Añadir producto'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:n,decoration:const InputDecoration(labelText:'Nombre')),TextField(controller:d,minLines:2,maxLines:4,decoration:const InputDecoration(labelText:'Descripción')),TextField(controller:price,decoration:const InputDecoration(labelText:'Precio o etiqueta')),OutlinedButton.icon(onPressed:()async{final f=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:85,maxWidth:1400);if(f!=null)setDialog(()=>photo=f);},icon:const Icon(Icons.photo),label:Text(photo?.name??'Añadir foto'))])),actions:[TextButton(onPressed:()=>Navigator.pop(dialog,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(dialog,true),child:const Text('Guardar'))])));if(ok!=true){n.dispose();d.dispose();price.dispose();return;}if(n.text.trim().length<2){_msg(context,'Escribe un nombre válido.');n.dispose();d.dispose();price.dispose();return;}setState(()=>busy=true);String? path;try{if(photo!=null){if(await photo!.length()>5*1024*1024)throw Exception();final ext=photo!.name.contains('.')?photo!.name.split('.').last.toLowerCase():'jpg';path=widget.session!.user.id+'/'+store!['id'].toString()+'/products/'+DateTime.now().microsecondsSinceEpoch.toString()+'.'+ext;await supabase.storage.from(storeMediaBucket).uploadBinary(path,await photo!.readAsBytes(),fileOptions:FileOptions(contentType:_mime(ext),upsert:false));}await supabase.from('products').insert({'store_id':store!['id'],'name':n.text.trim(),'description':d.text.trim(),'price_label':price.text.trim().isEmpty?'Consultar':price.text.trim(),'image_path':path});await load();if(mounted)_msg(context,'Producto añadido.');}catch(_){if(path!=null)await supabase.storage.from(storeMediaBucket).remove([path]);if(mounted)_msg(context,'No se pudo añadir. Comprueba el límite y los datos.');}finally{n.dispose();d.dispose();price.dispose();if(mounted)setState(()=>busy=false);}}
  Future<void> editProduct(Map<String,dynamic> p)async{final n=TextEditingController(text:p['name']?.toString()??''),d=TextEditingController(text:p['description']?.toString()??''),price=TextEditingController(text:p['price_label']?.toString()??'Consultar');XFile? photo;var removePhoto=false;final ok=await showDialog<bool>(context:context,builder:(dialog)=>StatefulBuilder(builder:(context,setDialog)=>AlertDialog(title:const Text('Editar producto'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:n,decoration:const InputDecoration(labelText:'Nombre')),TextField(controller:d,minLines:2,maxLines:4,decoration:const InputDecoration(labelText:'Descripción')),TextField(controller:price,decoration:const InputDecoration(labelText:'Precio o etiqueta')),OutlinedButton.icon(onPressed:()async{final f=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:85,maxWidth:1400);if(f!=null)setDialog(() { photo=f; removePhoto=false; });},icon:const Icon(Icons.photo),label:Text(photo?.name??'Cambiar foto')),if((p['image_path']??'').toString().isNotEmpty)TextButton.icon(onPressed:()=>setDialog(() { removePhoto=true; photo=null; }),icon:const Icon(Icons.delete_outline),label:const Text('Quitar foto actual'))])),actions:[TextButton(onPressed:()=>Navigator.pop(dialog,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(dialog,true),child:const Text('Guardar cambios'))])));if(ok!=true){n.dispose();d.dispose();price.dispose();return;}if(n.text.trim().length<2){_msg(context,'Escribe un nombre válido.');n.dispose();d.dispose();price.dispose();return;}setState(()=>busy=true);String? newPath;try{if(photo!=null){if(await photo!.length()>5*1024*1024)throw Exception('Imagen demasiado grande');final ext=photo!.name.contains('.')?photo!.name.split('.').last.toLowerCase():'jpg';if(!['jpg','jpeg','png','webp','avif'].contains(ext))throw Exception('Formato no compatible');newPath=widget.session!.user.id+'/'+store!['id'].toString()+'/products/'+DateTime.now().microsecondsSinceEpoch.toString()+'.'+ext;await supabase.storage.from(storeMediaBucket).uploadBinary(newPath,await photo!.readAsBytes(),fileOptions:FileOptions(contentType:_mime(ext),upsert:false));}final oldPath=p['image_path']?.toString();final result=await supabase.from('products').update({'name':n.text.trim(),'description':d.text.trim(),'price_label':price.text.trim().isEmpty?'Consultar':price.text.trim(),'image_path':newPath??(removePhoto?null:oldPath)}).eq('id',p['id']).eq('store_id',store!['id']).select('id').maybeSingle();if(result==null)throw Exception('No se pudo actualizar el producto');if((newPath!=null||removePhoto)&&oldPath!=null&&oldPath.isNotEmpty)await supabase.storage.from(storeMediaBucket).remove([oldPath]);await load();if(mounted)_msg(context,'Producto actualizado.');}catch(_){if(newPath!=null)await supabase.storage.from(storeMediaBucket).remove([newPath]);if(mounted)_msg(context,'No se pudo actualizar el producto.');}finally{n.dispose();d.dispose();price.dispose();if(mounted)setState(()=>busy=false);}}
  Future<void> removeProduct(Map<String,dynamic> p)async{final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Eliminar producto'),content:Text('¿Eliminar '+p['name'].toString()+'?'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Eliminar'))]));if(ok!=true)return;try{await supabase.from('products').delete().eq('id',p['id']).eq('store_id',store!['id']);final path=p['image_path']?.toString();if(path!=null&&path.isNotEmpty)await supabase.storage.from(storeMediaBucket).remove([path]);await load();if(mounted)_msg(context,'Producto eliminado.');}catch(_){if(mounted)_msg(context,'No se pudo eliminar el producto.');}}
  @override Widget build(BuildContext context){if(widget.session==null)return _Empty(Icons.lock_outline,'Accede a tu cuenta','Inicia sesión para administrar tu negocio.',action:'Iniciar sesión',onPressed:widget.onSignIn);if(loading)return const Center(child:CircularProgressIndicator());if(store==null)return ListView(padding:const EdgeInsets.all(18),children:[const _Heading('Crea tu tienda','Tu negocio tendrá su propio espacio en CubaRed.'),const SizedBox(height:14),_StoreForm(name:name,description:description,email:email,whatsapp:whatsapp,municipality:municipality,province:province,onProvince:(v)=>setState(()=>province=v??'')),FilledButton(onPressed:busy?null:create,style:_primary(),child:Text(busy?'Creando…':'Crear mi tienda'))]);final url=publicImageUrl(store!['cover_image_path']?.toString());return RefreshIndicator(onRefresh:load,child:ListView(padding:const EdgeInsets.all(18),children:[const _Heading('Panel','Administra tu negocio desde CubaRed.'),const SizedBox(height:14),ClipRRect(borderRadius:BorderRadius.circular(15),child:AspectRatio(aspectRatio:16/8,child:url.isEmpty?const _Placeholder():Image.network(url,fit:BoxFit.cover))),const SizedBox(height:12),Text(store!['name'].toString(),style:TextStyle(fontSize:22,fontWeight:FontWeight.w800,color:Theme.of(context).colorScheme.onSurface)),Text((store!['municipality']??'').toString()+', '+(store!['province']??'').toString(),style:const TextStyle(color:Color(0xFF788597))),OutlinedButton.icon(onPressed:busy?null:cover,icon:const Icon(Icons.photo_camera_back),label:const Text('Editar tienda · Cambiar portada')),OutlinedButton.icon(onPressed:busy?null:()=>showModalBottomSheet<void>(context:context,isScrollControlled:true,useSafeArea:true,builder:(_)=>Padding(padding:EdgeInsets.fromLTRB(18,18,18,MediaQuery.of(context).viewInsets.bottom+18),child:ListView(shrinkWrap:true,children:[const Text('Editar información',style:TextStyle(fontWeight:FontWeight.w800,fontSize:18)),_StoreForm(name:name,description:description,email:email,whatsapp:whatsapp,municipality:municipality,province:province,onProvince:(v)=>setState(()=>province=v??'')),FilledButton(onPressed:busy?null:save,style:_primary(),child:const Text('Guardar cambios'))]))),icon:const Icon(Icons.edit),label:const Text('Editar datos del negocio')),const SizedBox(height:18),Row(children:[const Expanded(child:Text('Catálogo de productos',style:TextStyle(fontWeight:FontWeight.w800,fontSize:18,color:cubaBlueDeep))),Text(plan+' · '+products.length.toString()+'/'+limit.toString(),style:const TextStyle(fontSize:11,color:Color(0xFF748195)))]),LinearProgressIndicator(value:(products.length/limit).clamp(0.0,1.0),color:cubaRed,backgroundColor:cubaPaper),const SizedBox(height:10),FilledButton.icon(onPressed:busy||products.length>=limit?null:addProduct,style:_primary(),icon:const Icon(Icons.add),label:Text(products.length>=limit?'Límite alcanzado':'Añadir producto')),if(products.isEmpty)const _Empty(Icons.inventory_2,'Tu catálogo está vacío','Añade tu primer producto.')else ...products.map((p)=>_OwnerProduct(p,onDelete:()=>removeProduct(p),onEdit:()=>editProduct(p))),const SizedBox(height:16),_AssistantEntry(onSignIn:widget.onSignIn)]));}
}

class _StoreForm extends StatelessWidget{const _StoreForm({required this.name,required this.description,required this.email,required this.whatsapp,required this.municipality,required this.province,required this.onProvince});final TextEditingController name,description,email,whatsapp,municipality;final String province;final ValueChanged<String?> onProvince;@override Widget build(BuildContext context)=>Column(children:[TextField(controller:name,maxLength:100,decoration:const InputDecoration(labelText:'Nombre del negocio')),TextField(controller:description,minLines:2,maxLines:4,maxLength:1200,decoration:const InputDecoration(labelText:'Descripción')),DropdownButtonFormField<String>(value:province.isEmpty?null:province,decoration:const InputDecoration(labelText:'Provincia'),items:cubaProvinces.map((p)=>DropdownMenuItem(value:p,child:Text(p))).toList(),onChanged:onProvince),TextField(controller:municipality,decoration:const InputDecoration(labelText:'Municipio')),TextField(controller:whatsapp,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'WhatsApp')),TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Correo (opcional)'))]);}
class _OwnerProduct extends StatelessWidget{const _OwnerProduct(this.p,{required this.onDelete,required this.onEdit});final Map<String,dynamic> p;final VoidCallback onDelete,onEdit;@override Widget build(BuildContext context){final url=publicImageUrl(p['image_path']?.toString());return ListTile(contentPadding:const EdgeInsets.all(8),leading:SizedBox(width:58,height:58,child:url.isEmpty?const _Placeholder():ClipRRect(borderRadius:BorderRadius.circular(8),child:Image.network(url,fit:BoxFit.cover))),title:Text(p['name'].toString(),style:TextStyle(fontWeight:FontWeight.w800,color:Theme.of(context).colorScheme.onSurface)),subtitle:Text(p['price_label']?.toString()??'Consultar'),trailing:Wrap(spacing:0,children:[IconButton(tooltip:'Editar producto',onPressed:onEdit,icon:const Icon(Icons.edit_outlined,color:cubaBlue)),IconButton(tooltip:'Eliminar producto',onPressed:onDelete,icon:const Icon(Icons.delete_outline,color:cubaRed))]));}}
class _ProductRow extends StatelessWidget{const _ProductRow(this.p,{this.onAdd});final Map<String,dynamic> p;final VoidCallback? onAdd;@override Widget build(BuildContext context){final url=publicImageUrl(p['image_path']?.toString());return ListTile(contentPadding:const EdgeInsets.all(8),leading:SizedBox(width:62,height:62,child:url.isEmpty?const _Placeholder():ClipRRect(borderRadius:BorderRadius.circular(9),child:Image.network(url,fit:BoxFit.cover))),title:Text(p['name'].toString(),style:TextStyle(fontWeight:FontWeight.w800,color:Theme.of(context).colorScheme.onSurface)),subtitle:Text((p['price_label']??'Consultar').toString()+' · '+(p['description']??'').toString()),trailing:onAdd==null?null:IconButton(tooltip:'Añadir al carrito',onPressed:onAdd,icon:const Icon(Icons.add_shopping_cart_rounded,color:cubaBlue)));}}
class _ReviewRow extends StatelessWidget{const _ReviewRow(this.r);final Map<String,dynamic> r;@override Widget build(BuildContext context)=>Card(color:cubaPaper,elevation:0,child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(r['author_name']?.toString()??'Cliente',style:TextStyle(fontWeight:FontWeight.w800,color:Theme.of(context).colorScheme.onSurface)),Text('★'*((r['rating'] as num?)?.toInt()??0),style:const TextStyle(color:Color(0xFFE0A52C))),Text(r['comment']?.toString()??'')])));}

class _Plans extends StatelessWidget {
  const _Plans({required this.onSignIn});
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    const plans = [
      _PlanVisual(name: 'Gratis', code: 'gratis', price: 'Sin costo', capacity: 'Hasta 5 productos', accent: Color(0xFF718093), detail: 'Empieza a mostrar tu negocio en CubaRed.'),
      _PlanVisual(name: 'Básico', code: 'basico', price: '500 CUP', capacity: 'Hasta 20 productos', accent: cubaBlue, detail: 'Más espacio para ampliar tu catálogo.'),
      _PlanVisual(name: 'Pro', code: 'pro', price: '1 500 CUP', capacity: 'Hasta 45 productos', accent: Color(0xFF16865A), detail: 'Más capacidad para un negocio en crecimiento.'),
      _PlanVisual(name: 'Ultra', code: 'ultra', price: '2 500 CUP', capacity: 'Hasta 80 productos', accent: Color(0xFF7852B8), detail: 'La capacidad más amplia de los planes estándar.'),
      _PlanVisual(name: 'Socio', code: 'socio', price: 'A negociar', capacity: 'Capacidad personalizada', accent: Color(0xFFB88727), detail: 'Una tienda diseñada y adaptada a tu negocio.'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Heading('Planes CubaRed', 'Elige la capacidad que necesita tu negocio.'),
        const SizedBox(height: 14),
        ...plans.map((plan) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _PlanVisualCard(
                plan: plan,
                onPressed: plan.code == 'gratis'
                    ? null
                    : () => _request(context, plan.code, plan.name, onSignIn),
              ),
            )),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyPlanRequestsScreen())),
            icon: const Icon(Icons.receipt_long_rounded, size: 18),
            label: const Text('Mis solicitudes'),
          ),
        ),
      ],
    );
  }
}

class _PlanVisual {
  const _PlanVisual({
    required this.name,
    required this.code,
    required this.price,
    required this.capacity,
    required this.accent,
    required this.detail,
  });
  final String name, code, price, capacity, detail;
  final Color accent;
}

class _PlanVisualCard extends StatelessWidget {
  const _PlanVisualCard({required this.plan, required this.onPressed});
  final _PlanVisual plan;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isFree = plan.code == 'gratis';
    final isPartner = plan.code == 'socio';
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(.5)),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Color(0x0D123B70), blurRadius: 20, offset: Offset(0, 7)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 5, color: plan.accent),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 15, 15, 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(plan.name, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: plan.accent, letterSpacing: -0.3)),
                        ),
                        if (isFree)
                          _PlanPill(label: 'INCLUIDO', color: plan.accent)
                        else if (isPartner)
                          _PlanPill(label: 'PERSONALIZADO', color: plan.accent),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(plan.price, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface, letterSpacing: -0.7)),
                        if (!isFree && !isPartner) const Padding(
                          padding: EdgeInsets.only(left: 5),
                          child: Text('/ mes', style: TextStyle(fontSize: 11, color: Color(0xFF8290A0))),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(plan.capacity, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary)),
                    const SizedBox(height: 5),
                    Text(plan.detail, style: TextStyle(fontSize: 11, height: 1.45, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    if (!isFree) ...[
                      const SizedBox(height: 13),
                      SizedBox(
                        height: 39,
                        child: FilledButton(
                          onPressed: onPressed,
                          style: FilledButton.styleFrom(
                            backgroundColor: plan.accent,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 17),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                          ),
                          child: Text(isPartner ? 'Ser Socio' : 'Elegir plan', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanPill extends StatelessWidget {
  const _PlanPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(6)),
        child: Text(label, style: TextStyle(fontSize: 8, letterSpacing: 0.5, fontWeight: FontWeight.w800, color: color)),
      );
}

Future<void> _request(BuildContext context,String code,String label,VoidCallback signIn)async{
  if(supabase.auth.currentUser==null){signIn();_msg(context,'Inicia sesión para solicitar un plan.');return;}
  const prices={'basico':500,'pro':1500,'ultra':2500};const discounts={1:0,2:5,3:7,6:10,12:12};
  const capacities={'basico':'Hasta 20 productos','pro':'Hasta 45 productos','ultra':'Hasta 80 productos','socio':'Capacidad personalizada'};
  const benefits={'basico':['Todo lo incluido en Gratis','Hasta 20 productos publicados','Opciones adicionales para tu tienda'],'pro':['Todo lo incluido en Básico','Hasta 45 productos publicados','Herramientas adicionales de gestión'],'ultra':['Todo lo incluido en Pro','Hasta 80 productos publicados','Opciones avanzadas de diseño'],'socio':['Tienda diseñada a tu estilo','Diseño adaptado a tu negocio','Verificación de CubaRed','Capacidad y presupuesto negociables']};
  var months=1;
  final chosen=await showDialog<int>(context:context,builder:(dialog)=>StatefulBuilder(builder:(context,setDialog){
    final base=prices[code];final discount=discounts[months]??0;final total=base==null?null:(base*months*(100-discount)/100).round();
    String money(int value){final digits=value.toString();final out=StringBuffer();for(var i=0;i<digits.length;i++){if(i>0&&(digits.length-i)%3==0)out.write(' ');out.write(digits[i]);}return out.toString()+' CUP';}
    return AlertDialog(title:Text(code=='socio'?'Ser Socio':'Plan '+label),content:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
      Text(capacities[code]??'',style:const TextStyle(fontWeight:FontWeight.w700,color:cubaBlue)),const SizedBox(height:10),
      ...(benefits[code]??[]).map((v)=>Padding(padding:const EdgeInsets.only(bottom:5),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[const Icon(Icons.check_circle_outline,color:cubaBlue,size:17),const SizedBox(width:7),Expanded(child:Text(v,style:const TextStyle(fontSize:12)))]))),
      const SizedBox(height:12),
      DropdownButtonFormField<int>(value:months,decoration:const InputDecoration(labelText:'Duración de la suscripción'),items:[1,2,3,6,12].map((v)=>DropdownMenuItem(value:v,child:Text(v.toString()+' meses'))).toList(),onChanged:(v)=>setDialog(()=>months=v??1)),
      const SizedBox(height:12),_PlanQuoteLine(label:'Precio mensual',value:base==null?'A negociar':money(base)),_PlanQuoteLine(label:'Descuento',value:base==null?'A negociar':'$discount %'),_PlanQuoteLine(label:'Total',value:total==null?'A confirmar':money(total),emphasize:true),
      const Divider(height:22),const Text('Transferencia en CUP',style:TextStyle(fontWeight:FontWeight.w800,color:cubaBlueDeep)),const SizedBox(height:6),
      const Text('Tarjeta xxxxxxxxxxx\nNúmero a confirmar\nTitular Xxxxx',style:TextStyle(fontSize:12,height:1.6,color:Color(0xFF637184))),
      if(code=='socio')const Padding(padding:EdgeInsets.only(top:8),child:Text('El presupuesto y las condiciones se acuerdan directamente con CubaRed.',style:TextStyle(fontSize:12,color:Color(0xFF637184))))
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(dialog,months),style:_primary(),child:const Text('Solicitar plan'))]);
  }));
  if(chosen==null||!context.mounted)return;
  try{final u=supabase.auth.currentUser!;final profile=await supabase.from('profiles').select('display_name').eq('id',u.id).maybeSingle();final req=await supabase.from('plan_requests').insert({'user_id':u.id,'plan_code':code,'duration_months':chosen,'payment_method':'transferencia','customer_name':profile?['display_name']??u.userMetadata?['display_name']??u.email?.split('@').first??'Cliente','customer_email':u.email??''}).select('id').single();if(context.mounted)Navigator.push(context,MaterialPageRoute(builder:(_)=>PlanChatScreen(id:req['id'].toString(),label:label)));}catch(_){if(context.mounted)_msg(context,'No se pudo crear la solicitud.');}
}
class _PlanQuoteLine extends StatelessWidget{const _PlanQuoteLine({required this.label,required this.value,this.emphasize=false});final String label,value;final bool emphasize;@override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.symmetric(vertical:3),child:Row(children:[Expanded(child:Text(label,style:TextStyle(fontSize:13,fontWeight:emphasize?FontWeight.w800:FontWeight.w400,color:emphasize?cubaBlueDeep:const Color(0xFF637184)))),Text(value,style:TextStyle(fontSize:13,fontWeight:FontWeight.w800,color:emphasize?cubaRed:cubaBlueDeep))]));}

class MyPlanRequestsScreen extends StatelessWidget {
  const MyPlanRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;
    if (user == null) {
      return const Scaffold(body: _Empty(Icons.lock, 'Inicia sesión', 'Necesitas una cuenta.'));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Mis solicitudes')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: supabase
            .from('plan_requests')
            .select('id,plan_code,status,duration_months')
            .eq('user_id', user.id)
            .order('created_at', ascending: false),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snapshot.data ?? [];
          if (rows.isEmpty) {
            return const _Empty(Icons.receipt_long, 'Sin solicitudes', 'Cuando solicites un plan aparecerá aquí.');
          }
          return ListView(
            children: rows.map((request) {
              final label = request['plan_code'].toString();
              return ListTile(
                title: Text('Plan ' + label),
                subtitle: Text(request['status'].toString() + ' · ' + request['duration_months'].toString() + ' meses'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PlanChatScreen(id: request['id'].toString(), label: label),
                    ),
                  );
                },
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class PlanChatScreen extends StatefulWidget {
  const PlanChatScreen({required this.id, required this.label, super.key});
  final String id, label;
  @override
  State<PlanChatScreen> createState() => _PlanChatScreenState();
}

class _PlanChatScreenState extends State<PlanChatScreen> {
  final input = TextEditingController();
  List<Map<String, dynamic>> messages = [];
  Map<String,dynamic>? requestDetails;
  bool busy = false, loading = true;

  @override
  void initState() {
    super.initState();
    loadMessages();
    loadRequestDetails();
  }

  Future<void> loadRequestDetails() async {
    try {
      final row = await supabase.from('plan_requests').select('plan_code,status,duration_months,discount_percent,total_cup,payment_card_label,payment_number_label,payment_holder_label').eq('id', widget.id).maybeSingle();
      if (mounted && row != null) setState(() => requestDetails = row);
    } catch (_) {}
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> loadMessages() async {
    try {
      final rows = await supabase
          .from('plan_chat_messages')
          .select('id,sender_id,body,created_at')
          .eq('request_id', widget.id)
          .order('created_at', ascending: true);
      if (mounted) setState(() { messages = List<Map<String, dynamic>>.from(rows); loading = false; });
    } catch (_) {
      if (mounted) setState(() { loading = false; });
    }
  }

  Future<void> send() async {
    final text = input.text.trim();
    final user = supabase.auth.currentUser;
    if (text.isEmpty || user == null || busy) return;
    setState(() { busy = true; });
    try {
      await supabase.from('plan_chat_messages').insert({
        'request_id': widget.id,
        'sender_id': user.id,
        'body': text,
      });
      input.clear();
      await loadMessages();
    } catch (_) {
      if (mounted) _msg(context, 'No se pudo enviar el mensaje.');
    } finally {
      if (mounted) setState(() { busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('Solicitud · ' + widget.label),
      actions: [IconButton(onPressed: () { loadRequestDetails(); loadMessages(); }, icon: const Icon(Icons.refresh_rounded))],
    ),
    body: Column(children: [
      if (requestDetails != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Card(color: Theme.of(context).colorScheme.surfaceContainerHighest, elevation: 0, child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Estado: '+({'pending':'Pendiente','in_progress':'En gestión','approved':'Aprobada','rejected':'No aprobada','closed':'Cerrada','completed':'Completada'}[requestDetails!['status']]??requestDetails!['status']).toString(),style:const TextStyle(fontWeight:FontWeight.w800,color:cubaBlueDeep)),
              const SizedBox(height:4),
              Text('Duración: ${requestDetails!['duration_months']} mes(es) · Descuento: ${requestDetails!['discount_percent']??0} %',style:const TextStyle(fontSize:12,color:Color(0xFF637184))),
              Text(requestDetails!['total_cup']==null?'Total: presupuesto a negociar':'Total: ${requestDetails!['total_cup']} CUP',style:const TextStyle(fontWeight:FontWeight.w800,color:cubaBlue)),
              const Divider(height:14),
              const Text('Datos para transferencia CUP',style:TextStyle(fontWeight:FontWeight.w800,color:cubaBlueDeep)),
              Text('${requestDetails!['payment_card_label']??'Tarjeta xxxxxxxxxxx'}\n${requestDetails!['payment_number_label']??'Número a confirmar'}\n${requestDetails!['payment_holder_label']??'Titular Xxxxx'}',style:const TextStyle(fontSize:12,height:1.5,color:Color(0xFF637184))),
            ]),
          )),
        ),
      Expanded(
        child: RefreshIndicator(
          onRefresh: loadMessages,
          child: loading
              ? ListView(children: [const SizedBox(height: 220), Center(child: CircularProgressIndicator())])
              : messages.isEmpty
                  ? ListView(children: const [SizedBox(height: 160), _Empty(Icons.chat_bubble_outline, 'Chat de tu solicitud', 'Puedes escribir aquí al equipo de CubaRed.')])
                  : ListView(
                      padding: const EdgeInsets.all(14),
                      children: messages.map((message) {
                        final mine = message['sender_id'] == supabase.auth.currentUser?.id;
                        return Align(
                          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 9),
                            padding: const EdgeInsets.all(12),
                            constraints: const BoxConstraints(maxWidth: 300),
                            decoration: BoxDecoration(
                              color: mine ? const Color(0xFFEAF1F9) : cubaPaper,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(message['body'].toString()),
                              const SizedBox(height: 3),
                              Text(mine ? 'Tú' : 'Soporte CubaRed', style: const TextStyle(fontSize: 10, color: Color(0xFF748195))),
                            ]),
                          ),
                        );
                      }).toList(),
                    ),
        ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            Expanded(child: TextField(controller: input, minLines: 1, maxLines: 4, decoration: const InputDecoration(hintText: 'Escribe un mensaje…'))),
            IconButton.filled(onPressed: busy ? null : send, icon: const Icon(Icons.send)),
          ]),
        ),
      ),
    ]),
  );
}

class AdminHubScreen extends StatefulWidget{
  const AdminHubScreen({required this.session,super.key});
  final Session? session;
  @override State<AdminHubScreen> createState()=>_AdminHubScreenState();
}
class _AdminHubScreenState extends State<AdminHubScreen>{
  int tab=0;bool loading=true;String search='';final searchController=TextEditingController();
  List<Map<String,dynamic>> requests=[],users=[];
  bool get isAdmin=>widget.session?.user.appMetadata['role']=='admin';
  @override void initState(){super.initState();searchController.addListener(()=>setState(()=>search=searchController.text.toLowerCase().trim()));if(isAdmin)load();}
  @override void didUpdateWidget(covariant AdminHubScreen old){super.didUpdateWidget(old);if(old.session?.user.id!=widget.session?.user.id||old.session?.user.appMetadata['role']!=widget.session?.user.appMetadata['role']){if(isAdmin)load();}}
  @override void dispose(){searchController.dispose();super.dispose();}
  Future<void> load()async{if(!isAdmin){if(mounted)setState(()=>loading=false);return;}if(mounted)setState(()=>loading=true);await Future.wait([loadRequests(),loadUsers()]);if(mounted)setState(()=>loading=false);}
  Future<void> loadRequests()async{try{final rows=await supabase.from('plan_requests').select('id,user_id,plan_code,status,duration_months,discount_percent,total_cup,customer_name,customer_email,created_at').order('created_at',ascending:false);requests=List<Map<String,dynamic>>.from(rows);}catch(_){}}
  Future<void> loadUsers()async{try{final rows=await supabase.rpc('admin_list_users');users=List<Map<String,dynamic>>.from(rows as List);}catch(_){}}
  @override Widget build(BuildContext context){if(!isAdmin)return const _Empty(Icons.lock_outline,'Acceso restringido','Esta sección está disponible solo para administradores.');final pending=requests.where((r)=>r['status']=='pending').length;final active=requests.where((r)=>r['status']=='in_progress').length;final filtered=users.where((u)=>[u['display_name'],u['email'],u['phone']].any((v)=>v.toString().toLowerCase().contains(search))).toList();return RefreshIndicator(onRefresh:load,child:ListView(padding:const EdgeInsets.all(18),children:[
    Row(children:[const Expanded(child:_Heading('Administración','Control de solicitudes y usuarios de CubaRed.')),IconButton(onPressed:loading?null:load,icon:const Icon(Icons.refresh_rounded))]),
    const SizedBox(height:14),Row(children:[Expanded(child:_AdminStat(label:'Solicitudes',value:requests.length.toString())),const SizedBox(width:8),Expanded(child:_AdminStat(label:'Pendientes',value:pending.toString())),const SizedBox(width:8),Expanded(child:_AdminStat(label:'En gestión',value:active.toString()))]),
    const SizedBox(height:16),SegmentedButton<int>(segments:const [ButtonSegment(value:0,label:Text('Solicitudes'),icon:Icon(Icons.receipt_long)),ButtonSegment(value:1,label:Text('Usuarios'),icon:Icon(Icons.people_outline))],selected:{tab},onSelectionChanged:(v)=>setState(()=>tab=v.first)),
    const SizedBox(height:12),
    if(loading)const Padding(padding:EdgeInsets.all(32),child:Center(child:CircularProgressIndicator()))
    else if(tab==0)...[
      if(requests.isEmpty)const _Empty(Icons.inbox_outlined,'Sin solicitudes','Cuando un negocio solicite un plan, aparecerá aquí.')
      else ...requests.map((r){final plan=({'basico':'Básico','pro':'Pro','ultra':'Ultra','socio':'Socio'}[r['plan_code']]??r['plan_code']).toString();final status=({'pending':'Pendiente','in_progress':'En gestión','approved':'Aprobada','rejected':'No aprobada','closed':'Cerrada','completed':'Completada'}[r['status']]??r['status']).toString();final total=r['total_cup']==null?'Presupuesto a negociar':'${r['total_cup']} CUP';return Card(elevation:0,child:ListTile(title:Text(r['customer_name']?.toString()??r['customer_email']?.toString()??'Cliente',style:const TextStyle(fontWeight:FontWeight.w800,color:cubaBlueDeep)),subtitle:Text('$plan · ${r['duration_months']} mes(es) · $total\n$status'),isThreeLine:true,trailing:const Icon(Icons.chevron_right),onTap:()=>showModalBottomSheet<void>(context:context,isScrollControlled:true,useSafeArea:true,builder:(_)=>_AdminRequestConversation(request:r))));})
    ]else...[
      TextField(controller:searchController,decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Buscar nombre, correo o teléfono')),
      const SizedBox(height:8),
      if(filtered.isEmpty)const _Empty(Icons.people_outline,'Sin usuarios','No hay usuarios que coincidan con la búsqueda.')
      else ...filtered.map((u){final name=u['display_name']?.toString()??u['email']?.toString().split('@').first??'Usuario';return Card(elevation:0,child:ListTile(leading:CircleAvatar(backgroundColor:const Color(0xFFEAF1F9),child:Text(name.isEmpty?'U':name[0].toUpperCase(),style:const TextStyle(color:cubaBlue))),title:Text(name,style:const TextStyle(fontWeight:FontWeight.w800,color:cubaBlueDeep)),subtitle:Text('${u['email']??'Sin correo'}\nTiendas: ${u['store_count']??0} · ${u['published_store_count']??0} publicadas'),isThreeLine:true));})
    ]
  ]));}
}
class _AdminStat extends StatelessWidget{const _AdminStat({required this.label,required this.value});final String label,value;@override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:cubaPaper,borderRadius:BorderRadius.circular(13)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(fontSize:11,color:Color(0xFF748195))),Text(value,style:const TextStyle(fontSize:21,fontWeight:FontWeight.w800,color:cubaBlueDeep))]));}
class _AdminRequestConversation extends StatefulWidget{const _AdminRequestConversation({required this.request});final Map<String,dynamic> request;@override State<_AdminRequestConversation> createState()=>_AdminRequestConversationState();}
class _AdminRequestConversationState extends State<_AdminRequestConversation>{
  final input=TextEditingController();List<Map<String,dynamic>> messages=[];bool loading=true,busy=false;late String status;
  @override void initState(){super.initState();status=widget.request['status'].toString();load();}
  @override void dispose(){input.dispose();super.dispose();}
  Future<void> load()async{try{final rows=await supabase.from('plan_chat_messages').select('id,sender_id,body,created_at').eq('request_id',widget.request['id']).order('created_at',ascending:true);if(mounted)setState((){messages=List<Map<String,dynamic>>.from(rows);loading=false;});}catch(_){if(mounted)setState(()=>loading=false);}}
  Future<void> send()async{final body=input.text.trim();final user=supabase.auth.currentUser;if(body.isEmpty||user==null||busy)return;setState(()=>busy=true);try{await supabase.from('plan_chat_messages').insert({'request_id':widget.request['id'],'sender_id':user.id,'body':body});input.clear();await load();}catch(_){if(mounted)_msg(context,'No se pudo enviar el mensaje.');}finally{if(mounted)setState(()=>busy=false);}}
  Future<void> updateStatus(String next)async{setState(()=>busy=true);try{final row=await supabase.from('plan_requests').update({'status':next,'updated_at':DateTime.now().toUtc().toIso8601String()}).eq('id',widget.request['id']).select('id').maybeSingle();if(row==null)throw Exception();setState(()=>status=next);if(mounted)_msg(context,'Estado actualizado.');}catch(_){if(mounted)_msg(context,'No se pudo actualizar el estado.');}finally{if(mounted)setState(()=>busy=false);}}
  @override Widget build(BuildContext context){final r=widget.request;final title=r['customer_name']?.toString()??r['customer_email']?.toString()??'Cliente';final plan=({'basico':'Básico','pro':'Pro','ultra':'Ultra','socio':'Socio'}[r['plan_code']]??r['plan_code']).toString();return DraggableScrollableSheet(initialChildSize:.92,minChildSize:.65,maxChildSize:.98,expand:false,builder:(context,scroll)=>Material(color:Theme.of(context).colorScheme.surface,borderRadius:const BorderRadius.vertical(top:Radius.circular(20)),child:Column(children:[
    Padding(padding:const EdgeInsets.fromLTRB(18,16,12,8),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w800,color:cubaBlueDeep)),Text('$plan · ${r['duration_months']} mes(es) · ${r['total_cup']==null?'A negociar':'${r['total_cup']} CUP'} · Descuento ${r['discount_percent']??0}%',style:const TextStyle(fontSize:11,color:Color(0xFF748195)))])),IconButton(onPressed:load,icon:const Icon(Icons.refresh))])),
    Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Row(children:[Expanded(child:DropdownButtonFormField<String>(value:status,decoration:const InputDecoration(labelText:'Estado'),items:const [DropdownMenuItem(value:'pending',child:Text('Pendiente')),DropdownMenuItem(value:'in_progress',child:Text('En gestión')),DropdownMenuItem(value:'approved',child:Text('Aprobada')),DropdownMenuItem(value:'rejected',child:Text('No aprobada')),DropdownMenuItem(value:'closed',child:Text('Cerrada')),DropdownMenuItem(value:'completed',child:Text('Completada'))],onChanged:busy?null:(v){if(v!=null)updateStatus(v);})),const SizedBox(width:8),FilledButton(onPressed:busy||status=='approved'?null:()=>updateStatus('approved'),style:_primary(),child:const Text('Aprobar'))])),
    const Divider(height:18),Expanded(child:loading?const Center(child:CircularProgressIndicator()):ListView(controller:scroll,padding:const EdgeInsets.all(14),children:messages.isEmpty?[const _Empty(Icons.chat_bubble_outline,'Conversación nueva','Escribe para responder al negocio.')]:messages.map((m){final mine=m['sender_id']==supabase.auth.currentUser?.id;return Align(alignment:mine?Alignment.centerRight:Alignment.centerLeft,child:Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(12),constraints:const BoxConstraints(maxWidth:300),decoration:BoxDecoration(color:mine?const Color(0xFFEAF1F9):cubaPaper,borderRadius:BorderRadius.circular(13)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(m['body'].toString()),Text(mine?'Tú':'Cliente',style:const TextStyle(fontSize:10,color:Color(0xFF748195)))])));}).toList())),
    SafeArea(top:false,child:Padding(padding:const EdgeInsets.all(10),child:Row(children:[Expanded(child:TextField(controller:input,minLines:1,maxLines:4,decoration:const InputDecoration(hintText:'Responder al negocio…'))),IconButton.filled(onPressed:busy?null:send,icon:const Icon(Icons.send))])))
  ])));}
}
class _PlatformReviews extends StatefulWidget{const _PlatformReviews({required this.onSignIn});final VoidCallback onSignIn;@override State<_PlatformReviews> createState()=>_PlatformReviewsState();}
class _PlatformReviewsState extends State<_PlatformReviews>{final comment=TextEditingController();int rating=5;bool loading=true,sending=false,allowed=true;List<Map<String,dynamic>> rows=[];@override void initState(){super.initState();load();}@override void dispose(){comment.dispose();super.dispose();}
Future<void> load()async{try{final data=await supabase.from('platform_reviews').select('id,author_name,rating,comment,created_at').order('created_at',ascending:false).limit(6);var can=true;final u=supabase.auth.currentUser;if(u!=null){final last=await supabase.from('platform_reviews').select('created_at').eq('user_id',u.id).order('created_at',ascending:false).limit(1).maybeSingle();if(last!=null){final date=DateTime.tryParse(last['created_at'].toString());can=date==null||DateTime.now().difference(date).inDays>=7;}}if(mounted)setState(() { rows=List<Map<String,dynamic>>.from(data); allowed=can; loading=false; });}catch(_){if(mounted)setState(()=>loading=false);}}
Future<void> submit()async{final u=supabase.auth.currentUser;if(u==null){widget.onSignIn();return;}final text=comment.text.trim();if(text.length<10||text.length>500){_msg(context,'La reseña debe tener entre 10 y 500 caracteres.');return;}setState(()=>sending=true);try{await supabase.from('platform_reviews').insert({'rating':rating,'comment':text});comment.clear();await load();if(mounted)_msg(context,'Gracias por compartir tu opinión.');}catch(_){if(mounted)_msg(context,'No se pudo publicar. Puede que ya hayas compartido una reseña recientemente.');}finally{if(mounted)setState(()=>sending=false);}}
@override Widget build(BuildContext context){final signed=supabase.auth.currentUser!=null;return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const _Heading('Referencias de CubaRed','Opiniones de nuestra comunidad.'),if(signed&&allowed)Container(margin:const EdgeInsets.only(top:10),padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(14)),child:Column(children:[DropdownButtonFormField<int>(value:rating,decoration:const InputDecoration(labelText:'Valoración'),items:[5,4,3,2,1].map((v)=>DropdownMenuItem(value:v,child:Text(List.filled(v,'★').join()))).toList(),onChanged:(v)=>setState(()=>rating=v??5)),TextField(controller:comment,minLines:3,maxLines:5,maxLength:500,decoration:const InputDecoration(labelText:'Tu reseña')),FilledButton(onPressed:sending?null:submit,style:_primary(),child:Text(sending?'Publicando…':'Publicar reseña'))]))else if(!signed)TextButton(onPressed:widget.onSignIn,child:const Text('Inicia sesión para dejar una reseña')),if(loading)const Center(child:CircularProgressIndicator())else ...rows.map((r)=>_ReviewRow(r))]);}}

class _AssistantEntry extends StatelessWidget{const _AssistantEntry({required this.onSignIn});final VoidCallback onSignIn;@override Widget build(BuildContext context)=>Card(color:Theme.of(context).colorScheme.surfaceContainerHighest,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16),side:BorderSide(color:Theme.of(context).dividerColor.withOpacity(.45))),child:ListTile(leading:const CircleAvatar(backgroundColor:cubaBlue,child:Icon(Icons.auto_awesome,color:Colors.white)),title:Text('Asistente de CubaRed',style:TextStyle(fontWeight:FontWeight.w800,color:Theme.of(context).colorScheme.onSurface)),subtitle:Text('Resuelve dudas sobre la plataforma.',style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant)),trailing:const Icon(Icons.arrow_forward_ios,size:14),onTap:(){if(supabase.auth.currentUser==null){onSignIn();_msg(context,'Inicia sesión para utilizar el asistente.');}else{Navigator.push(context,MaterialPageRoute(builder:(_)=>const CubaRedAssistantScreen()));}}));}
class _CubaRedAssistantBrand extends StatelessWidget {
  const _CubaRedAssistantBrand({super.key});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 29, height: 29, decoration: BoxDecoration(color: cubaBlue, borderRadius: BorderRadius.circular(9)),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 3, height: 11, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 2),
        Container(width: 3, height: 17, decoration: BoxDecoration(color: const Color(0xFFE84A57), borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 2),
        Container(width: 3, height: 8, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(3))),
      ]),
    ),
    const SizedBox(width: 9),
    const Text.rich(TextSpan(style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -.8, color: cubaBlue),
      children: [TextSpan(text: 'Cuba'), TextSpan(text: 'Red', style: TextStyle(color: cubaRed))])),
  ]);
}

class CubaRedAssistantScreen extends StatefulWidget{const CubaRedAssistantScreen({super.key});@override State<CubaRedAssistantScreen> createState()=>_CubaRedAssistantScreenState();}
class _CubaRedAssistantScreenState extends State<CubaRedAssistantScreen>{
  final input=TextEditingController();
  final scroll=ScrollController();
  final messages=<Map<String,dynamic>>[{'text':'¡Hola! Soy el Asistente de CubaRed. Puedo orientarte sobre la plataforma.','mine':false}];
  final history=<Map<String,String>>[];
  bool busy=false;
  @override void dispose(){input.dispose();scroll.dispose();super.dispose();}
  Future<void> send()async{
    final text=input.text.trim();if(text.isEmpty||busy)return;
    setState((){messages.add({'text':text,'mine':true});input.clear();busy=true;});
    try{
      final response=await supabase.functions.invoke('cubared-assistant',body:{'message':text,'history':history.take(8).toList()});
      final data=response.data;if(data is! Map||data['answer']==null)throw Exception();
      final answer=data['answer'].toString();history.add({'role':'user','text':text});history.add({'role':'model','text':answer});
      if(mounted)setState(()=>messages.add({'text':answer,'mine':false}));
    }catch(_){if(mounted)setState(()=>messages.add({'text':'No pude conectar ahora. Inténtalo de nuevo.','mine':false}));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    return Scaffold(
      appBar:AppBar(title:const _CubaRedAssistantBrand(),actions:[IconButton(onPressed:() async {
        final next=cubaThemeMode.value==ThemeMode.dark?ThemeMode.light:ThemeMode.dark;
        cubaThemeMode.value=next;
        final prefs=await SharedPreferences.getInstance();
        await prefs.setString('cubared-theme',next==ThemeMode.dark?'dark':'light');
      },icon:Icon(Theme.of(context).brightness==Brightness.dark?Icons.light_mode_outlined:Icons.dark_mode_outlined))]),
      body:Column(children:[
        Expanded(child:ListView(controller:scroll,padding:const EdgeInsets.fromLTRB(16,16,16,20),children:[
          ...messages.map((m){final mine=m['mine']==true;return Align(alignment:mine?Alignment.centerRight:Alignment.centerLeft,child:Container(margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(14),constraints:const BoxConstraints(maxWidth:320),decoration:BoxDecoration(color:mine?(Theme.of(context).brightness==Brightness.dark?const Color(0xFF263D58):const Color(0xFFEAF1F9)):colors.surfaceContainerHighest,borderRadius:BorderRadius.circular(15),border:Border.all(color:Theme.of(context).dividerColor.withOpacity(.35))),child:Text(m['text'].toString(),style:TextStyle(color:colors.onSurface,height:1.5))));}),
          if(busy)Align(alignment:Alignment.centerLeft,child:Chip(label:Text('Escribiendo…',style:TextStyle(color:colors.onSurfaceVariant)))),
        ])),
        SafeArea(top:false,child:Padding(padding:const EdgeInsets.fromLTRB(12,8,12,12),child:Row(children:[
          Expanded(child:TextField(controller:input,minLines:1,maxLines:4,onSubmitted:(_)=>send(),decoration:const InputDecoration(hintText:'Pregúntale a CubaRed…'))),
          const SizedBox(width:8),IconButton.filled(onPressed:busy?null:send,icon:const Icon(Icons.send)),
        ]))),
      ]),
    );
  }
}

class _Heading extends StatelessWidget{const _Heading(this.title,this.subtitle);final String title,subtitle;@override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:TextStyle(fontSize:23,fontWeight:FontWeight.w800,color:Theme.of(context).colorScheme.onSurface,letterSpacing:-.6)),Text(subtitle,style:TextStyle(fontSize:12,color:Theme.of(context).colorScheme.onSurfaceVariant))]);}
class _Feature extends StatelessWidget{const _Feature(this.icon,this.title,this.description);final IconData icon;final String title,description;@override Widget build(BuildContext context)=>ListTile(leading:CircleAvatar(backgroundColor:Theme.of(context).colorScheme.surfaceContainerHighest,child:Icon(icon,color:Theme.of(context).colorScheme.primary)),title:Text(title,style:TextStyle(fontWeight:FontWeight.w800,color:Theme.of(context).colorScheme.onSurface)),subtitle:Text(description,style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant)));}
class _Empty extends StatelessWidget{const _Empty(this.icon,this.title,this.message,{this.action,this.onPressed});final IconData icon;final String title,message;final String? action;final VoidCallback? onPressed;@override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.all(18),child:Column(children:[Icon(icon,size:30,color:Theme.of(context).colorScheme.primary),Text(title,style:TextStyle(fontWeight:FontWeight.w800,color:Theme.of(context).colorScheme.onSurface)),Text(message,textAlign:TextAlign.center,style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant,fontSize:12)),if(action!=null&&onPressed!=null)TextButton(onPressed:onPressed,child:Text(action!))]));}
class _Placeholder extends StatelessWidget{const _Placeholder();@override Widget build(BuildContext context)=>Container(color:cubaPaper,alignment:Alignment.center,child:const Icon(Icons.storefront,color:cubaBlue,size:38));}
ButtonStyle _primary()=>FilledButton.styleFrom(backgroundColor:cubaBlue,foregroundColor:Colors.white,minimumSize:const Size.fromHeight(47),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)));
String _mime(String e)=>switch(e){'png'=>'image/png','webp'=>'image/webp','avif'=>'image/avif',_=>'image/jpeg'};
void _msg(BuildContext context,String text)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text)));
