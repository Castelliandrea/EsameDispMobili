import 'match_edit_guard.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'goal_zone_picker.dart';

Future<bool?> showMatchGoalEditor(BuildContext context,{required String matchId,required int revision,required int halfMinutes,required List<Map<String,dynamic>> players,Map<String,dynamic>? initial})=>showDialog<bool>(context:context,barrierDismissible:false,builder:(_)=>_GoalEditor(matchId:matchId,revision:revision,halfMinutes:halfMinutes,players:players,initial:initial));
class _GoalEditor extends StatefulWidget {
 const _GoalEditor({required this.matchId,required this.revision,required this.halfMinutes,required this.players,this.initial});
 final String matchId;final int revision,halfMinutes;final List<Map<String,dynamic>> players;final Map<String,dynamic>? initial;
 @override State<_GoalEditor> createState()=>_GoalEditorState();
}
class _GoalEditorState extends State<_GoalEditor> {
 final _form=GlobalKey<FormState>();final _request=const Uuid().v4();
 final _minute=TextEditingController(),_extra=TextEditingController(),_scorer=TextEditingController(),_opponentAssist=TextEditingController(),_note=TextEditingController();
 String _side='own',_kind='normal',_player='',_assist='';String? _shotZone,_assistZone,_error;
 int _period=1;bool _saving=false,_hasAssist=false;
 bool get _ownAuthor=>(_side=='own'&&_kind!='own_goal')||(_side=='opponent'&&_kind=='own_goal');
 @override void initState(){super.initState();final e=widget.initial;
  _side=e?['team_side']??'own';_kind=e?['goal_kind']??'normal';_player=e?['player_id']??'';_assist=e?['related_player_id']??'';
  _period=(e?['period'] as num?)?.toInt()??1;_minute.text=e?['period_minute']?.toString()??'0';_extra.text=e?['extra_minute']?.toString()??'0';
  _scorer.text=e?['scorer_name']??'';_opponentAssist.text=e?['opponent_assist_name']??'';_note.text=e?['goal_note']??'';
  _shotZone=e?['shot_zone'];_assistZone=e?['assist_zone'];_hasAssist=e?['has_assist']==true||_assist.isNotEmpty;
 }
 @override void dispose(){for(final c in [_minute,_extra,_scorer,_opponentAssist,_note]){c.dispose();}super.dispose();}
 String? _number(String? raw,int max){final n=int.tryParse((raw??'').trim());return n==null||n<0||n>max?'Da 0 a $max':null;}
 void _resetActors(){_player='';_assist='';_scorer.clear();_opponentAssist.clear();_hasAssist=false;_shotZone=null;_assistZone=null;}
 List<DropdownMenuItem<String>> _players()=>[const DropdownMenuItem(value:'',child:Text('Non indicato')),...widget.players.map((p)=>DropdownMenuItem(value:p['player_id'] as String,child:Text('${p['shirt_number']??'—'} · ${p['name']}',overflow:TextOverflow.ellipsis)))];
 Future<void> _zone(bool assist)async{
  final result=await showGoalZonePicker(context,title:assist?'Origine dell’assist':'Origine del tiro / ultimo tocco',selected:assist?_assistZone:_shotZone);
  if(result!=null&&mounted){setState((){if(assist){_assistZone=result.isEmpty?null:result;}else{_shotZone=result.isEmpty?null:result;}});}
 }
 Future<void> _save()async{
  if(_saving||!_form.currentState!.validate()){return;}
  if(_ownAuthor&&_player.isEmpty){setState(()=>_error='Seleziona il nostro autore del gol/autogol.');return;}
  if(_hasAssist&&_side=='own'&&_assist.isNotEmpty&&_assist==_player){setState(()=>_error='Marcatore e assistente devono essere diversi.');return;}
  if(int.parse(_extra.text.trim())>0&&int.parse(_minute.text.trim())!=widget.halfMinutes){setState(()=>_error='Per il recupero imposta il minuto a ${widget.halfMinutes}, poi aggiungi l’extra.');return;}
  setState((){_saving=true;_error=null;});
  try{await matchGuardedRpc(Supabase.instance.client,context,this,'match_goal_save',params:{'p_match_id':widget.matchId,'p_event_id':widget.initial?['id'],'p_request_id':_request,'p_expected_revision':widget.revision,'p_data':{
   'team_side':_side,'goal_kind':_kind,'player_id':_ownAuthor?_player:null,
   'related_player_id':_hasAssist&&_side=='own'&&_assist.isNotEmpty?_assist:null,
   'scorer_name':_ownAuthor?null:_scorer.text.trim(),'period':_period,'period_minute':int.parse(_minute.text.trim()),'extra_minute':int.parse(_extra.text.trim()),
   'has_assist':_kind=='normal'&&_hasAssist,'opponent_assist_name':_hasAssist&&_side=='opponent'?_opponentAssist.text.trim():null,
   'shot_zone':_shotZone,'assist_zone':_hasAssist?_assistZone:null,'goal_note':_note.text.trim(),
  }});if(mounted){Navigator.pop(context,true);}}
  on PostgrestException catch(e){debugPrint('Salvataggio gol: $e');if(mounted){setState(()=>_error=e.code=='PT409'?'Tabellino modificato. Chiudi e ricarica.':e.code=='22023'?e.message:'Salvataggio non confermato. Verifica permessi e connessione.');}}
  catch(e){debugPrint('Salvataggio gol: $e');if(mounted){setState(()=>_error='Connessione non disponibile. Verifica il tabellino prima di riaprire il modulo.');}}
  finally{if(mounted){setState(()=>_saving=false);}}
 }
 @override Widget build(BuildContext context)=>PopScope(canPop:!_saving,child:AlertDialog(title:Text(widget.initial==null?'Registra gol':'Modifica gol'),content:SingleChildScrollView(child:SizedBox(width:600,child:Form(key:_form,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  DropdownButtonFormField<String>(initialValue:_side,decoration:const InputDecoration(labelText:'Squadra beneficiaria del gol'),items:const[DropdownMenuItem(value:'own',child:Text('Nostra squadra')),DropdownMenuItem(value:'opponent',child:Text('Avversari'))],onChanged:_saving?null:(v){if(v!=null){setState((){_side=v;_resetActors();});}}),const SizedBox(height:16),
  DropdownButtonFormField<String>(initialValue:_kind,decoration:const InputDecoration(labelText:'Tipo'),items:const[DropdownMenuItem(value:'normal',child:Text('Gol normale')),DropdownMenuItem(value:'penalty',child:Text('Rigore segnato')),DropdownMenuItem(value:'own_goal',child:Text('Autogol'))],onChanged:_saving?null:(v){if(v!=null){setState((){_kind=v;_resetActors();});}}),const SizedBox(height:16),
  if(_kind=='own_goal')const Padding(padding:EdgeInsets.only(bottom:12),child:Text('La squadra beneficiaria è quella che guadagna il gol; l’autore è dell’altra squadra. La zona è quella del suo ultimo tocco.')),
  if(_ownAuthor)DropdownButtonFormField<String>(key:ValueKey('author_${_side}_$_kind'),initialValue:_player,isExpanded:true,decoration:const InputDecoration(labelText:'Autore — nostro convocato'),items:_players(),onChanged:_saving?null:(v)=>_player=v??'')
  else TextFormField(controller:_scorer,enabled:!_saving,maxLength:120,decoration:const InputDecoration(labelText:'Autore avversario (facoltativo)')),
  const SizedBox(height:16),OutlinedButton.icon(onPressed:_saving?null:()=>_zone(false),icon:const Icon(Icons.grid_on),label:Text('Zona tiro / tocco: ${_shotZone??'non nota'}')),
  const SizedBox(height:8),Text('Riferimento: ${_ownAuthor?'nostra squadra':'squadra avversaria'} attacca verso l’alto nella griglia.'),
  if(_kind=='normal')...[
   const SizedBox(height:12),SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Assist presente'),subtitle:const Text('Attiva anche se conosci la zona ma non l’autore.'),value:_hasAssist,onChanged:_saving?null:(v)=>setState((){_hasAssist=v;if(!v){_assist='';_assistZone=null;_opponentAssist.clear();}})),
   if(_hasAssist)...[
    if(_side=='own')DropdownButtonFormField<String>(key:ValueKey('assist_${_side}_$_kind'),initialValue:_assist,isExpanded:true,decoration:const InputDecoration(labelText:'Assistente — nostro convocato (facoltativo)'),items:_players(),onChanged:_saving?null:(v)=>_assist=v??'')
    else TextFormField(controller:_opponentAssist,enabled:!_saving,maxLength:120,decoration:const InputDecoration(labelText:'Assistente avversario (facoltativo)')),
    const SizedBox(height:12),OutlinedButton.icon(onPressed:_saving?null:()=>_zone(true),icon:const Icon(Icons.grid_on),label:Text('Zona di partenza assist: ${_assistZone??'non nota'}')),
   ],
  ],
  const SizedBox(height:16),DropdownButtonFormField<int>(initialValue:_period,decoration:const InputDecoration(labelText:'Tempo'),items:const[DropdownMenuItem(value:1,child:Text('Primo tempo')),DropdownMenuItem(value:2,child:Text('Secondo tempo'))],onChanged:_saving?null:(v){if(v!=null){_period=v;}}),
  const SizedBox(height:16),TextFormField(controller:_minute,enabled:!_saving,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:'Minuto NEL tempo (0–${widget.halfMinutes})'),validator:(v)=>_number(v,widget.halfMinutes)),
  const SizedBox(height:12),TextFormField(controller:_extra,enabled:!_saving,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Minuti di recupero extra (0 se nessuno)'),validator:(v)=>_number(v,30)),
  const SizedBox(height:16),TextFormField(controller:_note,enabled:!_saving,maxLength:500,minLines:2,maxLines:4,decoration:const InputDecoration(labelText:'Note sul gol',hintText:'Cross sul secondo palo, palla recuperata alta, deviazione…')),
  if(_error!=null)Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
 ])))),actions:[TextButton(onPressed:_saving?null:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:_saving?null:_save,child:Text(_saving?'Salvataggio…':'Salva gol'))]));
}
