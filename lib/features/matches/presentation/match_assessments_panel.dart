import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'match_edit_guard.dart';

const _playerText=<String,String>{'strengths':'Punti di forza','improvements':'Aspetti da migliorare','notes':'Note sulla partita'};
const _teamRatings=<String,String>{'overall_rating':'Voto complessivo','athletic_rating':'Livello atletico','technical_rating':'Livello tecnico','tactical_rating':'Livello tattico','personality_rating':'Personalità'};
const _teamText=<String,String>{'performance':'Prestazione collettiva','strengths':'Punti di forza','improvements':'Aspetti da migliorare','notes':'Note'};
String _vote(dynamic x)=>x==null||x.toString().isEmpty?'Senza voto':x.toString().replaceAll('.',',');

class MatchAssessmentsPanel extends StatefulWidget{
 const MatchAssessmentsPanel({super.key,required this.matchId,required this.onChanged});final String matchId;final Future<void> Function() onChanged;
 @override State<MatchAssessmentsPanel> createState()=>_AssessmentState();
}
class _AssessmentState extends State<MatchAssessmentsPanel> with MatchEditTracking<MatchAssessmentsPanel>{
 final _client=Supabase.instance.client;bool _loading=true,_busy=false,_canManage=false,_finalized=false,_stale=false,_dirty=false;
 int _revision=0,_ticket=0;String? _sourceFinalization,_error;String _scale='',_request=const Uuid().v4();
 List<Map<String,dynamic>> _players=[],_history=[];Map<String,Map<String,dynamic>> _reviews={},_teams={};
 @override bool get hasUnsavedMatchEdits=>_dirty;
 @override String get matchEditLabel=>'Voti e valutazioni della partita';
 @override void initState(){super.initState();_load();}
 @override void didUpdateWidget(covariant MatchAssessmentsPanel oldWidget){super.didUpdateWidget(oldWidget);if(oldWidget.matchId!=widget.matchId){_load();}}
 Future<void> _load()async{
  final ticket=++_ticket;setState((){_loading=true;_canManage=false;_error=null;});
  try{final d=Map<String,dynamic>.from(await matchGuardedRpc(_client,context,this,'match_assessment_get',params:{'p_match_id':widget.matchId}) as Map);
   if(!mounted||ticket!=_ticket){return;}
   setState((){_revision=(d['revision'] as num).toInt();_sourceFinalization=d['finalization_id'] as String?;_finalized=d['finalized']==true;_stale=d['stale']==true;_canManage=d['can_manage']==true;_scale=d['scale']?.toString()??'';
    _players=(d['players'] as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();_history=(d['history'] as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    final current=Map<String,dynamic>.from((d['current'] as Map?)??{});_reviews={};
    for(final x in (current['players'] as List?)??[]){final r=Map<String,dynamic>.from(x as Map);_reviews[r['player_id'] as String]=r;}
    final teams=Map<String,dynamic>.from((current['teams'] as Map?)??{});_teams={for(final side in ['own','opponent'])side:Map<String,dynamic>.from((teams[side] as Map?)??{})};
    _dirty=false;_request=const Uuid().v4();});
  }catch(e){debugPrint('Valutazioni038: $e');if(mounted&&ticket==_ticket){setState(()=>_error='Valutazioni non disponibili. Verifica la connessione e l’incarico, poi riprova.');}}
  finally{if(mounted&&ticket==_ticket){setState(()=>_loading=false);}}
 }
 Future<bool> _confirm(String title,String text)async=>await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(title),content:Text(text),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Conferma'))]))==true;
 Future<void> _reload()async{if(_dirty&&!await _confirm('Scartare le valutazioni locali?','Voti e note non salvati andranno persi.')){return;}if(mounted){await _load();}}
 Future<void> _player(Map<String,dynamic> p)async{
  if(_busy){return;}setState(()=>_busy=true);
  try{final id=p['player_id'] as String;final r=await showDialog<Map<String,dynamic>>(context:context,barrierDismissible:false,builder:(_)=>_AssessmentEditor(
   title:'${p['shirt_number']??'—'} · ${p['name']}',initial:_reviews[id]??{},ratings:const{'rating':'Voto partita'},texts:_playerText,textLimit:1000,
   readOnly:!_canManage,allowRatings:p['used']==true));
   if(r!=null&&mounted){setState((){_reviews[id]={'player_id':id,...r};_dirty=true;_request=const Uuid().v4();});}
  }finally{if(mounted){setState(()=>_busy=false);}}
 }
 Future<void> _team(String side)async{
  if(_busy){return;}setState(()=>_busy=true);
  try{final r=await showDialog<Map<String,dynamic>>(context:context,barrierDismissible:false,builder:(_)=>_AssessmentEditor(title:side=='own'?'Valutazione nostra squadra':'Valutazione avversari',initial:_teams[side]??{},ratings:_teamRatings,texts:_teamText,textLimit:2000,readOnly:!_canManage,allowRatings:true));
   if(r!=null&&mounted){setState((){_teams[side]=r;_dirty=true;_request=const Uuid().v4();});}
  }finally{if(mounted){setState(()=>_busy=false);}}
 }
 Map<String,dynamic> _payload()=>{'players':_reviews.values.map((r)=><String,dynamic>{'player_id':r['player_id'],'rating':r['rating'],for(final k in _playerText.keys)k:r[k]}).toList(),
 'teams':{for(final side in ['own','opponent'])side:{for(final k in [..._teamRatings.keys,..._teamText.keys])k:_teams[side]?[k]}}};
 void _report(Object e){debugPrint('Valutazioni038: $e');if(mounted){setState(()=>_error=e is PostgrestException?(e.code=='PT409'?'Valutazioni o chiusura cambiate. Ricarica prima di salvare.':e.code=='22023'?e.message:'Operazione non confermata. Verifica incarico e connessione.'):'Risposta non confermata. Ricarica per verificare prima di riprovare.');}}
 Future<void> _persist(Map<String,dynamic> payload)async{
  await matchGuardedRpc(_client,context,this,'match_assessment_save',params:{'p_match_id':widget.matchId,'p_expected_revision':_revision,'p_expected_finalization_id':_sourceFinalization,'p_request_id':_request,'p_data':payload});
  if(mounted){setState(()=>_dirty=false);await widget.onChanged();if(mounted){await _load();}}
 }
 Future<void> _save()async{
  if(_busy){return;}setState((){_busy=true;_error=null;});
  try{if(await _confirm('Salvare le valutazioni?', 'Sarà creata una nuova versione di voti e note. Minuti, risultato e cartellini non verranno modificati.')){await _persist(_payload());}}
  catch(e){_report(e);}finally{if(mounted){setState(()=>_busy=false);}}
 }
 Future<void> _clear()async{
  if(_busy){return;}setState(()=>_busy=true);
  try{if(await _confirm('Azzerare voti e note della chiusura attuale?', 'Verrà salvata una versione vuota. Le versioni precedenti restano nello storico. Anche eventuali modifiche locali di questo pannello saranno scartate.')){_request=const Uuid().v4();await _persist({'players':<dynamic>[],'teams':<String,dynamic>{}});}}
  catch(e){_report(e);}finally{if(mounted){setState(()=>_busy=false);}}
 }
 Future<void> _version(Map<String,dynamic> h)async{
  if(_busy){return;}setState(()=>_busy=true);
  try{final d=Map<String,dynamic>.from(await matchGuardedRpc(_client,context,this,'match_assessment_get_version',params:{'p_match_id':widget.matchId,'p_version_id':h['id']}) as Map);
   if(mounted){await showDialog<void>(context:context,builder:(c)=>_AssessmentHistory(data:d));}}
  catch(e){_report(e);}finally{if(mounted){setState(()=>_busy=false);}}
 }
 @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  const Divider(height:32),Text('Voti e valutazioni della partita',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:12),
  Wrap(spacing:8,runSpacing:8,children:[if(!_loading&&_canManage)FilledButton.icon(onPressed:_busy||!_dirty?null:_save,icon:const Icon(Icons.save_outlined),label:const Text('Salva valutazioni')),
   if(!_loading&&_canManage&&_history.isNotEmpty)OutlinedButton(onPressed:_busy?null:_clear,child:const Text('Azzera voti e note')),
   TextButton.icon(onPressed:_busy||_loading?null:_reload,icon:const Icon(Icons.refresh),label:const Text('Ricarica'))]),
  if(_loading)const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator()))
  else ...[
   if(!_finalized)const Text('Finalizza prima la partita. Le valutazioni dello storico rimangono consultabili.'),
   if(_stale)const Padding(padding:EdgeInsets.symmetric(vertical:8),child:Text('Le ultime valutazioni appartengono a una chiusura precedente. Non vengono applicate automaticamente alla nuova: usa lo storico come riferimento e ricompila.')),
   if(_dirty)const Padding(padding:EdgeInsets.symmetric(vertical:8),child:Text('Modifiche non salvate.')),
   if(_finalized)...[
    Text(_scale),if(!_canManage)const Text('Sola lettura per il tuo incarico.'),const SizedBox(height:12),
    Card(child:ListTile(title:const Text('Nostra squadra'),subtitle:Text('Voto complessivo: ${_vote(_teams['own']?['overall_rating'])}'),trailing:const Icon(Icons.chevron_right),onTap:_busy?null:()=>_team('own'))),
    Card(child:ListTile(title:const Text('Avversari'),subtitle:Text('Voto complessivo: ${_vote(_teams['opponent']?['overall_rating'])}'),trailing:const Icon(Icons.chevron_right),onTap:_busy?null:()=>_team('opponent'))),
    const SizedBox(height:12),Text('Giocatori',style:Theme.of(context).textTheme.titleMedium),
    ..._players.map((p)=>Card(child:ListTile(title:Text('${p['shirt_number']??'—'} · ${p['name']}'),subtitle:Text('${p['used']==true?'${p['minutes']} min':'Non utilizzato: solo note'} · ${_vote(_reviews[p['player_id']]?['rating'])}'),trailing:const Icon(Icons.edit_note),onTap:_busy?null:()=>_player(p)))),
   ],
   if(_history.isNotEmpty)...[const SizedBox(height:12),Text('Ultime versioni',style:Theme.of(context).textTheme.titleMedium),..._history.map((h)=>TextButton(onPressed:_busy?null:()=>_version(h),child:Align(alignment:Alignment.centerLeft,child:Text('Versione ${h['revision']} · ${h['saved_at']}'))))],
  ],
  if(_error!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
  const SizedBox(height:12),const Text('Le medie voto usano solo le valutazioni della chiusura attiva. Voti e note non riaprono la partita e non cambiano gli eventi. Nessuna pubblicazione automatica ai giocatori.'),
 ]);
}
class _AssessmentEditor extends StatefulWidget{
 const _AssessmentEditor({required this.title,required this.initial,required this.ratings,required this.texts,required this.textLimit,required this.readOnly,required this.allowRatings});
 final String title;final Map<String,dynamic> initial;final Map<String,String> ratings,texts;final int textLimit;final bool readOnly,allowRatings;
 @override State<_AssessmentEditor> createState()=>_EditorState();
}
class _EditorState extends State<_AssessmentEditor>{
 final _form=GlobalKey<FormState>();late final Map<String,TextEditingController> _controls;
 @override void initState(){super.initState();_controls={for(final key in [...widget.ratings.keys,...widget.texts.keys])key:TextEditingController(text:widget.initial[key]?.toString()??'')};}
 @override void dispose(){for(final c in _controls.values){c.dispose();}super.dispose();}
 String? _validate(String? value){final t=(value??'').trim();if(t.isEmpty){return null;}final n=double.tryParse(t.replaceAll(',','.'));if(n==null||!n.isFinite||n<1||n>10||(n*2).roundToDouble()!=n*2){return 'Da 1 a 10, anche mezzi punti (es. 6,5)';}return null;}
 void _apply(){if(!_form.currentState!.validate()){return;}Navigator.pop(context,<String,dynamic>{for(final k in widget.ratings.keys)k:!widget.allowRatings||_controls[k]!.text.trim().isEmpty?null:double.parse(_controls[k]!.text.trim().replaceAll(',','.')),
 for(final k in widget.texts.keys)k:_controls[k]!.text.trim()});}
 @override Widget build(BuildContext context)=>AlertDialog(title:Text(widget.title),content:SingleChildScrollView(child:SizedBox(width:580,child:Form(key:_form,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  Text(widget.allowRatings?'Voti facoltativi da 1 a 10. Lascia vuoto per senza voto.':'Giocatore non utilizzato: puoi scrivere note, ma non assegnare un voto numerico.'),
  ...widget.ratings.entries.map((e)=>Padding(padding:const EdgeInsets.only(top:12),child:TextFormField(controller:_controls[e.key],enabled:!widget.readOnly&&widget.allowRatings,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:e.value),validator:widget.allowRatings?_validate:null))),
  ...widget.texts.entries.map((e)=>Padding(padding:const EdgeInsets.only(top:12),child:TextFormField(controller:_controls[e.key],enabled:!widget.readOnly,minLines:2,maxLines:4,maxLength:widget.textLimit,decoration:InputDecoration(labelText:e.value)))),
 ])))),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:Text(widget.readOnly?'Chiudi':'Annulla')),if(!widget.readOnly)FilledButton(onPressed:_apply,child:const Text('Applica al pannello'))]);
}
class _AssessmentHistory extends StatelessWidget{
 const _AssessmentHistory({required this.data});final Map<String,dynamic> data;
 List<Widget> _fields(Map<String,dynamic> value,Map<String,String> labels)=>labels.entries.where((e)=>value[e.key]!=null&&value[e.key].toString().isNotEmpty).map((e)=>Padding(padding:const EdgeInsets.only(bottom:6),child:Text('${e.value}: ${value[e.key]}'))).toList();
 @override Widget build(BuildContext context){final p=Map<String,dynamic>.from(data['payload'] as Map);final teams=Map<String,dynamic>.from(p['teams'] as Map);return AlertDialog(title:Text('Storico — versione ${data['revision']}'),content:SingleChildScrollView(child:SizedBox(width:620,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  const Text('Versione storica in sola lettura; non viene applicata automaticamente.'),Text('Salvata: ${data['saved_at']}'),const SizedBox(height:12),
  for(final side in ['own','opponent'])...[Text(side=='own'?'Nostra squadra':'Avversari',style:Theme.of(context).textTheme.titleMedium),..._fields(Map<String,dynamic>.from((teams[side] as Map?)??{}),{..._teamRatings,..._teamText}),const Divider()],
  for(final raw in p['players'] as List)...[Text((raw as Map)['name']?.toString()??'Giocatore',style:Theme.of(context).textTheme.titleMedium),..._fields(Map<String,dynamic>.from(raw),{'rating':'Voto',..._playerText}),const Divider()],
 ]))),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Chiudi'))]);}
}
