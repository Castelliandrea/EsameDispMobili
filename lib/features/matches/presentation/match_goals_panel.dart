import '../data/matches_repository.dart';
import 'match_edit_guard.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'match_goal_editor.dart';

class MatchGoalsPanel extends StatefulWidget{
 const MatchGoalsPanel({super.key,required this.matchId,required this.onChanged});final String matchId;final Future<void> Function() onChanged;
 @override State<MatchGoalsPanel> createState()=>_MatchGoalsPanelState();
}
class _MatchGoalsPanelState extends State<MatchGoalsPanel>{
 final _client=Supabase.instance.client;
 bool _loading=true,_busy=false,_initialized=false,_canInitialize=false,_canManage=false,_canReset=false;
 int _revision=0,_half=45,_own=0,_opp=0,_ticket=0;String? _matchVersion,_error;
 List<Map<String,dynamic>> _players=[],_items=[],_history=[];List<String> _issues=[];
 @override void initState(){super.initState();_load();}
 @override void didUpdateWidget(covariant MatchGoalsPanel oldWidget){super.didUpdateWidget(oldWidget);if(oldWidget.matchId!=widget.matchId){_load();}}
 Future<void> _load()async{
  final ticket=++_ticket;setState((){_loading=true;_error=null;});
  try{final raw=await matchGuardedRpc(_client,context,this,'match_game_get_v2',params:{'p_match_id':widget.matchId});if(!mounted||ticket!=_ticket){return;}
   final d=Map<String,dynamic>.from(raw as Map);setState((){_initialized=d['initialized']==true;_canInitialize=d['can_initialize']==true;_canManage=d['can_manage']==true;_canReset=d['can_reset']==true;
    _revision=(d['revision'] as num).toInt();_half=(d['half_minutes'] as num).toInt();_own=(d['own_goals'] as num).toInt();_opp=(d['opponent_goals'] as num).toInt();_matchVersion=d['match_version'];
    _players=(d['players'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();_items=(d['items'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();_history=(d['history'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();_issues=(d['issues'] as List).map((e)=>e.toString()).toList();});
  }catch(e){debugPrint('Tabellino gol: $e');if(mounted&&ticket==_ticket){setState(()=>_error='Tabellino non disponibile. Verifica la connessione e l’incarico, poi riprova.');}}
  finally{if(mounted&&ticket==_ticket){setState(()=>_loading=false);}}
 }
 Future<bool> _confirm(String title,String text)async=>await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(title),content:Text(text),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Conferma'))]))==true;
 Future<void> _refreshAfterChange()async{await widget.onChanged();if(mounted){await _load();}}
 Future<void> _mutate(String rpc,Map<String,dynamic> params)async{
  if(_busy){return;}setState((){_busy=true;_error=null;});
  try{await matchGuardedRpc(_client,context,this,rpc,params:{'p_match_id':widget.matchId,...params});if(mounted){await _refreshAfterChange();}}
  on PostgrestException catch(e){debugPrint('Gestione gara: $e');if(mounted){setState(()=>_error=e.code=='PT409'?'Dati cambiati. Ricarica prima di riprovare.':e.code=='22023'?e.message:'Operazione non confermata. Verifica incarico e connessione.');}}
  catch(e){debugPrint('Gestione gara: $e');if(mounted){setState(()=>_error='Connessione non disponibile. Ricarica per verificare.');}}
  finally{if(mounted){setState(()=>_busy=false);}}
 }
 Future<void> _initialize()async{
  if(!await _confirm('Avviare il consuntivo?', 'Conferma che la partita è terminata. Distinta, formazione e piano tattico saranno fotografati e bloccati. Le statistiche non saranno ancora finalizzate.')){return;}
  if(mounted){await _mutate('match_game_initialize',{'p_expected_updated_at':_matchVersion});}
 }
 Future<void> _edit([Map<String,dynamic>? item])async{
  if(_busy){return;}setState(()=>_busy=true);
  try{final saved=await showMatchGoalEditor(context,matchId:widget.matchId,revision:_revision,halfMinutes:_half,players:_players,initial:item);if(saved==true&&mounted){await _refreshAfterChange();}}
  finally{if(mounted){setState(()=>_busy=false);}}
 }
 Future<void> _archive(Map<String,dynamic> e)async{
  if(!await _confirm('Rimuovere il gol?', 'Verrà archiviato, escluso dai conteggi e dalle future statistiche delle zone. Lo storico sarà conservato.')){return;}
  if(mounted){await _mutate('match_goal_archive',{'p_event_id':e['id'],'p_expected_revision':_revision});}
 }
 Future<void> _reset()async{
  if(!await _confirm('Tornare alla preparazione?', 'Consentito soltanto senza eventi o dati gara, anche archiviati. La formazione rimarrà salvata.')){return;}
  if(mounted){await _mutate('match_game_reset_empty',{'p_expected_revision':_revision});}
 }
 String _time(Map<String,dynamic> e){final extra=(e['extra_minute'] as num?)?.toInt()??0;return '${e['period']}T · ${e['minute']}${extra>0?'+$extra':''}′';}
 Widget _line(String label,dynamic value)=>Padding(padding:const EdgeInsets.only(bottom:8),child:Text('$label: ${value??'non nota'}'));
 @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  const Divider(height:32),Text('Tabellino gol — consuntivo in bozza',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:12),
  Wrap(spacing:8,runSpacing:8,children:[
   if(!_loading&&_canInitialize)FilledButton.icon(onPressed:_busy?null:_initialize,icon:const Icon(Icons.playlist_add_check),label:const Text('Avvia consuntivo')),
   if(!_loading&&_canManage)FilledButton.icon(onPressed:_busy?null:()=>_edit(),icon:const Icon(Icons.sports_soccer),label:const Text('Registra gol')),
   if(!_loading&&_canReset)OutlinedButton(onPressed:_busy?null:_reset,child:const Text('Torna alla preparazione')),
   TextButton.icon(onPressed:_busy||_loading?null:_load,icon:const Icon(Icons.refresh),label:const Text('Ricarica')),
  ]),
  if(_loading)const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator()))
  else if(!_initialized)...[const Text('Consuntivo dopo partita, con convocati e formazione salvati.'),..._issues.map((s)=>Padding(padding:const EdgeInsets.only(top:6),child:Text('• $s')))]
  else ...[
   Text('Gol registrati: $_own — $_opp',style:Theme.of(context).textTheme.headlineSmall),const Text('Nostra squadra — avversari. Conteggio provvisorio, non risultato ufficiale confermato.'),
   if(_items.isEmpty)const Padding(padding:EdgeInsets.symmetric(vertical:16),child:Text('Nessun gol registrato. Zero eventi non conferma automaticamente uno 0–0.')),
   ..._items.map((e)=>Card(child:ExpansionTile(title:Text('${_time(e)} · ${e['team_side']=='own'?'Nostra squadra':'Avversari'}'),subtitle:Text('${e['goal_kind']=='own_goal'?'Autogol':e['goal_kind']=='penalty'?'Rigore':'Gol'} · ${e['scorer_name']??'Autore non indicato'}'),expandedCrossAxisAlignment:CrossAxisAlignment.start,childrenPadding:const EdgeInsets.fromLTRB(16,0,16,16),children:[
    _line('Origine tiro / tocco',e['shot_zone']),
    if(e['has_assist']==true)...[_line('Assistente',e['assist_name']??'non indicato'),_line('Origine assist',e['assist_zone'])]
    else const Padding(padding:EdgeInsets.only(bottom:8),child:Text('Assist non registrato.')),
    if((e['goal_note']?.toString()??'').isNotEmpty)_line('Note',e['goal_note']),
    const Padding(padding:EdgeInsets.only(bottom:12),child:Text('Griglia: attacco della squadra dell’autore verso l’alto, anche nei gol subiti.')),
    if(_canManage)Wrap(spacing:8,runSpacing:8,children:[OutlinedButton.icon(onPressed:_busy?null:()=>_edit(e),icon:const Icon(Icons.edit_outlined),label:const Text('Modifica')),TextButton.icon(onPressed:_busy?null:()=>_archive(e),icon:const Icon(Icons.archive_outlined),label:const Text('Rimuovi gol'))]),
   ]))),
   if(_history.isNotEmpty)...[const SizedBox(height:12),Text('Ultime operazioni',style:Theme.of(context).textTheme.titleMedium),..._history.map((h)=>Text('${matchDateTimeLabel(h['changed_at'])} · ${matchChangeLabel(h['action'])}'))],
  ],
  if(_error!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
  const SizedBox(height:12),const Text('Le zone indicano da dove parte il tiro o il passaggio, non dove arriva. Statistiche e mappe riassuntive saranno disponibili dopo la finalizzazione della partita.'),
 ]);
}
