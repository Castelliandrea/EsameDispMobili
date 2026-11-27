import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'match_edit_guard.dart';

class MatchStartingLineupCorrectionPanel extends StatefulWidget{
 const MatchStartingLineupCorrectionPanel({super.key,required this.matchId,required this.onChanged});final String matchId;final Future<void> Function() onChanged;
 @override State<MatchStartingLineupCorrectionPanel> createState()=>_CorrectionState();
}
class _CorrectionState extends State<MatchStartingLineupCorrectionPanel> with MatchEditTracking<MatchStartingLineupCorrectionPanel>{
 final _client=Supabase.instance.client;final _reason=TextEditingController();
 List<Map<String,dynamic>> _players=[],_positions=[];Map<String,String> _assigned={};
 String? _sourceVersion,_error,_formationName;int _revision=0,_ticket=0;
 bool _loading=true,_busy=false,_initialized=false,_canManage=false,_dirty=false,_clearTactics=false;
 @override bool get hasUnsavedMatchEdits=>_dirty;
 @override String get matchEditLabel=>'Correzione formazione iniziale';
 @override void initState(){super.initState();_load();}
 @override void didUpdateWidget(covariant MatchStartingLineupCorrectionPanel oldWidget){super.didUpdateWidget(oldWidget);if(oldWidget.matchId!=widget.matchId){_load();}}
 @override void dispose(){_reason.dispose();super.dispose();}
 Future<void> _load()async{
  final ticket=++_ticket;setState((){_loading=true;_canManage=false;_error=null;});
  try{final d=Map<String,dynamic>.from(await matchGuardedRpc(_client,context,this,'match_starting_lineup_correction_get',params:{'p_match_id':widget.matchId}) as Map);
   if(!mounted||ticket!=_ticket){return;}
   setState((){_initialized=d['initialized']==true;_canManage=d['can_manage']==true;_revision=(d['game_revision'] as num).toInt();_sourceVersion=d['lineup_version_id'] as String?;
    final f=d['formation'] as Map?;_formationName=f?['name'] as String?;
    _positions=((f?['positions'] as List?)??[]).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    _players=(d['players'] as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    _assigned={for(final a in d['assignments'] as List)(a as Map)['position_id'] as String:a['player_id'] as String};
    _dirty=false;_clearTactics=false;_reason.clear();});
  }catch(e){debugPrint('Correzione formazione036: $e');if(mounted&&ticket==_ticket){setState(()=>_error='Formazione iniziale non disponibile. Verifica la connessione e l’incarico, poi riprova.');}}
  finally{if(mounted&&ticket==_ticket){setState(()=>_loading=false);}}
 }
 Future<bool> _confirm(String title,String text)async=>await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(title),content:Text(text),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Conferma'))]))==true;
 Future<void> _reload()async{if(_dirty&&!await _confirm('Scartare la correzione locale?','Le scelte e il motivo non salvati saranno scartati.')){return;}if(mounted){await _load();}}
 Future<void> _save()async{
  if(_busy){return;}
  if(_assigned.length!=_positions.length||_positions.isEmpty){setState(()=>_error='Assegna tutti i titolari del modulo fotografato.');return;}
  if(_assigned.values.toSet().length!=_assigned.length){setState(()=>_error='Un giocatore non può occupare due posizioni.');return;}
  if(_reason.text.trim().length<10){setState(()=>_error='Descrivi il motivo della correzione (almeno 10 caratteri).');return;}
  setState((){_busy=true;_error=null;});
  try{if(!await _confirm('Correggere la formazione iniziale?', 'Sarà conservata la vecchia versione. Non vengono cancellati gol, cartellini o cambi. Ordine e risultato richiederanno nuova verifica.${_clearTactics?' Hai autorizzato l’azzeramento di capitano e piazzati: dovrai ricompilarli.':''}')){return;}
   if (!mounted) {
     return;
   }
   await matchGuardedRpc(_client,context,this,'match_starting_lineup_correct',params:{'p_match_id':widget.matchId,'p_expected_game_revision':_revision,'p_expected_lineup_version':_sourceVersion,
    'p_assignments':_assigned.entries.map((e)=>{'position_id':e.key,'player_id':e.value}).toList(),'p_reason':_reason.text.trim(),'p_clear_tactical_plan':_clearTactics});
   if(mounted){setState(()=>_dirty=false);await widget.onChanged();if(mounted){await _load();}}
  }on PostgrestException catch(e){debugPrint('Correzione formazione036: $e');if(mounted){setState(()=>_error=e.code=='PT409'?'Consuntivo cambiato. Ricarica prima di correggere.':e.code=='22023'?e.message:'Operazione non confermata. Verifica incarico e connessione.');}}
  catch(e){debugPrint('Correzione formazione036: $e');if(mounted){setState(()=>_error='Risposta non confermata. Ricarica per verificare prima di riprovare.');}}
  finally{if(mounted){setState(()=>_busy=false);}}
 }
 List<DropdownMenuItem<String>> _options(String slot){
  final used=_assigned.entries.where((e)=>e.key!=slot).map((e)=>e.value).toSet();
  final choices=<DropdownMenuItem<String>>[const DropdownMenuItem(value:'',child:Text('Posizione da assegnare')),
   ..._players.where((p)=>!used.contains(p['player_id'])).map((p)=>DropdownMenuItem(value:p['player_id'] as String,child:Text('${p['shirt_number']??'—'} · ${p['name']}',overflow:TextOverflow.ellipsis)))];
  final current=_assigned[slot];if(current!=null&&!choices.any((p)=>p.value==current)){choices.add(DropdownMenuItem(value:current,child:const Text('Assegnazione da verificare')));}return choices;
 }
 @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  const Divider(height:32),Text('Correzione formazione iniziale del consuntivo',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:12),
  Wrap(spacing:8,runSpacing:8,children:[if(!_loading&&_canManage)FilledButton.icon(onPressed:_busy||!_dirty?null:_save,icon:const Icon(Icons.history_edu),label:const Text('Salva correzione tracciata')),TextButton.icon(onPressed:_busy||_loading?null:_reload,icon:const Icon(Icons.refresh),label:const Text('Ricarica'))]),
  if(_loading)const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator()))
  else if(!_initialized)const Text('Prima del consuntivo usa il normale pannello Formazione.')
  else ...[
   if(!_canManage)const Text('Sola lettura. Correzione consentita solo allo staff autorizzato nel consuntivo aperto.'),
   Text('Modulo fotografato: ${_formationName??'non disponibile'} · ${_assigned.length}/${_positions.length} titolari'),
   const Text('Non è un cambio durante la partita: serve a correggere chi ha iniziato dal primo minuto. Puoi usare solo i convocati fotografati e non cambiare qui la struttura del modulo.'),
   ..._positions.map((p){final slot=p['id'] as String;return Padding(padding:const EdgeInsets.only(top:12),child:InputDecorator(decoration:InputDecoration(labelText:'${p['code']} · ${p['label']}'),child:DropdownButtonHideUnderline(child:DropdownButton<String>(value:_assigned[slot]??'',isExpanded:true,items:_options(slot),onChanged:!_canManage||_busy?null:(v)=>setState((){if(v==null||v.isEmpty){_assigned.remove(slot);}else{_assigned[slot]=v;}_dirty=true;})))));}),
   const SizedBox(height:16),TextField(controller:_reason,enabled:_canManage&&!_busy,minLines:2,maxLines:4,maxLength:500,decoration:const InputDecoration(labelText:'Motivo della correzione (obbligatorio)'),onChanged:(_){if(!_dirty){setState(()=>_dirty=true);}}),
   CheckboxListTile(contentPadding:EdgeInsets.zero,value:_clearTactics,onChanged:!_canManage||_busy?null:(v)=>setState((){_clearTactics=v==true;_dirty=true;}),title:const Text('Autorizzo l’azzeramento di capitano e piazzati.'),subtitle:const Text('Necessario solo se gli incarichi non sono compatibili con i titolari corretti. Potrai ricompilarli nel pannello piazzati, indicando un motivo.')),
  ],
  if(_error!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
 ]);
}
