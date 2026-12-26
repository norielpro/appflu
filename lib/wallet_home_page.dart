import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:share_plus/share_plus.dart';
import 'bank_card_model.dart';
import 'bank_card_form_page.dart';
import 'security_settings_page.dart';

class WalletHomePage extends StatefulWidget {
  const WalletHomePage({super.key});
  @override State<WalletHomePage> createState() => _WalletHomePageState();
}
class _WalletHomePageState extends State<WalletHomePage> {
  static const storage = FlutterSecureStorage();
  static const ink = Color(0xFF10253D);
  final pager = PageController();
  int page = 0;
  bool loading = true;
  final cards = <BankCardData>[];
  final docs = <String,List<Map<String,dynamic>>>{'identity':[],'health':[],'driving':[]};
  final keys = {'identity':'guardatos_identity_collection_v2','health':'guardatos_health_collection_v2','driving':'guardatos_driving_collection_v2'};
  final types = ['identity','health','driving'];
  final titles = ['Tarjetas','Identidad','Salud','Conducción'];
  @override void initState(){super.initState();load();}
  @override void dispose(){pager.dispose();super.dispose();}
  Future<void> load() async {
    try {
      final raw=await storage.read(key:'guardatos_bank_cards');
      if(raw!=null) cards.addAll((jsonDecode(raw) as List).map((e)=>BankCardData.fromJson(Map<String,dynamic>.from(e))));
      for(final t in types){final v=await storage.read(key:keys[t]!);if(v!=null)docs[t]!.addAll((jsonDecode(v) as List).map((e)=>Map<String,dynamic>.from(e)));}
    } catch(_){if(mounted)msg('No se pudieron cargar algunos datos.');}
    if(mounted)setState(()=>loading=false);
  }
  void msg(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));
  Future<void> saveCards()=>storage.write(key:'guardatos_bank_cards',value:jsonEncode(cards.map((e)=>e.toJson()).toList()));
  Future<void> saveDocs(String t)=>storage.write(key:keys[t]!,value:jsonEncode(docs[t]));
  void go(int i){setState(()=>page=i);pager.animateToPage(i,duration:const Duration(milliseconds:250),curve:Curves.easeOut);}
  Future<void> addCard() async {
    final v=await Navigator.push<BankCardData>(context,MaterialPageRoute(builder:(_)=>const BankCardFormPage()));
    if(v!=null&&mounted){setState(()=>cards.add(v));await saveCards();}
  }
  Future<void> editCard(BankCardData c) async {
    final v=await Navigator.push<BankCardData>(context,MaterialPageRoute(builder:(_)=>BankCardFormPage(card:c)));
    if(v!=null&&mounted){setState(()=>cards[cards.indexWhere((x)=>x.id==c.id)]=v);await saveCards();}
  }
  Future<bool> confirmDelete() async => await showDialog<bool>(context:context,builder:(d)=>AlertDialog(
    title:const Text('Eliminar documento'),content:const Text('Esta acción no se puede deshacer.'),
    actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Cancelar')),
    FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Eliminar'))]))??false;
  Future<void> addDoc(String t,{Map<String,dynamic>? old}) async {
    final v=await showModalBottomSheet<Map<String,dynamic>>(context:context,isScrollControlled:true,useSafeArea:true,backgroundColor:Colors.transparent,
      builder:(_)=>_DocForm(type:t,old:old));
    if(v==null||!mounted)return;
    if(old==null){v['id']=DateTime.now().microsecondsSinceEpoch.toString();setState(()=>docs[t]!.add(v));}
    else{final i=docs[t]!.indexWhere((e)=>e['id']==old['id']);if(i>=0)setState(()=>docs[t]![i]={...v,'id':old['id']});}
    await saveDocs(t);msg('Documento guardado.');
  }
  Color color(String t)=>t=='identity'?const Color(0xFF315E7C):t=='health'?const Color(0xFF367A58):const Color(0xFF95652F);
  String title(String t)=>t=='identity'?'Carnet de identidad':t=='health'?'Carnet de salud':'Licencia de conducción';
  String heading(String t,Map d)=>t=='driving'?(d['holder']??'Licencia').toString():(d['name']??title(t)).toString();
  String sub(String t,Map d)=>t=='identity'?'CI: ${d['number']??''}':t=='health'?' ${d['center']??'Centro no indicado'} · ${d['blood']??''}':'No. ${d['number']??''} · Categoría ${d['category']??'—'}';
  Map<String,String> labels(String t)=>t=='identity'?{'name':'Nombre','number':'Carnet de identidad','tomo':'Tomo','folio':'Folio','blood':'Grupo sanguíneo'}:
    t=='health'?{'name':'Nombre','center':'Centro de salud','doctor':'Consultorio / médico','blood':'Grupo sanguíneo','phone':'Teléfono emergencia','notes':'Notas'}:
    {'holder':'Titular','number':'Número de licencia','category':'Categoría','issued':'Expedición','expires':'Vencimiento','authority':'Autoridad'};
  Future<void> openDoc(String t,Map<String,dynamic> d) async {
    final text=StringBuffer('${title(t)}\n');
    for(final e in labels(t).entries){final v=(d[e.key]??'').toString().trim();if(v.isNotEmpty)text.writeln('${e.value}: $v');}
    await showModalBottomSheet<void>(context:context,useSafeArea:true,backgroundColor:Colors.transparent,
      builder:(ctx)=>Container(padding:const EdgeInsets.fromLTRB(22,18,22,28),
        decoration:const BoxDecoration(color:Colors.white,borderRadius:BorderRadius.vertical(top:Radius.circular(26))),
        child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(title(t),style:TextStyle(color:color(t),fontWeight:FontWeight.w900)),
          const SizedBox(height:8),Text(heading(t,d),style:const TextStyle(fontSize:21,fontWeight:FontWeight.w900,color:ink)),
          const SizedBox(height:12),
          ...labels(t).entries.where((e)=>(d[e.key]??'').toString().trim().isNotEmpty).map((e)=>Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[
            SizedBox(width:125,child:Text(e.value,style:const TextStyle(color:Colors.grey,fontSize:12))),
            Expanded(child:Text('${d[e.key]}',style:const TextStyle(color:ink,fontWeight:FontWeight.w700)))]))),
          const SizedBox(height:16),Wrap(spacing:8,children:[
            OutlinedButton.icon(onPressed:(){Navigator.pop(ctx);Share.share(text.toString(),subject:title(t));},icon:const Icon(Icons.share),label:const Text('Compartir')),
            OutlinedButton.icon(onPressed:(){Navigator.pop(ctx);addDoc(t,old:d);},icon:const Icon(Icons.edit),label:const Text('Editar')),
            FilledButton.tonalIcon(onPressed:()async{Navigator.pop(ctx);if(await confirmDelete()&&mounted){setState(()=>docs[t]!.removeWhere((e)=>e['id']==d['id']));await saveDocs(t);}},icon:const Icon(Icons.delete),label:const Text('Eliminar'))
          ])
        ])));
  }
  @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:Column(children:[
    Padding(padding:const EdgeInsets.fromLTRB(20,15,18,8),child:Row(children:[
      Container(width:44,height:44,decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF19B7A5),Color(0xFF087F88)]),borderRadius:BorderRadius.circular(14)),child:const Icon(Icons.shield,color:Colors.white)),
      const SizedBox(width:11),const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('GuarDatos',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900,color:ink)),Text('Tu cartera digital privada',style:TextStyle(fontSize:12,color:Colors.blueGrey))])),
      IconButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const SecuritySettingsPage())),icon:const Icon(Icons.settings_rounded))
    ])),
    Padding(padding:const EdgeInsets.fromLTRB(22,8,22,10),child:Row(children:[
      Expanded(child:Text(titles[page],style:const TextStyle(fontSize:27,fontWeight:FontWeight.w900,color:ink))),
      Text('${page==0?cards.length:docs[types[page-1]]!.length} guardados',style:const TextStyle(color:Colors.blueGrey,fontSize:12))
    ])),
    Expanded(child:loading?const Center(child:CircularProgressIndicator()):PageView(controller:pager,onPageChanged:(v)=>setState(()=>page=v),physics:const BouncingScrollPhysics(),children:[
      bankPage(),for(final t in types)docPage(t)
    ])),
    Padding(padding:const EdgeInsets.fromLTRB(8,7,8,9),child:Row(children:List.generate(4,(i){
      final icons=[Icons.credit_card,Icons.badge,Icons.health_and_safety,Icons.directions_car];
      return Expanded(child:InkWell(onTap:()=>go(i),child:Container(padding:const EdgeInsets.symmetric(vertical:9),decoration:BoxDecoration(color:page==i?const Color(0xFFE4F3F0):Colors.transparent,borderRadius:BorderRadius.circular(14)),child:Column(children:[
        Icon(icons[i],color:page==i?const Color(0xFF087F75):Colors.blueGrey),const SizedBox(height:3),
        Text(titles[i],style:TextStyle(fontSize:10,fontWeight:FontWeight.w800,color:page==i?const Color(0xFF087F75):Colors.blueGrey))
      ]))));
    })))
  ])));
  Widget bankPage()=>Column(children:[
    Expanded(child:cards.isEmpty?empty('Todavía no tienes tarjetas','Añade tu primera tarjeta bancaria.'):
      ListView.builder(padding:const EdgeInsets.all(18),itemCount:cards.length,itemBuilder:(_,i){
        final c=cards[i];return Padding(padding:const EdgeInsets.only(bottom:14),child:InkWell(onTap:()=>showModalBottomSheet(context:context,isScrollControlled:true,backgroundColor:Colors.transparent,builder:(_)=>_BankActions(card:c,onEdit:()=>editCard(c),onDelete:()async{if(await confirmDelete()&&mounted){setState(()=>cards.removeWhere((x)=>x.id==c.id));await saveCards();}})),
          child:Container(height:174,padding:const EdgeInsets.all(19),decoration:BoxDecoration(gradient:LinearGradient(colors:[c.start,c.end]),borderRadius:BorderRadius.circular(22),boxShadow:[BoxShadow(color:c.start.withOpacity(.18),blurRadius:15,offset:const Offset(0,7))]),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[const Icon(Icons.account_balance,color:Colors.white70),const SizedBox(width:8),Expanded(child:Text(c.bank,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900))),Text(c.currency,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900))]),
            const Spacer(),Text(c.displayNumber,style:const TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.w800,letterSpacing:1)),
            const Spacer(),Row(children:[Expanded(child:Text(c.owner.toUpperCase(),style:const TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.w800))),Text(c.product,style:const TextStyle(color:Colors.white70,fontSize:10))])
          ]))));
      })),
    addButton('Añadir tarjeta',addCard)
  ]);
  Widget docPage(String t)=>Column(children:[
    Expanded(child:docs[t]!.isEmpty?empty(t=='identity'?'Todavía no tienes carnés':t=='health'?'Todavía no tienes carnés de salud':'Todavía no tienes licencias','Tus documentos guardados aparecerán aquí en forma de tarjetas.'):
      ListView.builder(padding:const EdgeInsets.all(18),itemCount:docs[t]!.length,itemBuilder:(_,i){
        final d=docs[t]![i];final dark=color(t);final bg=t=='identity'?const Color(0xFFDCE8F0):t=='health'?const Color(0xFFDCEBDD):const Color(0xFFF1E2CB);
        return Padding(padding:const EdgeInsets.only(bottom:14),child:InkWell(onTap:()=>openDoc(t,d),borderRadius:BorderRadius.circular(20),child:Container(height:158,padding:const EdgeInsets.all(17),decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(20),border:Border.all(color:dark.withOpacity(.12)),boxShadow:[BoxShadow(color:dark.withOpacity(.08),blurRadius:12,offset:const Offset(0,5))]),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Icon(t=='identity'?Icons.badge:t=='health'?Icons.health_and_safety:Icons.directions_car,color:dark),const SizedBox(width:8),Expanded(child:Text(t=='identity'?'REPÚBLICA DE CUBA · IDENTIDAD':t=='health'?'CARNET DE SALUD':'LICENCIA DE CONDUCCIÓN',style:TextStyle(color:dark,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:.6))),Icon(Icons.more_horiz,color:dark)]),
          const Spacer(),Text(heading(t,d),maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:dark,fontSize:16,fontWeight:FontWeight.w900)),
          const SizedBox(height:5),Text(sub(t,d),maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:dark.withOpacity(.85),fontSize:11,fontWeight:FontWeight.w600)),
          const Spacer(),Text(t=='identity'?'DOCUMENTO PERSONAL':t=='health'?'INFORMACIÓN MÉDICA':'DOCUMENTO DE CONDUCCIÓN',style:TextStyle(color:dark.withOpacity(.7),fontSize:9,fontWeight:FontWeight.w900))
        ]))));
      })),
    addButton(t=='driving'?'Añadir licencia':'Añadir carné',()=>addDoc(t))
  ]);
  Widget empty(String h,String s)=>Center(child:Padding(padding:const EdgeInsets.all(30),child:Column(mainAxisSize:MainAxisSize.min,children:[
    const Icon(Icons.credit_card_off_rounded,size:46,color:Color(0xFFA0AAB7)),const SizedBox(height:13),
    Text(h,style:const TextStyle(color:ink,fontWeight:FontWeight.w900,fontSize:16)),const SizedBox(height:6),
    Text(s,textAlign:TextAlign.center,style:const TextStyle(color:Color(0xFF8793A2),fontSize:12))
  ])));
  Widget addButton(String label,VoidCallback fn)=>Padding(padding:const EdgeInsets.fromLTRB(20,8,20,14),child:SizedBox(width:190,height:48,child:FilledButton.icon(onPressed:fn,icon:const Icon(Icons.add),label:Text(label,style:const TextStyle(fontWeight:FontWeight.w800)),style:FilledButton.styleFrom(backgroundColor:ink,foregroundColor:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15))))));
}

class _BankActions extends StatelessWidget {
  const _BankActions({required this.card,required this.onEdit,required this.onDelete});
  final BankCardData card;final VoidCallback onEdit;final VoidCallback onDelete;
  @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(22),decoration:const BoxDecoration(color:Colors.white,borderRadius:BorderRadius.vertical(top:Radius.circular(26))),child:Column(mainAxisSize:MainAxisSize.min,children:[
    Text(card.bank,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:18)),Text(card.displayNumber),
    ListTile(leading:const Icon(Icons.copy),title:const Text('Copiar número'),onTap:(){Clipboard.setData(ClipboardData(text:card.number));Navigator.pop(context);}),
    ListTile(leading:const Icon(Icons.share),title:const Text('Compartir tarjeta'),onTap:(){Share.share('${card.bank} · ${card.currency}\n${card.displayNumber}\nTitular: ${card.owner}\nTeléfono: ${card.phone}');Navigator.pop(context);}),
    ListTile(leading:const Icon(Icons.edit),title:const Text('Editar'),onTap:(){Navigator.pop(context);onEdit();}),
    ListTile(leading:const Icon(Icons.delete_outline),title:const Text('Eliminar'),onTap:(){Navigator.pop(context);onDelete();})
  ]));
}

class _DocForm extends StatefulWidget {
  const _DocForm({required this.type,this.old});
  final String type;final Map<String,dynamic>? old;
  @override State<_DocForm> createState()=>_DocFormState();
}
class _DocFormState extends State<_DocForm>{
  final form=GlobalKey<FormState>();final c=<String,TextEditingController>{};String? blood,category;
  bool get id=>widget.type=='identity';bool get health=>widget.type=='health';
  Color get accent=>id?const Color(0xFF315E7C):health?const Color(0xFF367A58):const Color(0xFF95652F);
  @override void initState(){super.initState();final fs=id?['name','number','tomo','folio']:health?['name','center','doctor','phone','notes']:['holder','number','issued','expires','authority'];for(final f in fs)c[f]=TextEditingController(text:'${widget.old?[f]??''}');blood=widget.old?['blood'] as String?;category=widget.old?['category'] as String?;}
  @override void dispose(){for(final x in c.values){x.dispose();}super.dispose();}
  Widget field(String k,String label,IconData icon,{bool required=false})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(controller:c[k],keyboardType:id&&k=='number'?TextInputType.number:TextInputType.text,inputFormatters:id&&k=='number'?[FilteringTextInputFormatter.digitsOnly,LengthLimitingTextInputFormatter(11)]:null,decoration:InputDecoration(labelText:label,prefixIcon:Icon(icon,color:accent),filled:true,fillColor:const Color(0xFFF4F6F9),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none)),validator:required?(v){final s=(v??'').trim();if(s.isEmpty)return'Campo obligatorio';if(id&&k=='number'&&s.length!=11)return'Debe tener 11 dígitos';return null;}:null));
  @override Widget build(BuildContext context){final title=id?'Carnet de identidad':health?'Carnet de salud':'Licencia de conducción';return Container(height:MediaQuery.of(context).size.height*.88,padding:EdgeInsets.fromLTRB(22,15,22,MediaQuery.of(context).viewInsets.bottom+18),decoration:const BoxDecoration(color:Colors.white,borderRadius:BorderRadius.vertical(top:Radius.circular(26))),child:Form(key:form,child:Column(children:[
    Container(width:42,height:4,decoration:BoxDecoration(color:const Color(0xFFDCE2E9),borderRadius:BorderRadius.circular(8))),
    const SizedBox(height:16),Row(children:[Expanded(child:Text(widget.old==null?'Añadir $title':'Editar $title',style:const TextStyle(fontSize:20,fontWeight:FontWeight.w900,color:Color(0xFF10253D)))),IconButton(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close))]),
    Expanded(child:ListView(children:[
      if(id)...[field('name','Nombre completo',Icons.person,required:true),field('number','Carnet de identidad (11 dígitos)',Icons.numbers,required:true),Row(children:[Expanded(child:field('tomo','Tomo',Icons.menu_book)),const SizedBox(width:8),Expanded(child:field('folio','Folio',Icons.description))])],
      if(health)...[field('name','Nombre completo',Icons.person,required:true),field('center','Policlínico / centro',Icons.local_hospital),field('doctor','Consultorio / médico',Icons.medical_services),DropdownButtonFormField<String>(value:blood,decoration:InputDecoration(labelText:'Grupo sanguíneo',prefixIcon:Icon(Icons.bloodtype,color:accent)),items:const ['A+','A-','B+','B-','AB+','AB-','O+','O-'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setState(()=>blood=v)),const SizedBox(height:12),field('phone','Teléfono de emergencia',Icons.phone),field('notes','Notas',Icons.notes)],
      if(!id&&!health)...[field('holder','Nombre del titular',Icons.person,required:true),field('number','Número de licencia',Icons.numbers,required:true),DropdownButtonFormField<String>(value:category,decoration:InputDecoration(labelText:'Categoría',prefixIcon:Icon(Icons.directions_car,color:accent)),items:const ['A','B','C','D','E','A-B','B-C','C-D','D-E'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setState(()=>category=v)),const SizedBox(height:12),field('issued','Fecha de expedición',Icons.event),field('expires','Fecha de vencimiento',Icons.event_busy),field('authority','Autoridad que la expide',Icons.account_balance)]
    ])),
    SizedBox(width:double.infinity,height:50,child:FilledButton.icon(onPressed:(){if(!form.currentState!.validate())return;final d=<String,dynamic>{for(final e in c.entries)e.key:e.value.text.trim()};if(blood!=null)d['blood']=blood;if(category!=null)d['category']=category;Navigator.pop(context,d);},icon:const Icon(Icons.save),label:const Text('Guardar documento'),style:FilledButton.styleFrom(backgroundColor:accent,foregroundColor:Colors.white)))
  ])));}
}
