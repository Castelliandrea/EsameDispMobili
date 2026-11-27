import 'match_edit_guard.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

Future<bool?> showMatchCardEditor(BuildContext context,{required String matchId,required int revision,required int halfMinutes,required List<Map<String,dynamic>> players,Map<String,dynamic>? initial})=>showDialog<bool>(context:context,barrierDismissible:false,builder:(_)=>_CardEditor(matchId:matchId,revision:revision,halfMinutes:halfMinutes,players:players,initial:initial));
class _CardEditor extends StatefulWidget{
 const _CardEditor({required this.matchId,required this.revision,required this.halfMinutes,required this.players,this.initial});
 final String matchId;final int revision,halfMinutes;final List<Map<String,dynamic>> players;final Map<String,dynamic>? initial;
 @override State<_CardEditor> createState()=>_CardEditorState();
}
class _CardEditorState extends State<_CardEditor>{
 final _form=GlobalKey<FormState>();final _request=const Uuid().v4();
 final _minute=TextEditingController(),_extra=TextEditingController(),_reason=TextEditingController();
 String _kind='yellow',_source='referee',_player='';int _period=1;bool _saving=false;String? _error;
 @override void initState(){super.initState();final e=widget.initial;_kind=e?['kind']??'yellow';_source=e?['source']??'referee';_player=e?['player_id']??'';_period=(e?['period'] as num?)?.toInt()??1;_minute.text=e?['period_minute']?.toString()??'0';_extra.text=e?['extra_minute']?.toString()??'0';_reason.text=e?['reason']??'';}
 @override void dispose(){for(final c in [_minute,_extra,_reason]){c.dispose();}super.dispose();}
 String? _number(String? raw,int max){final n=int.tryParse((raw??'').trim());return n==null||n<0||n>max?'Da 0 a $max':null;}
 Future<void> _save()async{
  if(_saving||!_form.currentState!.validate()){return;}
  if(_player.isEmpty){setState(()=>_error='Seleziona il giocatore.');return;}
  if(int.parse(_extra.text.trim())>0&&int.parse(_minute.text.trim())!=widget.halfMinutes){setState(()=>_error='Recupero solo al minuto ${widget.halfMinutes} del tempo.');return;}
  setState((){_saving=true;_error=null;});
  try{await matchGuardedRpc(Supabase.instance.client,context,this,'match_card_save_v2',params:{'p_match_id':widget.matchId,'p_event_id':widget.initial?['id'],'p_request_id':_request,'p_expected_revision':widget.revision,'p_data':{
   'kind':_kind,'source':_source,'player_id':_player,'period':_period,'period_minute':int.parse(_minute.text.trim()),'extra_minute':int.parse(_extra.text.trim()),'reason':_reason.text.trim(),
  }});if(mounted){Navigator.pop(context,true);}}
  on PostgrestException catch(e){debugPrint('Cartellino033: $e');if(mounted){setState(()=>_error=e.code=='PT409'?'Consuntivo cambiato. Chiudi e ricarica.':e.code=='22023'?e.message:'Salvataggio non confermato. Verifica permessi e connessione.');}}
  catch(e){debugPrint('Cartellino033: $e');if(mounted){setState(()=>_error='Risposta non confermata. Chiudi e ricarica prima di riprovare.');}}
  finally{if(mounted){setState(()=>_saving=false);}}
 }
 @override Widget build(BuildContext context)=>PopScope(canPop:!_saving,child:AlertDialog(title:Text(widget.initial==null?'Registra cartellino':'Modifica cartellino'),content:SingleChildScrollView(child:SizedBox(width:540,child:Form(key:_form,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  DropdownButtonFormField<String>(initialValue:_player,isExpanded:true,decoration:const InputDecoration(labelText:'Giocatore'),items:[const DropdownMenuItem(value:'',child:Text('Seleziona giocatore')),...widget.players.map((p)=>DropdownMenuItem(value:p['player_id'] as String,child:Text('${p['shirt_number']??'—'} · ${p['name']}',overflow:TextOverflow.ellipsis)))],onChanged:_saving?null:(v)=>_player=v??''),
  const SizedBox(height:16),DropdownButtonFormField<String>(initialValue:_kind,decoration:const InputDecoration(labelText:'Provvedimento'),isExpanded:true,items:const[DropdownMenuItem(value:'yellow',child:Text('Ammonizione')),DropdownMenuItem(value:'second_yellow',child:Text('Seconda ammonizione — espulsione')),DropdownMenuItem(value:'red',child:Text('Espulsione diretta'))],onChanged:_saving?null:(v){if(v!=null){setState(()=>_kind=v);}}),
  if(_kind=='second_yellow')const Padding(padding:EdgeInsets.only(top:12),child:Text('Questo evento vale come secondo giallo ed espulsione: non aggiungere un rosso per lo stesso episodio. Il primo giallo e l’ordine vengono verificati nell’anteprima; finché non sono coerenti, la partita resta in bozza.')),
  const SizedBox(height:16),DropdownButtonFormField<String>(initialValue:_source,decoration:const InputDecoration(labelText:'Fonte dell’osservazione'),items:const[DropdownMenuItem(value:'referee',child:Text('Arbitro')),DropdownMenuItem(value:'assistant_referee',child:Text('Assistente')),DropdownMenuItem(value:'fourth_official',child:Text('Quarto ufficiale')),DropdownMenuItem(value:'other',child:Text('Altra fonte'))],onChanged:_saving?null:(v){if(v!=null){_source=v;}}),
  const SizedBox(height:16),DropdownButtonFormField<int>(initialValue:_period,decoration:const InputDecoration(labelText:'Tempo'),items:const[DropdownMenuItem(value:1,child:Text('Primo tempo')),DropdownMenuItem(value:2,child:Text('Secondo tempo'))],onChanged:_saving?null:(v){if(v!=null){_period=v;}}),
  const SizedBox(height:16),TextFormField(controller:_minute,enabled:!_saving,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:'Minuto NEL tempo (0–${widget.halfMinutes})'),validator:(v)=>_number(v,widget.halfMinutes)),
  const SizedBox(height:12),TextFormField(controller:_extra,enabled:!_saving,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Minuti di recupero extra'),validator:(v)=>_number(v,30)),
  const SizedBox(height:16),TextFormField(controller:_reason,enabled:!_saving,maxLength:500,minLines:2,maxLines:4,decoration:const InputDecoration(labelText:'Motivo / dettaglio facoltativo')),
  if(_error!=null)Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
 ])))),actions:[TextButton(onPressed:_saving?null:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:_saving?null:_save,child:Text(_saving?'Salvataggio…':'Salva cartellino'))]));
}
