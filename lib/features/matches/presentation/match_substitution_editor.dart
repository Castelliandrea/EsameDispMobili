import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

Future<Map<String,dynamic>?> showMatchSubstitutionEditor(BuildContext context,{required int halfMinutes,required List<Map<String,dynamic>> players,Map<String,dynamic>? initial})=>showDialog<Map<String,dynamic>>(context:context,barrierDismissible:false,builder:(_)=>_Editor(halfMinutes:halfMinutes,players:players,initial:initial));
class _Editor extends StatefulWidget{
 const _Editor({required this.halfMinutes,required this.players,this.initial});final int halfMinutes;final List<Map<String,dynamic>> players;final Map<String,dynamic>? initial;
 @override State<_Editor> createState()=>_EditorState();
}
class _EditorState extends State<_Editor>{
 final _form=GlobalKey<FormState>();final _minute=TextEditingController(),_extra=TextEditingController(),_note=TextEditingController();
 String? _out,_in,_error;late final String _id;int _period=1;
 @override void initState(){super.initState();final x=widget.initial;_id=x?['id'] as String? ??const Uuid().v4();_out=x?['out_player_id'] as String?;_in=x?['in_player_id'] as String?;_period=int.tryParse('${x?['period']??1}')??1;_minute.text='${x?['period_minute']??0}';_extra.text='${x?['extra_minute']??0}';_note.text=x?['note'] as String? ??'';}
 @override void dispose(){_minute.dispose();_extra.dispose();_note.dispose();super.dispose();}
 String? _number(String? v,int max){final n=int.tryParse(v?.trim()??'');return n==null||n<0||n>max?'Da 0 a $max':null;}
 List<DropdownMenuItem<String>> get _choices=>widget.players.map((p)=>DropdownMenuItem(value:p['player_id'] as String,child:Text('${p['shirt_number']??'—'} · ${p['name']}',overflow:TextOverflow.ellipsis))).toList();
 void _save(){
  if(!_form.currentState!.validate()){return;}
  if(_in==null||_out==null||_in==_out){setState(()=>_error='Scegli uscente ed entrante diversi.');return;}
  final minute=int.parse(_minute.text.trim()),extra=int.parse(_extra.text.trim());
  if(extra>0&&minute!=widget.halfMinutes){setState(()=>_error='Recupero solo al minuto ${widget.halfMinutes} del tempo.');return;}
  Navigator.pop(context,<String,dynamic>{'id':_id,'out_player_id':_out,'in_player_id':_in,'period':_period,'period_minute':minute,'extra_minute':extra,'note':_note.text.trim()});
 }
 @override Widget build(BuildContext context)=>AlertDialog(title:Text(widget.initial==null?'Aggiungi sostituzione':'Modifica sostituzione'),content:SingleChildScrollView(child:SizedBox(width:520,child:Form(key:_form,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  DropdownButtonFormField<String>(initialValue:_out,isExpanded:true,decoration:const InputDecoration(labelText:'Esce'),items:_choices,onChanged:(v)=>_out=v,validator:(v)=>v==null?'Seleziona uscente':null),
  const SizedBox(height:16),DropdownButtonFormField<String>(initialValue:_in,isExpanded:true,decoration:const InputDecoration(labelText:'Entra'),items:_choices,onChanged:(v)=>_in=v,validator:(v)=>v==null?'Seleziona entrante':null),
  const SizedBox(height:16),DropdownButtonFormField<int>(initialValue:_period,decoration:const InputDecoration(labelText:'Tempo'),items:const[DropdownMenuItem(value:1,child:Text('Primo tempo')),DropdownMenuItem(value:2,child:Text('Secondo tempo'))],onChanged:(v){if(v!=null){_period=v;}}),
  const SizedBox(height:16),TextFormField(controller:_minute,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:'Minuto nel tempo (0–${widget.halfMinutes})'),validator:(v)=>_number(v,widget.halfMinutes)),
  const SizedBox(height:12),TextFormField(controller:_extra,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Minuti extra di recupero'),validator:(v)=>_number(v,30)),
  const SizedBox(height:12),const Text('Cambio all’intervallo: secondo tempo, minuto 0, extra 0. I secondi non sono richiesti.'),
  const SizedBox(height:12),TextFormField(controller:_note,minLines:2,maxLines:4,maxLength:500,decoration:const InputDecoration(labelText:'Nota facoltativa')),
  if(_error!=null)Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
 ])))),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Annulla')),FilledButton(onPressed:_save,child:const Text('Continua al salvataggio'))]);
}
