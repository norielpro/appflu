import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'bank_card_model.dart';

class CardTransfersPage extends StatefulWidget {
  const CardTransfersPage({super.key, required this.card});
  final BankCardData card;
  @override State<CardTransfersPage> createState() => _CardTransfersPageState();
}
class _CardTransfersPageState extends State<CardTransfersPage> with SingleTickerProviderStateMixin {
  static const _storage = FlutterSecureStorage();
  late final TabController _tabs;
  late final String _key;
  final List<Map<String,dynamic>> _items = [];
  bool _loading = true;
  String _month = _monthKey(DateTime.now());
  static String _monthKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2,'0')}';
  static String _monthLabel(String key) {
    final p=key.split('-'); final d=DateTime(int.parse(p[0]),int.parse(p[1]));
    const names=['Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre'];
    return '${names[d.month-1]} ${d.year}';
  }
  @override void initState(){super.initState();_tabs=TabController(length:2,vsync:this);_key='guardatos_transfers_${widget.card.id}_v1';_load();}
  @override void dispose(){_tabs.dispose();super.dispose();}
  Future<void> _load() async {
    try { final raw=await _storage.read(key:_key); if(raw!=null){_items.addAll((jsonDecode(raw) as List).map((e)=>Map<String,dynamic>.from(e)));} }
    catch(_){if(mounted)_message('No se pudieron leer las transferencias guardadas.');}
    if(mounted)setState(()=>_loading=false);
  }
  Future<void> _persist() async => _storage.write(key:_key,value:jsonEncode(_items));
  void _message(String value){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value)));}
  List<Map<String,dynamic>> get _pending => _items.where((e)=>e['read']!=true && _monthKey(DateTime.parse(e['date'] as String))==_month).toList()..sort((a,b)=>DateTime.parse(b['date'] as String).compareTo(DateTime.parse(a['date'] as String)));
  List<Map<String,dynamic>> get _history => _items.where((e)=>e['read']==true && _monthKey(DateTime.parse(e['date'] as String))==_month).toList()..sort((a,b)=>DateTime.parse(b['date'] as String).compareTo(DateTime.parse(a['date'] as String)));
  List<String> get _months {final values=_items.map((e)=>_monthKey(DateTime.parse(e['date'] as String))).toSet()..add(_monthKey(DateTime.now()));final list=values.toList()..sort((a,b)=>b.compareTo(a));return list;}
  String _money(dynamic value)=>'${(double.tryParse(value.toString())??0).toStringAsFixed(2)} ${widget.card.currency}';
  double _total(List<Map<String,dynamic>> list)=>list.fold(0.0,(sum,e)=>sum+(double.tryParse(e['amount'].toString())??0));
  Future<void> _edit([Map<String,dynamic>? old]) async {
    final result=await showModalBottomSheet<Map<String,dynamic>>(context:context,isScrollControlled:true,useSafeArea:true,backgroundColor:Colors.transparent,builder:(_)=>_TransferForm(card:widget.card,old:old));
    if(result==null||!mounted)return;
    setState((){if(old==null){result['id']=DateTime.now().microsecondsSinceEpoch.toString();result['saved']=false;result['read']=false;_items.add(result);}else{final i=_items.indexWhere((e)=>e['id']==old['id']);if(i>=0)_items[i]={...result,'id':old['id'],'saved':old['saved']==true,'read':old['read']==true};}});
    await _persist();_message(old==null?'Transferencia registrada. Pulsa Guardar para conservarla.':'Transferencia actualizada.');
  }
  Future<void> _markSaved(Map<String,dynamic> item) async {setState(()=>item['saved']=true);await _persist();_message('Transferencia guardada. Ahora puedes marcarla como leída.');}
  Future<void> _markRead(Map<String,dynamic> item) async {if(item['saved']!=true)return;setState(()=>item['read']=true);await _persist();_message('Transferencia movida al registro histórico.');}
  Future<void> _delete(Map<String,dynamic> item) async {
    final yes=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(title:const Text('Eliminar transferencia'),content:const Text('¿Deseas eliminar este movimiento? Esta acción no se puede deshacer.'),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Eliminar'))]));
    if(yes!=true||!mounted)return;setState(()=>_items.removeWhere((e)=>e['id']==item['id']));await _persist();
  }
  @override Widget build(BuildContext context){
    final scheme=Theme.of(context).colorScheme;final history=_history;final pending=_pending;
    return Scaffold(appBar:AppBar(title:Text('Transferencias · ${widget.card.bank}',style:const TextStyle(fontWeight:FontWeight.w800))),
      floatingActionButton:FloatingActionButton.extended(onPressed:()=>_edit(),icon:const Icon(Icons.add),label:const Text('Nueva transferencia')),
      body:_loading?const Center(child:CircularProgressIndicator()):Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(16,12,16,8),child:Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:scheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(18)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${widget.card.owner} · ${widget.card.currency}',style:TextStyle(color:scheme.onSurfaceVariant,fontSize:12,fontWeight:FontWeight.w700)),
          const SizedBox(height:5),Text('Registro de ingresos recibidos',style:TextStyle(color:scheme.onSurface,fontSize:17,fontWeight:FontWeight.w900)),
          const SizedBox(height:12),Row(children:[Expanded(child:_stat('Pendientes',pending.length.toString(),Icons.mark_email_unread_outlined)),Expanded(child:_stat('Leídas',history.length.toString(),Icons.mark_email_read_outlined)),Expanded(child:_stat('Total leído',_money(_total(history)),Icons.account_balance_wallet_outlined))])
        ]))),
        Padding(padding:const EdgeInsets.fromLTRB(16,4,16,8),child:Row(children:[Icon(Icons.calendar_month_rounded,color:scheme.primary),const SizedBox(width:9),Expanded(child:DropdownButtonFormField<String>(value:_months.contains(_month)?_month:_months.first,decoration:const InputDecoration(labelText:'Mes del registro',isDense:true),items:_months.map((m)=>DropdownMenuItem(value:m,child:Text(_monthLabel(m)))).toList(),onChanged:(v)=>setState(()=>_month=v??_month)))])),
        TabBar(controller:_tabs,labelColor:scheme.primary,unselectedLabelColor:scheme.onSurfaceVariant,tabs:[Tab(text:'Pendientes (${pending.length})'),Tab(text:'Registro (${history.length})')]),
        Expanded(child:TabBarView(controller:_tabs,children:[_list(pending,isHistory:false),_list(history,isHistory:true)]))
      ]));
  }
  Widget _stat(String label,String value,IconData icon)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,size:18,color:Theme.of(context).colorScheme.primary),const SizedBox(height:5),Text(value,style:TextStyle(fontWeight:FontWeight.w900,fontSize:14,color:Theme.of(context).colorScheme.onSurface),maxLines:1,overflow:TextOverflow.ellipsis),Text(label,style:TextStyle(fontSize:10,color:Theme.of(context).colorScheme.onSurfaceVariant))]);
  Widget _list(List<Map<String,dynamic>> list,{required bool isHistory}) {
    final scheme=Theme.of(context).colorScheme;
    if(list.isEmpty)return Center(child:Padding(padding:const EdgeInsets.all(30),child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(isHistory?Icons.inbox_rounded:Icons.mark_email_unread_outlined,size:44,color:scheme.onSurfaceVariant),const SizedBox(height:10),Text(isHistory?'Todavía no hay transferencias leídas en este mes.':'No hay transferencias pendientes en este mes.',textAlign:TextAlign.center,style:TextStyle(color:scheme.onSurfaceVariant))])));
    return ListView.builder(padding:const EdgeInsets.fromLTRB(14,12,14,90),itemCount:list.length,itemBuilder:(context,index){
      final item=list[index];final date=DateTime.parse(item['date'] as String);final saved=item['saved']==true;
      return Card(color:scheme.surfaceContainerHighest,elevation:0,margin:const EdgeInsets.only(bottom:10),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[CircleAvatar(backgroundColor:scheme.primaryContainer,child:Icon(Icons.person_rounded,color:scheme.onPrimaryContainer)),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(item['sender']??'Sin remitente',style:TextStyle(color:scheme.onSurface,fontWeight:FontWeight.w900,fontSize:15)),Text('${date.day.toString().padLeft(2,'0')}/${date.month.toString().padLeft(2,'0')}/${date.year}',style:TextStyle(color:scheme.onSurfaceVariant,fontSize:11))])),Text(_money(item['amount']),style:TextStyle(color:scheme.primary,fontSize:17,fontWeight:FontWeight.w900))]),
        if((item['reference']??'').toString().isNotEmpty)Padding(padding:const EdgeInsets.only(top:8),child:Text('Referencia: ${item['reference']}',style:TextStyle(color:scheme.onSurfaceVariant,fontSize:12))),
        if((item['note']??'').toString().isNotEmpty)Padding(padding:const EdgeInsets.only(top:4),child:Text(item['note'],style:TextStyle(color:scheme.onSurfaceVariant,fontSize:12))),
        const SizedBox(height:10),Wrap(spacing:8,runSpacing:4,alignment:WrapAlignment.end,children:[
          TextButton.icon(onPressed:()=>_edit(item),icon:const Icon(Icons.edit_outlined,size:17),label:const Text('Editar')),
          TextButton.icon(onPressed:()=>_delete(item),icon:const Icon(Icons.delete_outline,size:17),label:const Text('Borrar')),
          if(!isHistory&&!saved)FilledButton.tonalIcon(onPressed:()=>_markSaved(item),icon:const Icon(Icons.save_outlined),label:const Text('Guardar')),
          if(!isHistory&&saved)FilledButton.icon(onPressed:()=>_markRead(item),icon:const Icon(Icons.mark_email_read_outlined),label:const Text('Marcar como leída')),
          if(isHistory)Chip(avatar:const Icon(Icons.done_all_rounded,size:16),label:const Text('Leída'))
        ])
      ])));
    });
  }
}
class _TransferForm extends StatefulWidget {
  const _TransferForm({required this.card,this.old});
  final BankCardData card;final Map<String,dynamic>? old;
  @override State<_TransferForm> createState()=>_TransferFormState();
}
class _TransferFormState extends State<_TransferForm>{
  final _form=GlobalKey<FormState>();late final TextEditingController _sender,_amount,_reference,_note;late DateTime _date;
  @override void initState(){super.initState();final d=widget.old;_sender=TextEditingController(text:d?['sender']??'');_amount=TextEditingController(text:d?['amount']??'');_reference=TextEditingController(text:d?['reference']??'');_note=TextEditingController(text:d?['note']??'');_date=d==null?DateTime.now():DateTime.parse(d['date'] as String);}
  @override void dispose(){_sender.dispose();_amount.dispose();_reference.dispose();_note.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final scheme=Theme.of(context).colorScheme;
    InputDecoration dec(String label,IconData icon)=>InputDecoration(labelText:label,prefixIcon:Icon(icon),filled:true,fillColor:scheme.surfaceContainerHighest,border:OutlineInputBorder(borderRadius:BorderRadius.circular(14)));
    return Container(height:MediaQuery.of(context).size.height*.82,padding:EdgeInsets.fromLTRB(20,14,20,MediaQuery.of(context).viewInsets.bottom+18),decoration:BoxDecoration(color:scheme.surface,borderRadius:const BorderRadius.vertical(top:Radius.circular(24))),child:Form(key:_form,child:Column(children:[
      Container(width:42,height:4,decoration:BoxDecoration(color:scheme.outlineVariant,borderRadius:BorderRadius.circular(8))),const SizedBox(height:16),
      Row(children:[Expanded(child:Text(widget.old==null?'Registrar transferencia':'Editar transferencia',style:TextStyle(color:scheme.onSurface,fontSize:19,fontWeight:FontWeight.w900))),IconButton(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close))]),
      Expanded(child:ListView(children:[
        TextFormField(controller:_sender,textCapitalization:TextCapitalization.words,decoration:dec('¿Quién envió la transferencia?',Icons.person_outline),validator:(v)=>(v??'').trim().isEmpty?'Indica quién la envió.':null),
        const SizedBox(height:12),TextFormField(controller:_amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),inputFormatters:[FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],decoration:dec('Importe recibido (${widget.card.currency})',Icons.payments_outlined),validator:(v){final n=double.tryParse((v??'').replaceAll(',','.'));return n==null||n<=0?'Introduce un importe válido.':null;}),
        const SizedBox(height:12),ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.calendar_month),title:const Text('Fecha de la transferencia'),subtitle:Text('${_date.day.toString().padLeft(2,'0')}/${_date.month.toString().padLeft(2,'0')}/${_date.year}'),trailing:const Icon(Icons.edit_calendar),onTap:()async{final picked=await showDatePicker(context:context,initialDate:_date,firstDate:DateTime(2000),lastDate:DateTime(2100));if(picked!=null)setState(()=>_date=picked);}),
        const SizedBox(height:8),TextFormField(controller:_reference,decoration:dec('Referencia / número de operación (opcional)',Icons.tag)),
        const SizedBox(height:12),TextFormField(controller:_note,maxLines:3,decoration:dec('Nota (opcional)',Icons.notes))
      ])),
      SizedBox(width:double.infinity,height:50,child:FilledButton.icon(onPressed:(){if(!_form.currentState!.validate())return;Navigator.pop(context,{'sender':_sender.text.trim(),'amount':double.parse(_amount.text.replaceAll(',','.')).toStringAsFixed(2),'date':DateTime(_date.year,_date.month,_date.day).toIso8601String(),'reference':_reference.text.trim(),'note':_note.text.trim()});},icon:const Icon(Icons.save),label:const Text('Guardar datos')))
    ])));
  }
}
