import 'match_edit_guard.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MatchPresencePanel extends StatefulWidget{
 const MatchPresencePanel({super.key,required this.matchId,required this.onChanged});final String matchId;final Future<void> Function() onChanged;
 @override State<MatchPresencePanel> createState()=>_PresenceState();
}
class _PresenceState extends State<MatchPresencePanel>{
 final _client=Supabase.instance.client;bool _loading=true,_busy=false,_canManage=false,_initialized=false;
 int _revision=0,_half=45,_extra1=0,_extra2=0,_total=90,_ticket=0;String? _error;
 List<Map<String,dynamic>> _rows=[];List<String> _issues=[],_warnings=[];
 @override void initState(){super.initState();_load();}
 @override void didUpdateWidget(covariant MatchPresencePanel oldWidget){super.didUpdateWidget(oldWidget);if(oldWidget.matchId!=widget.matchId){_load();}}
 Future<void> _load()async{
  final ticket=++_ticket;setState((){_loading=true;_error=null;});
  try{final d=Map<String,dynamic>.from(await matchGuardedRpc(_client,context,this,'match_presence_preview',params:{'p_match_id':widget.matchId}) as Map);
   if(!mounted||ticket!=_ticket){return;}
   setState((){_initialized=d['initialized']==true;_canManage=d['can_manage']==true;_revision=(d['game_revision'] as num).toInt();_half=(d['half_minutes'] as num).toInt();_extra1=(d['extra_time_1'] as num).toInt();_extra2=(d['extra_time_2'] as num).toInt();_total=(d['total_minutes'] as num).toInt();
    _rows=(d['rows'] as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();_issues=(d['issues'] as List).map((x)=>x.toString()).toList();_warnings=(d['warnings'] as List).map((x)=>x.toString()).toList();});
  }catch(e){debugPrint('Anteprima presenze: $e');if(mounted&&ticket==_ticket){setState(()=>_error='Anteprima non disponibile. Verifica la connessione e l’incarico, poi riprova.');}}
  finally{if(mounted&&ticket==_ticket){setState(()=>_loading=false);}}
 }
 Future<void> _duration()async{
  if(_busy){return;}setState(()=>_busy=true);
  try{final values=await showDialog<List<int>>(context:context,barrierDismissible:false,builder:(_)=>_DurationDialog(extra1:_extra1,extra2:_extra2));if(values==null||!mounted){return;}
   await matchGuardedRpc(_client,context,this,'match_game_duration_save',params:{'p_match_id':widget.matchId,'p_expected_game_revision':_revision,'p_extra_time_1':values[0],'p_extra_time_2':values[1]});
   if(mounted){await widget.onChanged();if(mounted){await _load();}}
  }on PostgrestException catch(e){if(mounted){setState(()=>_error=e.code=='PT409'?'Consuntivo cambiato. Ricarica prima di riprovare.':e.code=='22023'?e.message:'Operazione non confermata. Verifica incarico e ricarica.');}}
  catch(e){debugPrint('Recuperi: $e');if(mounted){setState(()=>_error='Salvataggio non confermato. Ricarica per verificare i recuperi.');}}
  finally{if(mounted){setState(()=>_busy=false);}}
 }
 @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  const Divider(height:32),Text('Presenze e minuti — anteprima',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:12),
  Wrap(spacing:8,runSpacing:8,children:[if(!_loading&&_canManage)OutlinedButton.icon(onPressed:_busy?null:_duration,icon:const Icon(Icons.timer_outlined),label:const Text('Recuperi effettivi')),TextButton.icon(onPressed:_busy||_loading?null:_load,icon:const Icon(Icons.refresh),label:const Text('Ricalcola anteprima'))]),
  if(_loading)const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator()))
  else ...[
   if(_initialized)...[Text('Tempi: $_half + $_half min · recuperi: $_extra1 + $_extra2 min · totale: $_total min'),
    const SizedBox(height:8),const Text('Minuti comprensivi dei recuperi, senza intervallo fra i tempi. Anteprima: non aggiorna KPI e non conferma il risultato.'),
    if(_issues.isNotEmpty)...[const SizedBox(height:16),Text('Anomalie da risolvere',style:Theme.of(context).textTheme.titleMedium),..._issues.map((s)=>Padding(padding:const EdgeInsets.only(top:6),child:Text('• $s',style:TextStyle(color:Theme.of(context).colorScheme.error)))),const Text('Minuti non mostrati finché la timeline non è verificabile; intervalli e contatori restano ipotesi di lavoro.')],
    if(_warnings.isNotEmpty)...[const SizedBox(height:16),Text('Avvertenze',style:Theme.of(context).textTheme.titleMedium),..._warnings.map((s)=>Padding(padding:const EdgeInsets.only(top:6),child:Text('• $s')))],
    const SizedBox(height:12),
    ..._rows.map((p){final intervals=(p['intervals'] as List).cast<Map>();return Card(child:ExpansionTile(
     title:Text('${p['shirt_number']??'—'} · ${p['name']}'),subtitle:Text('${p['starter']==true?'Titolare':p['used']==true?'Subentrato':'Non utilizzato'} · ${p['minutes']??'—'} min${p['dismissed']==true?' · Espulso':''}'),
     expandedCrossAxisAlignment:CrossAxisAlignment.stretch,childrenPadding:const EdgeInsets.fromLTRB(16,0,16,16),children:[
      Text('Gol: ${p['goals']} · Assist: ${p['assists']} · Autogol: ${p['own_goals']}'),Text('Gialli: ${p['yellow_cards']} · Espulsioni: ${p['dismissals']}'),
      if(intervals.isEmpty)const Text('Nessun intervallo di gioco ricostruito.'),
      ...intervals.map((i)=>Padding(padding:const EdgeInsets.only(top:8),child:Text('${i['from']} → ${i['to']} · ${i['minutes']} min · ${i['reason']}'))),
     ]));}),
   ]else ..._issues.map((s)=>Text(s)),
  ],
  if(_error!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
  const SizedBox(height:12),const Text('Disciplina e ordine esplicito sono supportati. Correggi le anomalie e riconferma ordine/risultato prima della futura finalizzazione delle statistiche.'),
 ]);
}
class _DurationDialog extends StatefulWidget{
 const _DurationDialog({required this.extra1,required this.extra2});final int extra1,extra2;
 @override State<_DurationDialog> createState()=>_DurationState();
}
class _DurationState extends State<_DurationDialog>{
 final _form=GlobalKey<FormState>();late final TextEditingController _one,_two;
 @override void initState(){super.initState();_one=TextEditingController(text:'${widget.extra1}');_two=TextEditingController(text:'${widget.extra2}');}
 @override void dispose(){_one.dispose();_two.dispose();super.dispose();}
 String? _valid(String? s){final n=int.tryParse(s?.trim()??'');return n==null||n<0||n>30?'Inserisci da 0 a 30':null;}
 @override Widget build(BuildContext context)=>AlertDialog(title:const Text('Recuperi effettivi'),content:SingleChildScrollView(child:SizedBox(width:420,child:Form(key:_form,child:Column(mainAxisSize:MainAxisSize.min,children:[
  const Text('Indica i minuti di recupero effettivamente giocati. Non includere l’intervallo fra primo e secondo tempo.'),const SizedBox(height:16),
  TextFormField(controller:_one,keyboardType:TextInputType.number,validator:_valid,decoration:const InputDecoration(labelText:'Recupero primo tempo')),
  const SizedBox(height:16),TextFormField(controller:_two,keyboardType:TextInputType.number,validator:_valid,decoration:const InputDecoration(labelText:'Recupero secondo tempo')),
 ])))),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Annulla')),FilledButton(onPressed:(){if(_form.currentState!.validate()){Navigator.pop(context,<int>[int.parse(_one.text.trim()),int.parse(_two.text.trim())]);}},child:const Text('Conferma e salva'))]);
}
