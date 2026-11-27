import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../data/training_sessions_repository.dart';

Future<bool?> showTrainingEditor(BuildContext context,{required String seasonId,Map<String,dynamic>? initial})=>showDialog<bool>(context:context,barrierDismissible:false,builder:(_)=>_TrainingEditor(seasonId:seasonId,initial:initial));
class _TrainingEditor extends StatefulWidget {
 const _TrainingEditor({required this.seasonId,this.initial});final String seasonId;final Map<String,dynamic>? initial;
 @override State<_TrainingEditor> createState()=>_TrainingEditorState();
}
class _TrainingEditorState extends State<_TrainingEditor>{
 final _form=GlobalKey<FormState>();final _repo=TrainingSessionsRepository();
 final _request=const Uuid().v4();
 final _title=TextEditingController(),_location=TextEditingController(),_objective=TextEditingController(),_notes=TextEditingController();
 late DateTime _date;TimeOfDay? _start,_end;String _status='scheduled';bool _saving=false;String? _error;
 @override void initState(){super.initState();final t=widget.initial;_date=DateTime.tryParse(t?['training_date']??'')??DateUtils.dateOnly(DateTime.now());_title.text=t?['title']??'';_location.text=t?['location']??'';_objective.text=t?['objective']??'';_notes.text=t?['notes']??'';_status=t?['session_status']??'scheduled';_start=_parseTime(t?['start_time']);_end=_parseTime(t?['end_time']);}
 TimeOfDay? _parseTime(dynamic raw){final v=raw?.toString().split(':');if(v==null||v.length<2){return null;}return TimeOfDay(hour:int.parse(v[0]),minute:int.parse(v[1]));}
 String? _timeValue(TimeOfDay? t)=>t==null?null:'${t.hour.toString().padLeft(2,'0')}:${t.minute.toString().padLeft(2,'0')}:00';
 @override void dispose(){_title.dispose();_location.dispose();_objective.dispose();_notes.dispose();super.dispose();}
 Future<void> _save()async{
  if(_saving||!_form.currentState!.validate()){return;}
  if(_start==null){setState(()=>_error='Scegli l’ora di inizio.');return;}
  if(_end!=null&&(_end!.hour*60+_end!.minute)<=(_start!.hour*60+_start!.minute)){setState(()=>_error='L’ora di fine deve essere successiva all’inizio.');return;}
  setState((){_saving=true;_error=null;});
  try{
   await _repo.save({'p_season_id':widget.seasonId,'p_training_id':widget.initial?['id'],'p_request_id':_request,'p_expected_updated_at':widget.initial?['updated_at'],
    'p_title':_title.text.trim(),'p_date':trainingDate(_date),'p_start':_timeValue(_start),'p_end':_timeValue(_end),
    'p_location':_location.text.trim(),'p_objective':_objective.text.trim(),'p_notes':_notes.text.trim(),'p_status':_status});
   if(mounted){Navigator.pop(context,true);}
  }on PostgrestException catch(e){debugPrint('Salvataggio allenamento: $e');if(mounted){setState(()=>_error=e.code=='PT409'?'Seduta aggiornata da un altro operatore. Chiudi e riapri.':e.code=='22023'?e.message:'Salvataggio non confermato. Verifica permessi, connessione e lista prima di riprovare.');}}
  catch(e){debugPrint('Salvataggio allenamento: $e');if(mounted){setState(()=>_error='Connessione non disponibile. Verifica l’elenco prima di creare nuovamente la seduta.');}}
  finally{if(mounted){setState(()=>_saving=false);}}
 }
 @override Widget build(BuildContext context)=>PopScope(canPop:!_saving,child:AlertDialog(title:Text(widget.initial==null?'Nuovo allenamento':'Modifica allenamento'),
  content:SingleChildScrollView(child:SizedBox(width:600,child:Form(key:_form,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   TextFormField(controller:_title,enabled:!_saving,maxLength:120,decoration:const InputDecoration(labelText:'Titolo'),validator:(v)=>v==null||v.trim().isEmpty?'Campo obbligatorio':null),const SizedBox(height:12),
   OutlinedButton.icon(onPressed:_saving?null:()async{final d=await showDatePicker(context:context,initialDate:_date,firstDate:DateTime(1900),lastDate:DateTime(2200));if(d!=null&&mounted){setState(()=>_date=d);}},icon:const Icon(Icons.calendar_month),label:Text(trainingDateLabel(trainingDate(_date)))),
   const SizedBox(height:12),Wrap(spacing:8,runSpacing:8,children:[
    OutlinedButton(onPressed:_saving?null:()async{final t=await showTimePicker(context:context,initialTime:_start??const TimeOfDay(hour:18,minute:0));if(t!=null&&mounted){setState(()=>_start=t);}},child:Text('Inizio: ${_start?.format(context)??"da scegliere"}')),
    OutlinedButton(onPressed:_saving?null:()async{final t=await showTimePicker(context:context,initialTime:_end??const TimeOfDay(hour:19,minute:30));if(t!=null&&mounted){setState(()=>_end=t);}},child:Text('Fine: ${_end?.format(context)??"facoltativa"}')),
    if(_end!=null)TextButton(onPressed:_saving?null:()=>setState(()=>_end=null),child:const Text('Rimuovi fine')),
   ]),const SizedBox(height:16),
   DropdownButtonFormField<String>(initialValue:_status,decoration:const InputDecoration(labelText:'Stato seduta'),items:const[DropdownMenuItem(value:'scheduled',child:Text('Programmata')),DropdownMenuItem(value:'completed',child:Text('Svolta')),DropdownMenuItem(value:'cancelled',child:Text('Annullata'))],onChanged:_saving?null:(v){if(v!=null){_status=v;}}),
   const SizedBox(height:16),TextFormField(controller:_location,enabled:!_saving,maxLength:250,decoration:const InputDecoration(labelText:'Luogo')),
   TextFormField(controller:_objective,enabled:!_saving,maxLength:2000,minLines:2,maxLines:4,decoration:const InputDecoration(labelText:'Obiettivo')),
   TextFormField(controller:_notes,enabled:!_saving,maxLength:5000,minLines:3,maxLines:6,decoration:const InputDecoration(labelText:'Note interne staff')),
   const Text('Orari della società: Europe/Rome. Segnare “Svolta” non chiude il registro presenze.'),
   if(_error!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
  ])))),actions:[TextButton(onPressed:_saving?null:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:_saving?null:_save,child:Text(_saving?'Salvataggio…':'Salva'))]));
}
