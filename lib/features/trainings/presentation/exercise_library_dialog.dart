import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

Future<bool?> showExerciseLibrary(BuildContext context,{required String trainingId,required int revision})=>showDialog<bool>(
 context:context,barrierDismissible:false,builder:(_)=>_LibraryDialog(trainingId:trainingId,revision:revision));
Future<bool?> saveExerciseToLibrary(BuildContext context,{required String trainingId,required String exerciseId,required String initialTitle})=>showDialog<bool>(
 context:context,barrierDismissible:false,builder:(_)=>_SaveTemplateDialog(trainingId:trainingId,exerciseId:exerciseId,initialTitle:initialTitle));

class _LibraryDialog extends StatefulWidget{
 const _LibraryDialog({required this.trainingId,required this.revision});final String trainingId;final int revision;
 @override State<_LibraryDialog> createState()=>_LibraryDialogState();
}
class _LibraryDialogState extends State<_LibraryDialog>{
 final _client=Supabase.instance.client;final _query=TextEditingController();
 final _requests=<String,String>{};
 List<Map<String,dynamic>> _items=[];bool _loading=true,_busy=false,_canManage=false,_hasMore=false;String? _error;int _ticket=0;
 @override void initState(){super.initState();_load();}
 @override void dispose(){_query.dispose();super.dispose();}
 Future<void> _load()async{
  final ticket=++_ticket;setState((){_loading=true;_error=null;});
  try{final raw=await _client.rpc('exercise_library_list',params:{'p_training_id':widget.trainingId,'p_query':_query.text.trim()});
   if(mounted&&ticket==_ticket){final d=Map<String,dynamic>.from(raw as Map);setState((){_items=(d['items'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();_canManage=d['can_manage']==true;_hasMore=d['has_more']==true;});}
  }catch(e){debugPrint('Libreria esercizi: $e');if(mounted&&ticket==_ticket){setState(()=>_error='Libreria non disponibile. Verifica la connessione e l’incarico, poi riprova.');}}
  finally{if(mounted&&ticket==_ticket){setState(()=>_loading=false);}}
 }
 Future<void> _add(Map<String,dynamic> item)async{
  if(_busy){return;}
  final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Copiare nella seduta?'),content:Text('“${item['title']}” verrà aggiunto in fondo al programma come copia indipendente.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Aggiungi'))]));
  if(yes!=true||!mounted){return;}
  final id=item['id'] as String;final request=_requests.putIfAbsent('$id:${item['template_version']}',()=>const Uuid().v4());
  setState((){_busy=true;_error=null;});
  try{await _client.rpc('exercise_library_add_to_session',params:{'p_training_id':widget.trainingId,'p_library_id':id,'p_expected_revision':widget.revision,'p_template_version':item['template_version'],'p_request_id':request});if(mounted){Navigator.pop(context,true);}}
  on PostgrestException catch(e){debugPrint('Importazione modello: $e');if(mounted){setState(()=>_error=e.code=='PT409'?'Programma o modello cambiato. Chiudi e ricarica prima di riprovare.':e.code=='22023'?e.message:'Importazione non confermata. Verifica seduta e permessi.');}}
  catch(e){debugPrint('Importazione modello: $e');if(mounted){setState(()=>_error='Connessione non disponibile. Verifica il programma prima di aprire un nuovo tentativo.');}}
  finally{if(mounted){setState(()=>_busy=false);}}
 }
 Future<void> _archive(Map<String,dynamic> item)async{
  final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Archiviare il modello?'),content:const Text('Non comparirà più nella libreria della società. Gli esercizi già copiati nelle sedute rimangono invariati.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Annulla')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Archivia'))]));
  if(yes!=true||!mounted){return;}
  setState((){_busy=true;_error=null;});
  try{await _client.rpc('exercise_library_archive',params:{'p_training_id':widget.trainingId,'p_library_id':item['id'],'p_template_version':item['template_version']});if(mounted){await _load();}}
  catch(e){debugPrint('Archiviazione modello: $e');if(mounted){setState(()=>_error='Archiviazione non confermata. Ricarica la libreria.');}}
  finally{if(mounted){setState(()=>_busy=false);}}
 }
 Widget _text(String label,dynamic v){final s=v?.toString().trim()??'';return s.isEmpty?const SizedBox.shrink():Padding(padding:const EdgeInsets.only(bottom:10),child:Text('$label: $s'));}
 @override Widget build(BuildContext context)=>PopScope(canPop:!_busy,child:AlertDialog(title:const Text('Libreria esercizi della società'),
  content:SizedBox(width:720,height:MediaQuery.sizeOf(context).height*0.62,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   const Text('Copia un modello nella seduta. La copia potrà essere modificata senza cambiare il modello.'),const SizedBox(height:12),
   TextField(controller:_query,enabled:!_busy&&!_loading,maxLength:100,decoration:const InputDecoration(labelText:'Cerca titolo, categoria o finalità'),onSubmitted:(_)=>_load()),
   Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:_busy||_loading?null:_load,icon:const Icon(Icons.search),label:const Text('Cerca / Ricarica'))),
   if(_hasMore)const Text('Primi 100 risultati: restringi la ricerca.'),
   if(_error!=null)Padding(padding:const EdgeInsets.only(bottom:8),child:Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
   Expanded(child:_loading?const Center(child:CircularProgressIndicator()):_items.isEmpty?const Center(child:Text('Nessun modello. Puoi salvare in libreria un esercizio già creato in una seduta.')):
    ListView.builder(itemCount:_items.length,itemBuilder:(context,i){final e=_items[i];return Card(child:ExpansionTile(title:Text(e['title']),subtitle:Text('${e['duration_minutes']??0} min · ${e['category']??'Senza categoria'}'),expandedCrossAxisAlignment:CrossAxisAlignment.start,childrenPadding:const EdgeInsets.fromLTRB(16,0,16,16),children:[
     _text('Descrizione',e['description']),_text('Finalità',e['purpose']),_text('Giocatori',e['num_players']),_text('Materiali',e['material']),_text('Spazio',e['space_required']),
     if(_canManage)Wrap(spacing:8,runSpacing:8,children:[FilledButton.icon(onPressed:_busy?null:()=>_add(e),icon:const Icon(Icons.add),label:const Text('Aggiungi alla seduta')),TextButton.icon(onPressed:_busy?null:()=>_archive(e),icon:const Icon(Icons.archive_outlined),label:const Text('Archivia modello'))]),
    ]));})),
  ])),actions:[TextButton(onPressed:_busy?null:()=>Navigator.pop(context,false),child:const Text('Chiudi'))]));
}

class _SaveTemplateDialog extends StatefulWidget{
 const _SaveTemplateDialog({required this.trainingId,required this.exerciseId,required this.initialTitle});final String trainingId,exerciseId,initialTitle;
 @override State<_SaveTemplateDialog> createState()=>_SaveTemplateDialogState();
}
class _SaveTemplateDialogState extends State<_SaveTemplateDialog>{
 final _form=GlobalKey<FormState>();final _title=TextEditingController(),_category=TextEditingController();final _request=const Uuid().v4();bool _saving=false;String? _error;
 @override void initState(){super.initState();_title.text=widget.initialTitle;}
 @override void dispose(){_title.dispose();_category.dispose();super.dispose();}
 Future<void> _save()async{
  if(_saving||!_form.currentState!.validate()){return;}
  setState((){_saving=true;_error=null;});
  try{await Supabase.instance.client.rpc('exercise_library_save_from_session',params:{'p_training_id':widget.trainingId,'p_exercise_id':widget.exerciseId,'p_request_id':_request,'p_title':_title.text.trim(),'p_category':_category.text.trim()});if(mounted){Navigator.pop(context,true);}}
  on PostgrestException catch(e){debugPrint('Salvataggio modello: $e');if(mounted){setState(()=>_error=e.code=='22023'?e.message:'Salvataggio non confermato. Verifica la libreria prima di riprovare.');}}
  catch(e){debugPrint('Salvataggio modello: $e');if(mounted){setState(()=>_error='Connessione non disponibile. Verifica la libreria prima di riaprire il modulo.');}}
  finally{if(mounted){setState(()=>_saving=false);}}
 }
 @override Widget build(BuildContext context)=>PopScope(canPop:!_saving,child:AlertDialog(title:const Text('Salva nella libreria'),content:SingleChildScrollView(child:SizedBox(width:500,child:Form(key:_form,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  const Text('Descrizione, durata, finalità e organizzazione saranno copiate dall’esercizio attualmente salvato. Non inserire nomi dei ragazzi o dati riservati in un modello condiviso.'),const SizedBox(height:16),
  TextFormField(controller:_title,enabled:!_saving,maxLength:120,decoration:const InputDecoration(labelText:'Titolo del modello'),validator:(v)=>v==null||v.trim().isEmpty?'Campo obbligatorio':null),
  TextFormField(controller:_category,enabled:!_saving,maxLength:80,decoration:const InputDecoration(labelText:'Categoria esercizio (facoltativa)',hintText:'Possesso, attivazione, conclusioni…')),
  if(_error!=null)Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
 ])))),actions:[TextButton(onPressed:_saving?null:()=>Navigator.pop(context,false),child:const Text('Annulla')),FilledButton(onPressed:_saving?null:_save,child:Text(_saving?'Salvataggio…':'Salva modello'))]));
}
