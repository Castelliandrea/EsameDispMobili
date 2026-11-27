import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../data/matches_repository.dart';
import 'match_edit_guard.dart';

class MatchFinalizationPanel extends StatefulWidget{
 const MatchFinalizationPanel({super.key,required this.matchId,required this.onChanged});final String matchId;final Future<void> Function() onChanged;
 @override State<MatchFinalizationPanel> createState()=>_FinalizationState();
}
class _FinalizationState extends State<MatchFinalizationPanel> with MatchEditTracking<MatchFinalizationPanel>{
 final _client=Supabase.instance.client;
 bool _loading=true,_busy=false,_finalized=false,_canFinalize=false,_canReopen=false,_cards=false,_subs=false,_acceptWarnings=false;
 int _revision=0,_ticket=0;String? _finalizationId,_error,_finalizedAt;String _request=const Uuid().v4();
 int? _own,_opponent;List<String> _blockers=[],_warnings=[];List<Map<String,dynamic>> _rows=[];String _policy='';
 @override bool get hasUnsavedMatchEdits=>_cards||_subs||_acceptWarnings;
 @override String get matchEditLabel=>'Verifiche di finalizzazione';
 @override void initState(){super.initState();_load();}
 @override void didUpdateWidget(covariant MatchFinalizationPanel oldWidget){super.didUpdateWidget(oldWidget);if(oldWidget.matchId!=widget.matchId){_load();}}
 Future<void> _load()async{
  final ticket=++_ticket;setState((){_loading=true;_canFinalize=false;_canReopen=false;_error=null;});
  try{final d=Map<String,dynamic>.from(await matchGuardedRpc(_client,context,this,'match_finalization_get',params:{'p_match_id':widget.matchId}) as Map);
   if(!mounted||ticket!=_ticket){return;}
   setState((){_finalized=d['finalized']==true;_canFinalize=d['can_finalize']==true;_canReopen=d['can_reopen']==true;_revision=(d['game_revision'] as num).toInt();
    _finalizationId=d['finalization_id'] as String?;_finalizedAt=d['finalized_at'] as String?;_own=(d['own_goals'] as num?)?.toInt();_opponent=(d['opponent_goals'] as num?)?.toInt();
    _rows=(d['rows'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();_blockers=(d['blockers'] as List).map((e)=>e.toString()).toList();_warnings=(d['warnings'] as List).map((e)=>e.toString()).toList();_policy=d['policy']?.toString()??'';
    _cards=false;_subs=false;_acceptWarnings=false;_request=const Uuid().v4();});
  }catch(e){debugPrint('Finalizzazione037: $e');if(mounted&&ticket==_ticket){setState(()=>_error='Finalizzazione non disponibile. Verifica la connessione e l’incarico, poi riprova.');}}
  finally{if(mounted&&ticket==_ticket){setState(()=>_loading=false);}}
 }
 Future<bool> _confirm(String title,String text)async=>await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(title),content:Text(text),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Conferma'))]))==true;
 Future<void> _reload()async{if(hasUnsavedMatchEdits&&!await _confirm('Ricaricare le verifiche?','Le spunte di revisione saranno azzerate.')){return;}if(mounted){await _load();}}
 void _report(Object e){debugPrint('Finalizzazione037: $e');if(mounted){setState(()=>_error=e is PostgrestException?(e.code=='PT409'?'Consuntivo cambiato. Ricarica prima di procedere.':e.code=='22023'?e.message:'Operazione non confermata. Verifica incarico e connessione.'):'Risposta non confermata. Premi Ricarica per verificare lo stato prima di riprovare.');}}
 Future<void> _refresh()async{if(!mounted){return;}setState((){_cards=false;_subs=false;_acceptWarnings=false;});await widget.onChanged();if(mounted){await _load();}}
 Future<void> _close()async{
  if(_busy){return;}
  if(!_cards||!_subs||(_warnings.isNotEmpty&&!_acceptWarnings)){setState(()=>_error='Completa tutte le verifiche richieste.');return;}
  setState((){_busy=true;_error=null;});
  try{if(!await _confirm('Finalizzare la partita?', 'Saranno salvati minuti, presenze, gol, assist e cartellini nelle statistiche della rosa. I dati gara saranno bloccati; per correggerli servirà una riapertura motivata.')){return;}
   if (!mounted) {
     return;
   }
   await matchGuardedRpc(_client,context,this,'match_game_finalize',params:{'p_match_id':widget.matchId,'p_request_id':_request,'p_expected_game_revision':_revision,'p_cards_complete':_cards,'p_substitutions_complete':_subs,'p_accept_warnings':_acceptWarnings});
   await _refresh();
  }catch(e){_report(e);}finally{if(mounted){setState(()=>_busy=false);}}
 }
 Future<void> _reopen()async{
  if(_busy||_finalizationId==null){return;}setState((){_busy=true;_error=null;});
  try{final reason=await showMatchCorrectionReason(context);if(reason==null||!mounted){return;}
   if(!await _confirm('Riaprire il consuntivo?', 'Le statistiche di questa chiusura verranno ritirate dai KPI, ma resteranno nello storico. Gol, cartellini e cambi non vengono cancellati. Dovrai verificare nuovamente ordine e risultato prima di una nuova finalizzazione.')){return;}
   if (!mounted) {
     return;
   }
   await matchGuardedRpc(_client,context,this,'match_game_reopen',params:{'p_match_id':widget.matchId,'p_finalization_id':_finalizationId,'p_request_id':const Uuid().v4(),'p_expected_game_revision':_revision,'p_reason':reason});
   await _refresh();
  }catch(e){_report(e);}finally{if(mounted){setState(()=>_busy=false);}}
 }
 @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  const Divider(height:32),Text('Finalizzazione e statistiche',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:12),
  Wrap(spacing:8,runSpacing:8,children:[if(!_loading&&_canFinalize)FilledButton.icon(onPressed:_busy?null:_close,icon:const Icon(Icons.lock_outline),label:const Text('Finalizza partita')),
   if(!_loading&&_canReopen)OutlinedButton.icon(onPressed:_busy?null:_reopen,icon:const Icon(Icons.lock_open),label:const Text('Riapri con motivo')),
   TextButton.icon(onPressed:_busy||_loading?null:_reload,icon:const Icon(Icons.refresh),label:const Text('Ricarica verifiche'))]),
  if(_loading)const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator()))
  else ...[
   Text(_finalized?'Consuntivo finalizzato: statistiche attive.':'Consuntivo aperto: statistiche non ancora pubblicate da questa chiusura.',style:Theme.of(context).textTheme.titleMedium),
   Text('Risultato nostra squadra — avversari: ${_own??'—'} — ${_opponent??'—'}'),
   if(_finalizedAt!=null)Text('Chiusura: ${matchDateTimeLabel(_finalizedAt)}'),
   const SizedBox(height:8),Text(_policy),
   if(_blockers.isNotEmpty)...[const SizedBox(height:12),Text('Prima di finalizzare',style:Theme.of(context).textTheme.titleMedium),..._blockers.map((s)=>Padding(padding:const EdgeInsets.only(top:6),child:Text('• $s',style:TextStyle(color:Theme.of(context).colorScheme.error))))],
   if(_warnings.isNotEmpty)...[const SizedBox(height:12),Text('Avvertenze',style:Theme.of(context).textTheme.titleMedium),..._warnings.map((s)=>Text('• $s'))],
   if(_canFinalize)...[
    CheckboxListTile(contentPadding:EdgeInsets.zero,value:_cards,onChanged:_busy?null:(v)=>setState(()=>_cards=v==true),title:const Text('Ho completato la registrazione dei cartellini, anche se non ce ne sono.')),
    CheckboxListTile(contentPadding:EdgeInsets.zero,value:_subs,onChanged:_busy?null:(v)=>setState(()=>_subs=v==true),title:const Text('Ho completato la registrazione delle sostituzioni, anche se non ci sono stati cambi.')),
    if(_warnings.isNotEmpty)CheckboxListTile(contentPadding:EdgeInsets.zero,value:_acceptWarnings,onChanged:_busy?null:(v)=>setState(()=>_acceptWarnings=v==true),title:const Text('Ho esaminato e accetto le avvertenze indicate.')),
   ],
   if(_rows.isNotEmpty)ExpansionTile(title:Text('Riepilogo giocatori (${_rows.length})'),children:_rows.map((p)=>ListTile(title:Text('${p['name']}'),subtitle:Text('${p['used']==true?'Utilizzato':'Non utilizzato'} · ${p['minutes']??'—'} min · Gol ${p['goals']} · Assist ${p['assists']} · Gialli ${p['yellow_cards']} · Espulsioni ${p['dismissals']}'))).toList()),
  ],
  if(_error!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
  const SizedBox(height:12),const Text('Non certifica un referto federale e non assegna squalifiche. I voti non sono compresi: saranno gestiti nella sezione Valutazioni.'),
 ]);
}
