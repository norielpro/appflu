import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'bank_card_model.dart';

const String allTransfersStorageKey = 'guardatos_all_transfers_v2';

class CardTransfersPage extends StatefulWidget {
  const CardTransfersPage({super.key, required this.card});
  final BankCardData card;
  @override State<CardTransfersPage> createState() => _CardTransfersPageState();
}
class _CardTransfersPageState extends State<CardTransfersPage> with SingleTickerProviderStateMixin {
  static const _storage = FlutterSecureStorage();
  late final TabController _tabs;
  final List<Map<String,dynamic>> _items = [];
  bool _loading = true;
  String _month = _monthKey(DateTime.now());
  String get _legacyKey => 'guardatos_transfers_${widget.card.id}_v1';
  static String _monthKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2,'0')}';
  static String _monthLabel(String key) {
    final p=key.split('-'); final d=DateTime(int.parse(p[0]),int.parse(p[1]));
    const names=['Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre'];
    return '${names[d.month-1]} ${d.year}';
  }
  @override void initState(){super.initState();_tabs=TabController(length:2,vsync:this);_load();}
  @override void dispose(){_tabs.dispose();super.dispose();}
  String get _storageKey => 'guardatos_transfers_${widget.card.id}_v2';
  Future<void> _load() async {
    try {
      // Cada tarjeta tiene su propio archivo seguro: no se pisan registros de otras tarjetas.
      var raw=await _storage.read(key:_storageKey);
      if(raw==null){
        final globalRaw=await _storage.read(key:allTransfersStorageKey);
        if(globalRaw!=null){
          final global=(jsonDecode(globalRaw) as List).map((e)=>Map<String,dynamic>.from(e)).where((e)=>e['cardId']==widget.card.id).toList();
          if(global.isNotEmpty){
            _items.addAll(global);
            await _writeCard();
          }
        }
      }
      raw=await _storage.read(key:_storageKey);
      if(raw!=null && _items.isEmpty) {
        _items.addAll((jsonDecode(raw) as List).map((e)=>Map<String,dynamic>.from(e)));
      }
      if(_items.isEmpty){
        final legacy=await _storage.read(key:_legacyKey);
        if(legacy!=null){
          final migrated=(jsonDecode(legacy) as List).map((e)=>Map<String,dynamic>.from(e)).map((e)=>{...e,'cardId':widget.card.id,'cardName':widget.card.bank,'currency':widget.card.currency,'saved':true}).toList();
          _items.addAll(migrated);
          await _writeCard();
        }
      }
    } catch(_){if(mounted)_message('No se pudieron cargar las transferencias. No se ha eliminado ningún registro.');}
    if(mounted)setState(()=>_loading=false);
  }
  Future<void> _writeCard() async {
    final encoded=jsonEncode(_items);
    await _storage.write(key:_storageKey,value:encoded);
    final check=await _storage.read(key:_storageKey);
    if(check!=encoded)throw StateError('No se pudo verificar el guardado de esta tarjeta');
  }
  Future<void> _persist() => _writeCard();
  void _message(String value){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value)));}
  List<Map<String,dynamic>> get _pending => _items.where((e)=>e['read']!=true && _monthKey(DateTime.parse(e['date'] as String))==_month).toList()..sort((a,b)=>DateTime.parse(b['date'] as String).compareTo(DateTime.parse(a['date'] as String)));
  List<Map<String,dynamic>> get _history => _items.where((e)=>e['read']==true && _monthKey(DateTime.parse(e['date'] as String))==_month).toList()..sort((a,b)=>DateTime.parse(b['date'] as String).compareTo(DateTime.parse(a['date'] as String)));
  List<String> get _months {final values=_items.map((e)=>_monthKey(DateTime.parse(e['date'] as String))).toSet()..add(_monthKey(DateTime.now()));final list=values.toList()..sort((a,b)=>b.compareTo(a));return list;}
  String _money(dynamic value)=>'${(double.tryParse(value.toString())??0).toStringAsFixed(2)} ${widget.card.currency}';
  double _total(List<Map<String,dynamic>> list)=>list.fold(0.0,(sum,e)=>sum+(double.tryParse(e['amount'].toString())??0));
  Future<void> _edit([Map<String,dynamic>? old]) async {
    await showModalBottomSheet<bool>(
      context:context,
      isScrollControlled:true,
      useSafeArea:true,
      backgroundColor:Colors.transparent,
      builder:(_)=>_TransferForm(
        card:widget.card,
        old:old,
        onSave:(values)=>_saveTransfer(old,values),
      ),
    );
  }
  Future<bool> _saveTransfer(Map<String,dynamic>? old,Map<String,dynamic> values) async {
    final next=_items.map((e)=>Map<String,dynamic>.from(e)).toList();
    if(old==null){
      next.add({...values,'id':'${widget.card.id}_${DateTime.now().microsecondsSinceEpoch}','cardId':widget.card.id,'cardName':widget.card.bank,'currency':widget.card.currency,'saved':true,'read':false});
    }else{
      final index=next.indexWhere((e)=>e['id']==old['id']);
      if(index<0)return false;
      next[index]={...values,'id':old['id'],'cardId':widget.card.id,'cardName':widget.card.bank,'currency':widget.card.currency,'saved':old['saved']==true,'read':old['read']==true};
    }
    try{
      // El botón no cierra el formulario hasta confirmar que el almacenamiento seguro escribió el registro.
      final encoded=jsonEncode(next);
      await _storage.write(key:_storageKey,value:encoded);
      final check=await _storage.read(key:_storageKey);
      if(check!=encoded)throw StateError('La verificación del guardado no coincidió');
      if(!mounted)return false;
      setState((){_items..clear()..addAll(next);});
      _message(old==null?'Transferencia guardada correctamente.':'Transferencia actualizada y guardada.');
      return true;
    }catch(_){
      _message('No se pudo guardar la transferencia. El formulario permanece abierto; inténtalo otra vez.');
      return false;
    }
  }
  Future<void> _changeStatus(Map<String,dynamic> item,{required bool read}) async {
    final before=Map<String,dynamic>.from(item);
    setState(()=>item[read?'read':'saved']=true);
    try{await _persist();_message(read?'Transferencia movida al registro histórico.':'Transferencia guardada. Ahora puedes marcarla como leída.');}
    catch(_){setState((){item..clear()..addAll(before);});_message('No se pudo guardar el cambio. Inténtalo nuevamente.');}
  }
  Future<void> _delete(Map<String,dynamic> item) async {
    final yes=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(title:const Text('Eliminar transferencia'),content:const Text('¿Deseas eliminar este movimiento? Esta acción no se puede deshacer.'),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Eliminar'))])) ;
    if(yes!=true||!mounted)return;
    final index=_items.indexWhere((e)=>e['id']==item['id']);if(index<0)return;final removed=_items[index];
    setState(()=>_items.removeAt(index));
    try{await _persist();_message('Transferencia eliminada.');}
    catch(_){setState(()=>_items.insert(index,removed));_message('No se pudo eliminar el registro.');}
  }
  @override Widget build(BuildContext context){
    final scheme=Theme.of(context).colorScheme;final history=_history;final pending=_pending;
    return Scaffold(appBar:AppBar(title:Text('Transferencias · ${widget.card.bank}',style:const TextStyle(fontWeight:FontWeight.w800))),
      floatingActionButton:FloatingActionButton.extended(onPressed:()=>_edit(),icon:const Icon(Icons.add),label:const Text('Nueva transferencia')),
      body:_loading?const Center(child:CircularProgressIndicator()):Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(16,12,16,8),child:Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:scheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(18)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${widget.card.owner} · ${widget.card.currency}',style:TextStyle(color:scheme.onSurfaceVariant,fontSize:12,fontWeight:FontWeight.w700)),
          const SizedBox(height:5),Text('Ingresos recibidos en esta tarjeta',style:TextStyle(color:scheme.onSurface,fontSize:17,fontWeight:FontWeight.w900)),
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
      final item=list[index];final date=DateTime.parse(item['date'] as String);
      return Card(color:scheme.surfaceContainerHighest,elevation:0,margin:const EdgeInsets.only(bottom:10),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[CircleAvatar(backgroundColor:scheme.primaryContainer,child:Icon(Icons.person_rounded,color:scheme.onPrimaryContainer)),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(item['sender']??'Sin remitente',style:TextStyle(color:scheme.onSurface,fontWeight:FontWeight.w900,fontSize:15)),Text('${date.day.toString().padLeft(2,'0')}/${date.month.toString().padLeft(2,'0')}/${date.year}',style:TextStyle(color:scheme.onSurfaceVariant,fontSize:11))])),Text(_money(item['amount']),style:TextStyle(color:scheme.primary,fontSize:17,fontWeight:FontWeight.w900))]),
        if((item['reference']??'').toString().isNotEmpty)Padding(padding:const EdgeInsets.only(top:8),child:Text('Referencia: ${item['reference']}',style:TextStyle(color:scheme.onSurfaceVariant,fontSize:12))),
        if((item['note']??'').toString().isNotEmpty)Padding(padding:const EdgeInsets.only(top:4),child:Text(item['note'],style:TextStyle(color:scheme.onSurfaceVariant,fontSize:12))),
        const SizedBox(height:10),Wrap(spacing:8,runSpacing:4,alignment:WrapAlignment.end,children:[
          TextButton.icon(onPressed:()=>_edit(item),icon:const Icon(Icons.edit_outlined,size:17),label:const Text('Editar')),
          TextButton.icon(onPressed:()=>_delete(item),icon:const Icon(Icons.delete_outline,size:17),label:const Text('Borrar')),
          if(!isHistory)FilledButton.icon(onPressed:()=>_changeStatus(item,read:true),icon:const Icon(Icons.mark_email_read_outlined),label:const Text('Marcar como leída')),
          if(isHistory)Chip(avatar:const Icon(Icons.done_all_rounded,size:16),label:const Text('Leída'))
        ])
      ])));
    });
  }
}
class _TransferForm extends StatefulWidget {
  const _TransferForm({required this.card,this.old,required this.onSave});
  final BankCardData card;
  final Map<String,dynamic>? old;
  final Future<bool> Function(Map<String,dynamic>) onSave;
  @override State<_TransferForm> createState()=>_TransferFormState();
}
class _TransferFormState extends State<_TransferForm>{
  final _form=GlobalKey<FormState>();
  late final TextEditingController _sender,_amount,_reference,_note;
  late DateTime _date;
  bool _saving=false;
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
      SizedBox(width:double.infinity,height:50,child:FilledButton.icon(
        onPressed:_saving?null:()async{
          if(!_form.currentState!.validate())return;
          setState(()=>_saving=true);
          final ok=await widget.onSave({
            'sender':_sender.text.trim(),
            'amount':double.parse(_amount.text.replaceAll(',','.')).toStringAsFixed(2),
            'date':DateTime(_date.year,_date.month,_date.day).toIso8601String(),
            'reference':_reference.text.trim(),
            'note':_note.text.trim(),
          });
          if(!mounted)return;
          setState(()=>_saving=false);
          if(ok)Navigator.pop(context,true);
        },
        icon:_saving?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.save),
        label:Text(_saving?'Guardando…':'Guardar transferencia'),
      ))
    ])));
  }
}

class AllTransfersPage extends StatefulWidget {
  const AllTransfersPage({super.key, required this.cards});
  final List<BankCardData> cards;
  @override State<AllTransfersPage> createState()=>_AllTransfersPageState();
}
class _AllTransfersPageState extends State<AllTransfersPage>{
  static const _storage=FlutterSecureStorage();
  List<Map<String,dynamic>> _items=[];
  bool _loading=true;
  String _month=_monthKey(DateTime.now());
  static String _monthKey(DateTime d)=>'${d.year}-${d.month.toString().padLeft(2,'0')}';
  static String _monthLabel(String key){final p=key.split('-');final d=DateTime(int.parse(p[0]),int.parse(p[1]));const n=['Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre'];return '${n[d.month-1]} ${d.year}';}
  @override void initState(){super.initState();_load();}
  Future<void> _load()async{try{
    // El resumen consulta la fuente de cada tarjeta en el momento de abrirlo.
    final globalRaw=await _storage.read(key:allTransfersStorageKey);
    final global=globalRaw==null?<Map<String,dynamic>>[]:(jsonDecode(globalRaw) as List).map((e)=>Map<String,dynamic>.from(e)).toList();
    for(final card in widget.cards){
      final key='guardatos_transfers_${card.id}_v2';
      var raw=await _storage.read(key:key);
      if(raw==null){
        var migrated=global.where((e)=>e['cardId']==card.id).toList();
        if(migrated.isEmpty){
          final legacy=await _storage.read(key:'guardatos_transfers_${card.id}_v1');
          if(legacy!=null)migrated=(jsonDecode(legacy) as List).map((e)=>Map<String,dynamic>.from(e)).map((e)=>{...e,'cardId':card.id,'cardName':card.bank,'currency':card.currency,'saved':true}).toList();
        }
        if(migrated.isNotEmpty){
          final encoded=jsonEncode(migrated);
          await _storage.write(key:key,value:encoded);
          if(await _storage.read(key:key)!=encoded)throw StateError('No se pudo verificar una tarjeta');
          _items.addAll(migrated);
          continue;
        }
      }
      if(raw!=null)_items.addAll((jsonDecode(raw) as List).map((e)=>Map<String,dynamic>.from(e)));
    }
  }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('No se pudo actualizar el registro general.')));}if(mounted)setState(()=>_loading=false);}
  List<Map<String,dynamic>> get _monthItems=>_items.where((e){try{return _monthKey(DateTime.parse(e['date']))==_month;}catch(_){return false;}}).toList();
  List<Map<String,dynamic>> get _read=>_monthItems.where((e)=>e['read']==true).toList();
  List<Map<String,dynamic>> get _pending=>_monthItems.where((e)=>e['read']!=true).toList();
  double _sum(List<Map<String,dynamic>> list,String currency)=>list.where((e)=>(e['currency']??'CUP')==currency).fold(0.0,(s,e)=>s+(double.tryParse('${e['amount']}')??0));
  List<String> get _months{final s=_items.map((e)=>_monthKey(DateTime.parse(e['date']))).toSet()..add(_monthKey(DateTime.now()));final l=s.toList()..sort((a,b)=>b.compareTo(a));return l;}
  @override Widget build(BuildContext context){
    final scheme=Theme.of(context).colorScheme;final list=_monthItems..sort((a,b)=>DateTime.parse(b['date']).compareTo(DateTime.parse(a['date'])));
    final currencies=_monthItems.map((e)=>(e['currency']??'CUP').toString()).toSet().toList()..sort();
    final senders=<String,double>{};final cardTotals=<String,double>{};
    for(final e in _read){
      final currency=(e['currency']??'CUP').toString();
      final name=(e['sender']??'Sin remitente').toString();
      final senderKey='$name · $currency';
      senders[senderKey]=(senders[senderKey]??0)+(double.tryParse('${e['amount']}')??0);
      final cardKey='${e['cardName']??'Tarjeta'} · $currency';
      cardTotals[cardKey]=(cardTotals[cardKey]??0)+(double.tryParse('${e['amount']}')??0);
    }
    return Scaffold(appBar:AppBar(title:const Text('Todas las transferencias')),body:_loading?const Center(child:CircularProgressIndicator()):Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(16,12,16,8),child:DropdownButtonFormField<String>(value:_months.contains(_month)?_month:_months.first,decoration:const InputDecoration(labelText:'Consultar mes',prefixIcon:Icon(Icons.calendar_month)),items:_months.map((m)=>DropdownMenuItem(value:m,child:Text(_monthLabel(m)))).toList(),onChanged:(v)=>setState(()=>_month=v??_month))),
      Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:8),child:Container(width:double.infinity,padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:scheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(18)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('Resumen de ${_monthLabel(_month)}',style:TextStyle(fontWeight:FontWeight.w900,color:scheme.onSurface,fontSize:17)),
        const SizedBox(height:10),Wrap(spacing:18,runSpacing:12,children:[_metric(context,'Operaciones',_monthItems.length.toString()),_metric(context,'Pendientes',_pending.length.toString()),_metric(context,'Leídas',_read.length.toString())]),
        const Divider(height:22),for(final c in currencies)Padding(padding:const EdgeInsets.only(bottom:5),child:Row(children:[Expanded(child:Text('Total ${c} recibido',style:TextStyle(color:scheme.onSurfaceVariant))),Text(_sum(_read,c).toStringAsFixed(2),style:TextStyle(color:scheme.primary,fontWeight:FontWeight.w900,fontSize:16))]))
      ]))),
      if(senders.isNotEmpty)Padding(padding:const EdgeInsets.fromLTRB(16,0,16,8),child:Align(alignment:Alignment.centerLeft,child:Text('Por remitente · transferencias leídas',style:TextStyle(color:scheme.onSurface,fontWeight:FontWeight.w800)))),
      if(senders.isNotEmpty)SizedBox(height:senders.length>3?100:senders.length*42,child:ListView(shrinkWrap:true,children:(senders.entries.toList()..sort((a,b)=>b.value.compareTo(a.value))).map((e)=>ListTile(dense:true,title:Text(e.key),trailing:Text(e.value.toStringAsFixed(2),style:TextStyle(fontWeight:FontWeight.w800,color:scheme.primary)))).toList())),
      if(cardTotals.isNotEmpty)Padding(padding:const EdgeInsets.fromLTRB(16,4,16,4),child:Align(alignment:Alignment.centerLeft,child:Text('Totales por tarjeta · leídas',style:TextStyle(color:scheme.onSurface,fontWeight:FontWeight.w800)))),
      if(cardTotals.isNotEmpty)SizedBox(height:cardTotals.length>2?90:cardTotals.length*42,child:ListView(shrinkWrap:true,children:(cardTotals.entries.toList()..sort((a,b)=>b.value.compareTo(a.value))).map((e)=>ListTile(dense:true,title:Text(e.key),trailing:Text(e.value.toStringAsFixed(2),style:TextStyle(fontWeight:FontWeight.w800,color:scheme.primary)))).toList())),
      Padding(padding:const EdgeInsets.fromLTRB(16,8,16,4),child:Align(alignment:Alignment.centerLeft,child:Text('Movimientos del mes',style:TextStyle(color:scheme.onSurface,fontWeight:FontWeight.w800)))),
      Expanded(child:list.isEmpty?Center(child:Text('No hay transferencias en este mes.',style:TextStyle(color:scheme.onSurfaceVariant))):ListView.builder(itemCount:list.length,itemBuilder:(_,i){final e=list[i];final date=DateTime.parse(e['date']);return ListTile(leading:CircleAvatar(child:Icon(e['read']==true?Icons.mark_email_read:Icons.mark_email_unread)),title:Text('${e['sender']??'Sin remitente'}'),subtitle:Text('${e['cardName']??'Tarjeta'} · ${date.day}/${date.month}/${date.year} · ${e['read']==true?'Leída':'Pendiente'}'),trailing:Text('${double.tryParse('${e['amount']}')?.toStringAsFixed(2)??e['amount']} ${e['currency']??''}',style:TextStyle(fontWeight:FontWeight.w900,color:scheme.primary)));}))
    ]));
  }
  Widget _metric(BuildContext context,String label,String value)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(value,style:TextStyle(fontWeight:FontWeight.w900,fontSize:20,color:Theme.of(context).colorScheme.primary)),Text(label,style:TextStyle(fontSize:11,color:Theme.of(context).colorScheme.onSurfaceVariant))]);
}
