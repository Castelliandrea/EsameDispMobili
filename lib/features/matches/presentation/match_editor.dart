import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../data/matches_repository.dart';

Future<bool?> showMatchEditor(BuildContext context,{required String seasonId,required List<Map<String,dynamic>> competitions,Map<String,dynamic>? initial})=>showDialog<bool>(context:context,barrierDismissible:false,builder:(_)=>_MatchEditor(seasonId:seasonId,competitions:competitions,initial:initial));
Future<bool?> showCompetitionEditor(BuildContext context,String seasonId)=>showDialog<bool>(context:context,barrierDismissible:false,builder:(_)=>_CompetitionEditor(seasonId:seasonId));
class _MatchEditor extends StatefulWidget{
 const _MatchEditor({required this.seasonId,required this.competitions,this.initial});final String seasonId;final List<Map<String,dynamic>> competitions;final Map<String,dynamic>? initial;
 @override State<_MatchEditor> createState()=>_MatchEditorState();
}
class _MatchEditorState extends State<_MatchEditor>{
 final _form=GlobalKey<FormState>();final _repo=MatchesRepository();final _request=const Uuid().v4();
 final _opponent=TextEditingController(),_location=TextEditingController(),_half=TextEditingController(),_e1=TextEditingController(),_e2=TextEditingController(),_notes=TextEditingController();
 late DateTime _date;TimeOfDay? _time;bool _home=true,_saving=false;String _status='scheduled',_competition='';String? _error;
 @override void initState(){super.initState();final m=widget.initial;_date=DateTime.tryParse(m?['match_date']??'')??DateUtils.dateOnly(DateTime.now());final time=m?['kickoff_time']?.toString().split(':');if(time!=null&&time.length>=2){_time=TimeOfDay(hour:int.parse(time[0]),minute:int.parse(time[1]));}_opponent.text=m?['opponent_name']??'';_location.text=m?['location']??'';_half.text=m?['half_duration_minutes']?.toString()??'45';_e1.text=m?['extra_time_1']?.toString()??'0';_e2.text=m?['extra_time_2']?.toString()??'0';_notes.text=m?['notes']??'';_status=m?['status']??'scheduled';_home=m?['is_home']??true;_competition=m?['competition_id']??'';}
 @override void dispose(){for(final c in [_opponent,_location,_half,_e1,_e2,_notes]){c.dispose();}super.dispose();}
 String? _number(String? v,int min,int max){final n=int.tryParse((v??'').trim());return n==null||n<min||n>max?'Valore da $min a $max':null;}
 Future<void> _save()async{
  if(_saving||!_form.currentState!.validate()){return;}
  if(_time==null){setState(()=>_error='Scegli l’ora del calcio d’inizio.');return;}
  setState((){_saving=true;_error=null;});
  try{await _repo.save({'p_season_id':widget.seasonId,'p_match_id':widget.initial?['id'],'p_request_id':_request,'p_expected_updated_at':widget.initial?['updated_at'],'p_data':{
   'opponent_name':_opponent.text.trim(),'match_date':matchDateValue(_date),'kickoff_time':'${_time!.hour.toString().padLeft(2,'0')}:${_time!.minute.toString().padLeft(2,'0')}:00',
   'competition_id':_competition.isEmpty?null:_competition,'is_home':_home,'status':_status,'location':_location.text.trim(),'half_duration_minutes':int.parse(_half.text.trim()),'extra_time_1':int.parse(_e1.text.trim()),'extra_time_2':int.parse(_e2.text.trim()),'notes':_notes.text.trim(),
  }});if(mounted){Navigator.pop(context,true);}}
  on PostgrestException catch(e){debugPrint('Salvataggio partita: $e');if(mounted){setState(()=>_error=e.code=='PT409'?'Partita aggiornata da un altro operatore. Chiudi e riapri.':e.code=='22023'?e.message:'Salvataggio non confermato. Verifica permessi e connessione.');}}
  catch(e){debugPrint('Salvataggio partita: $e');if(mounted){setState(()=>_error='Connessione non disponibile. Verifica l’elenco prima di ricreare la partita.');}}
  finally{if(mounted){setState(()=>_saving=false);}}
 }
 @override Widget build(BuildContext context)=>PopScope(canPop:!_saving,child:AlertDialog(title:Text(widget.initial==null?'Nuova partita':'Modifica partita'),content:SingleChildScrollView(child:SizedBox(width:600,child:Form(key:_form,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  TextFormField(controller:_opponent,enabled:!_saving,maxLength:120,decoration:const InputDecoration(labelText:'Avversario'),validator:(v)=>v==null||v.trim().isEmpty?'Campo obbligatorio':null),
  Wrap(spacing:8,runSpacing:8,children:[OutlinedButton.icon(onPressed:_saving?null:()async{final d=await showDatePicker(context:context,initialDate:_date,firstDate:DateTime(1900),lastDate:DateTime(2200));if(d!=null&&mounted){setState(()=>_date=d);}},icon:const Icon(Icons.calendar_month),label:Text(matchDateLabel(matchDateValue(_date)))),OutlinedButton(onPressed:_saving?null:()async{final t=await showTimePicker(context:context,initialTime:_time??const TimeOfDay(hour:15,minute:0));if(t!=null&&mounted){setState(()=>_time=t);}},child:Text(_time?.format(context)??'Ora calcio d’inizio'))]),
  const SizedBox(height:16),SwitchListTile(contentPadding:EdgeInsets.zero,title:Text(_home?'In casa':'In trasferta'),value:_home,onChanged:_saving?null:(v)=>setState(()=>_home=v)),
  DropdownButtonFormField<String>(initialValue:_competition,isExpanded:true,decoration:const InputDecoration(labelText:'Competizione'),items:[const DropdownMenuItem(value:'',child:Text('Nessuna competizione')),...widget.competitions.map((c)=>DropdownMenuItem(value:c['id'] as String,child:Text(c['name'],overflow:TextOverflow.ellipsis)))],onChanged:_saving?null:(v)=>_competition=v??''),
  const SizedBox(height:16),DropdownButtonFormField<String>(initialValue:_status,decoration:const InputDecoration(labelText:'Stato'),items:const[DropdownMenuItem(value:'scheduled',child:Text('Programmata')),DropdownMenuItem(value:'played',child:Text('Giocata')),DropdownMenuItem(value:'postponed',child:Text('Rinviata')),DropdownMenuItem(value:'cancelled',child:Text('Annullata'))],onChanged:_saving?null:(v)=>_status=v??'scheduled'),
  const SizedBox(height:16),TextFormField(controller:_location,enabled:!_saving,maxLength:250,decoration:const InputDecoration(labelText:'Luogo / campo')),
  TextFormField(controller:_half,enabled:!_saving,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Durata di ciascun tempo (minuti)'),validator:(v)=>_number(v,1,90)),const SizedBox(height:12),
  TextFormField(controller:_e1,enabled:!_saving,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Recupero primo tempo (minuti)'),validator:(v)=>_number(v,0,30)),const SizedBox(height:12),
  TextFormField(controller:_e2,enabled:!_saving,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Recupero secondo tempo (minuti)'),validator:(v)=>_number(v,0,30)),const SizedBox(height:12),
  TextFormField(controller:_notes,enabled:!_saving,maxLength:5000,minLines:3,maxLines:6,decoration:const InputDecoration(labelText:'Note interne staff')),
  const Text('Orari Europe/Rome. Questo passaggio non registra risultati, convocati o statistiche.'),
  if(_error!=null)Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
 ])))),actions:[TextButton(onPressed:_saving?null:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:_saving?null:_save,child:Text(_saving?'Salvataggio…':'Salva partita'))]));
}
class _CompetitionEditor extends StatefulWidget{
 const _CompetitionEditor({required this.seasonId});final String seasonId;
 @override State<_CompetitionEditor> createState()=>_CompetitionEditorState();
}
class _CompetitionEditorState extends State<_CompetitionEditor>{
 final _form=GlobalKey<FormState>();final _name=TextEditingController();bool _saving=false;String? _error;
 @override void dispose(){_name.dispose();super.dispose();}
 Future<void> _save()async{
  if(_saving||!_form.currentState!.validate()){return;}
  setState(()=>_saving=true);
  try{await MatchesRepository().competition(widget.seasonId,_name.text.trim());if(mounted){Navigator.pop(context,true);}}
  catch(e){debugPrint('Competizione: $e');if(mounted){setState(()=>_error='Salvataggio non confermato. Verifica catalogo, permessi e connessione.');}}
  finally{if(mounted){setState(()=>_saving=false);}}
 }
 @override Widget build(BuildContext context)=>PopScope(canPop:!_saving,child:AlertDialog(title:const Text('Nuova competizione'),content:SingleChildScrollView(child:SizedBox(width:480,child:Form(key:_form,child:Column(mainAxisSize:MainAxisSize.min,children:[const Text('La competizione appartiene al gruppo e alla stagione selezionati.'),const SizedBox(height:12),TextFormField(controller:_name,enabled:!_saving,maxLength:120,decoration:const InputDecoration(labelText:'Nome'),validator:(v)=>v==null||v.trim().isEmpty?'Campo obbligatorio':null),if(_error!=null)Text(_error!)])))),actions:[TextButton(onPressed:_saving?null:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:_saving?null:_save,child:const Text('Salva'))]));
}
