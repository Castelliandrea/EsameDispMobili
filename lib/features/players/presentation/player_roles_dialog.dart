import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<bool?> showPlayerRolesDialog(BuildContext context,String contextId)=>showDialog<bool>(
 context:context,barrierDismissible:false,builder:(_)=>_PlayerRolesDialog(id:contextId));
class _PlayerRolesDialog extends StatefulWidget{
 const _PlayerRolesDialog({required this.id});final String id;
 @override State<_PlayerRolesDialog> createState()=>_PlayerRolesDialogState();
}
class _PlayerRolesDialogState extends State<_PlayerRolesDialog>{
 final _notes=TextEditingController();
 List<Map<String,dynamic>> _roles=[];
 String? _primary,_secondary,_version,_error;
 bool _loading=true,_saving=false,_editable=false;
 @override void initState(){super.initState();_load();}
 @override void dispose(){_notes.dispose();super.dispose();}
 Future<void> _load()async{
  setState((){_loading=true;_error=null;});
  try{
   final raw=await Supabase.instance.client.rpc('player_roles_get',params:{'p_context_id':widget.id});
   if(!mounted){return;}
   final d=Map<String,dynamic>.from(raw as Map);
   setState((){
    _roles=(d['roles'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
    _primary=d['primary_role_id'] as String?;_secondary=d['secondary_role_id'] as String?;
    _version=d['version'] as String;_notes.text=d['individual_instructions'] as String? ??'';
    _editable=d['can_edit']==true;
   });
  }catch(e){debugPrint('Ruoli giocatore: $e');if(mounted){setState(()=>_error='Caricamento non riuscito. Controlla connessione e autorizzazioni.');}}
  finally{if(mounted){setState(()=>_loading=false);}}
 }
 List<DropdownMenuItem<String>> _items()=>[
  const DropdownMenuItem(value:'',child:Text('Non assegnato')),
  ..._roles.map((r)=>DropdownMenuItem(value:r['id'] as String,child:Text('${r['code']} · ${r['name']}',overflow:TextOverflow.ellipsis))),
  ...{_primary,_secondary}.whereType<String>().where((id)=>!_roles.any((r)=>r['id']==id)).map((id)=>DropdownMenuItem(value:id,child:const Text('Ruolo non più disponibile'))),
 ];
 Future<void> _save()async{
  if(_saving||!_editable){return;}
  if(_primary==null&&_secondary!=null){setState(()=>_error='Scegli prima il ruolo primario.');return;}
  if(_primary!=null&&_primary==_secondary){setState(()=>_error='I due ruoli devono essere diversi.');return;}
  if(_notes.text.length>2000){setState(()=>_error='Massimo 2000 caratteri.');return;}
  setState((){_saving=true;_error=null;});
  try{
   await Supabase.instance.client.rpc('player_roles_save',params:{'p_context_id':widget.id,'p_primary_role_id':_primary,'p_secondary_role_id':_secondary,'p_individual_instructions':_notes.text.trim(),'p_expected_version':_version});
   if(mounted){Navigator.pop(context,true);}
  }on PostgrestException catch(e){debugPrint('Salvataggio ruoli: $e');if(mounted){setState(()=>_error=e.code=='PT409'?'Dati modificati da un altro operatore. Chiudi e riapri.':'Salvataggio non confermato. Controlla incarico, ruoli selezionati e connessione.');}}
  catch(e){debugPrint('Salvataggio ruoli: $e');if(mounted){setState(()=>_error='Connessione non disponibile. Chiudi e riapri per verificare i dati.');}}
  finally{if(mounted){setState(()=>_saving=false);}}
 }
 Widget _instructions(){
  Map<String,dynamic>? role;
  for(final r in _roles){if(r['id']==_primary){role=r;break;}}
  if(role==null){return const SizedBox.shrink();}
  const phases={'possession':'In possesso','out_of_possession':'Non possesso','transition':'Transizioni','set_piece':'Palle inattive'};
  return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   const Divider(height:28),const Text('Riferimenti del ruolo primario',style:TextStyle(fontWeight:FontWeight.w600)),
   if((role['description'] as String? ??'').isNotEmpty)Padding(padding:const EdgeInsets.only(top:8),child:Text(role['description'] as String)),
   ...(role['instructions'] as List).map((raw){final i=Map<String,dynamic>.from(raw as Map);return Padding(padding:const EdgeInsets.only(top:8),child:Text('${phases[i['phase']]??i['phase']}: ${i['instruction']}'));}),
  ]);
 }
 @override Widget build(BuildContext context)=>PopScope(canPop:!_saving,child:AlertDialog(
  title:const Text('Ruoli del giocatore nella rosa'),
  content:SingleChildScrollView(child:SizedBox(width:560,child:_loading?const Center(child:Padding(padding:EdgeInsets.all(32),child:CircularProgressIndicator())):
   _version==null?Column(mainAxisSize:MainAxisSize.min,children:[Text(_error??'Dati non disponibili'),TextButton(onPressed:_load,child:const Text('Riprova'))]):Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const Text('Le assegnazioni valgono soltanto per questo gruppo e questa stagione.'),
    if(!_editable)const Padding(padding:EdgeInsets.only(top:8),child:Text('Sola lettura: incarico o appartenenza non consentono modifiche.')),
    const SizedBox(height:16),
    DropdownButtonFormField<String>(key:ValueKey('primary_${_primary??"none"}'),initialValue:_primary??'',isExpanded:true,decoration:const InputDecoration(labelText:'Ruolo primario'),items:_items(),onChanged:!_editable||_saving?null:(v)=>setState((){_primary=v==''?null:v;if(_primary==null||_primary==_secondary){_secondary=null;}})),
    const SizedBox(height:16),
    DropdownButtonFormField<String>(key:ValueKey('secondary_${_secondary??"none"}'),initialValue:_secondary??'',isExpanded:true,decoration:const InputDecoration(labelText:'Ruolo secondario'),items:_items(),onChanged:!_editable||_saving?null:(v)=>setState(()=>_secondary=v==''?null:v)),
    const SizedBox(height:16),
    TextField(controller:_notes,readOnly:!_editable||_saving,minLines:3,maxLines:6,maxLength:2000,decoration:const InputDecoration(labelText:'Istruzioni individuali',hintText:'Compiti specifici del giocatore in questo gruppo…')),
    _instructions(),
    if(_error!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
   ]))),
  actions:[TextButton(onPressed:_saving?null:()=>Navigator.pop(context,false),child:const Text('Chiudi')),if(_version!=null&&_editable)FilledButton(onPressed:_saving?null:_save,child:Text(_saving?'Salvataggio…':'Salva ruoli'))],
 ));
}
