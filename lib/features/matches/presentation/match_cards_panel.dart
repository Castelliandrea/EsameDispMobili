import 'match_edit_guard.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'match_card_editor.dart';

class MatchCardsPanel extends StatefulWidget{
 const MatchCardsPanel({super.key,required this.matchId,required this.onChanged});final String matchId;final Future<void> Function() onChanged;
 @override State<MatchCardsPanel> createState()=>_CardsState();
}
class _CardsState extends State<MatchCardsPanel>{
 final _client=Supabase.instance.client;bool _loading=true,_busy=false,_canManage=false,_initialized=false;int _revision=0,_half=45,_ticket=0;String? _error;
 List<Map<String,dynamic>> _players=[],_items=[];
 @override void initState(){super.initState();_load();}
 @override void didUpdateWidget(covariant MatchCardsPanel oldWidget){super.didUpdateWidget(oldWidget);if(oldWidget.matchId!=widget.matchId){_load();}}
 Future<void> _load()async{
  final ticket=++_ticket;setState((){_loading=true;_error=null;});
  try{final d=Map<String,dynamic>.from(await matchGuardedRpc(_client,context,this,'match_cards_get_v2',params:{'p_match_id':widget.matchId}) as Map);if(!mounted||ticket!=_ticket){return;}
   setState((){_initialized=d['initialized']==true;_canManage=d['can_manage']==true;_revision=(d['revision'] as num).toInt();_half=(d['half_minutes'] as num).toInt();_players=(d['players'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();_items=(d['items'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();});
  }catch(e){debugPrint('Cartellini033: $e');if(mounted&&ticket==_ticket){setState(()=>_error='Cartellini non disponibili. Verifica la connessione e l’incarico, poi riprova.');}}
  finally{if(mounted&&ticket==_ticket){setState(()=>_loading=false);}}
 }
 Future<void> _refresh()async{await widget.onChanged();if(mounted){await _load();}}
 void _report(Object e){debugPrint('Cartellini033: $e');if(mounted){setState(()=>_error=e is PostgrestException?(e.code=='PT409'?'Consuntivo cambiato. Ricarica.':e.code=='22023'?e.message:'Operazione non confermata. Ricarica e verifica permessi.'):'Risposta non confermata. Ricarica prima di riprovare.');}}
 Future<void> _edit([Map<String,dynamic>? item])async{
  if(_busy){return;}setState(()=>_busy=true);
  try{final saved=await showMatchCardEditor(context,matchId:widget.matchId,revision:_revision,halfMinutes:_half,players:_players,initial:item);if(saved==true&&mounted){await _refresh();}}
  catch(e){_report(e);}finally{if(mounted){setState(()=>_busy=false);}}
 }
 Future<void> _archive(Map<String,dynamic> e)async{
  if(_busy){return;}setState(()=>_busy=true);
  try{final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Rimuovere il cartellino?'),content:const Text('Lo storico sarà conservato. Se rimuovi un primo giallo, verifica anche l’eventuale seconda ammonizione.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Conferma'))]));
   if (yes == true && mounted){await matchGuardedRpc(_client,context,this,'match_card_archive',params:{'p_match_id':widget.matchId,'p_event_id':e['id'],'p_expected_revision':_revision});if(mounted){await _refresh();}}
  }catch(e){_report(e);}finally{if(mounted){setState(()=>_busy=false);}}
 }
 String _kind(dynamic k)=>k=='second_yellow'?'Seconda ammonizione — espulsione':k=='red'?'Espulsione diretta':'Ammonizione';
 String _time(Map<String,dynamic> e){final extra=(e['extra_minute'] as num?)?.toInt()??0;return '${e['period']}T · ${e['minute']}${extra>0?'+$extra':''}′';}
 @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  const Divider(height:32),Text('Cartellini — consuntivo in bozza',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:12),
  Wrap(spacing:8,runSpacing:8,children:[if(!_loading&&_canManage)FilledButton.icon(onPressed:_busy?null:()=>_edit(),icon:const Icon(Icons.style),label:const Text('Registra cartellino')),TextButton.icon(onPressed:_busy||_loading?null:_load,icon:const Icon(Icons.refresh),label:const Text('Ricarica'))]),
  if(_loading)const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator()))
  else ...[
   if(!_initialized)const Text('Avvia prima il consuntivo.'),if(_initialized&&!_canManage)const Text('Sola lettura.'),
   if(_initialized&&_items.isEmpty)const Text('Nessun cartellino registrato. Il consuntivo non è ancora confermato.'),
   ..._items.map((e)=>Card(child:ExpansionTile(title:Text('${e['player_name']} · ${_kind(e['kind'])}'),leading:Icon(e['kind']=='yellow'?Icons.square:Icons.block,color:e['kind']=='yellow'?Colors.amber:Colors.red),subtitle:Text(_time(e)),expandedCrossAxisAlignment:CrossAxisAlignment.start,childrenPadding:const EdgeInsets.fromLTRB(16,0,16,16),children:[
    if((e['reason']?.toString()??'').isNotEmpty)Padding(padding:const EdgeInsets.only(bottom:12),child:Text('Motivo: ${e['reason']}')),
    if(_canManage)Wrap(spacing:8,runSpacing:8,children:[OutlinedButton.icon(onPressed:_busy?null:()=>_edit(e),icon:const Icon(Icons.edit_outlined),label:const Text('Modifica')),TextButton.icon(onPressed:_busy?null:()=>_archive(e),icon:const Icon(Icons.archive_outlined),label:const Text('Rimuovi'))]),
   ]))),
  ],
  if(_error!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
  const SizedBox(height:12),const Text('Un evento di seconda ammonizione comprende secondo giallo ed espulsione. Non aggiungere anche un rosso per lo stesso episodio. Nessuna squalifica o statistica definitiva automatica.'),
 ]);
}
