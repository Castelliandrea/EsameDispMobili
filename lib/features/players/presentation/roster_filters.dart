import 'package:flutter/material.dart';

List<Map<String,dynamic>> filterRosterPlayers({required List<Map<String,dynamic>> players,
 required String query,required String roleFilter,required String statusFilter}) {
 final q=query.trim().toLowerCase();
 return players.where((p){
  final matchesName='${p['last_name']} ${p['first_name']} ${p['last_name']}'.toLowerCase().contains(q);
  final matchesRole=roleFilter.isEmpty || (roleFilter=='unassigned'
   ? p['primary_role_id']==null&&p['secondary_role_id']==null
   : p['primary_role_id']==roleFilter||p['secondary_role_id']==roleFilter);
  final matchesStatus=statusFilter.isEmpty||p['status']==statusFilter;
  return matchesName&&matchesRole&&matchesStatus;
 }).toList();
}

class RosterFilters extends StatelessWidget {
 const RosterFilters({super.key,required this.players,required this.roleFilter,
 required this.statusFilter,required this.onRoleChanged,required this.onStatusChanged,required this.onReset});
 final List<Map<String,dynamic>> players;
 final String roleFilter,statusFilter;
 final ValueChanged<String> onRoleChanged,onStatusChanged;
 final VoidCallback onReset;
 @override Widget build(BuildContext context){
  final roles=<String,String>{};
  for(final p in players){for(final prefix in ['primary','secondary']){
   final id=p['${prefix}_role_id'] as String?;
   if(id!=null){roles[id]='${p['${prefix}_role_code']} · ${p['${prefix}_role_name']}';}
  }}
  final options=roles.entries.toList()..sort((a,b)=>a.value.compareTo(b.value));
  if(roleFilter.isNotEmpty&&roleFilter!='unassigned'&&!roles.containsKey(roleFilter)){
   options.add(MapEntry(roleFilter,'Ruolo selezionato (nessun giocatore)'));
  }
  return LayoutBuilder(builder:(context,c){
   final width=c.maxWidth<600?c.maxWidth:280.0;
   return Wrap(spacing:12,runSpacing:12,crossAxisAlignment:WrapCrossAlignment.center,children:[
    SizedBox(width:width,child:DropdownButtonFormField<String>(key:ValueKey('role_$roleFilter'),initialValue:roleFilter,isExpanded:true,decoration:const InputDecoration(labelText:'Ruolo primario o secondario'),items:[
     const DropdownMenuItem(value:'',child:Text('Tutti i ruoli')),
     const DropdownMenuItem(value:'unassigned',child:Text('Nessun ruolo assegnato')),
     ...options.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value,overflow:TextOverflow.ellipsis))),
    ],onChanged:(v)=>onRoleChanged(v??''))),
    SizedBox(width:width,child:DropdownButtonFormField<String>(key:ValueKey('status_$statusFilter'),initialValue:statusFilter,isExpanded:true,decoration:const InputDecoration(labelText:'Stato nella rosa'),items:const[
     DropdownMenuItem(value:'',child:Text('Tutti gli stati')),
     DropdownMenuItem(value:'active',child:Text('Attivo')),
     DropdownMenuItem(value:'injured',child:Text('Infortunato')),
     DropdownMenuItem(value:'suspended',child:Text('Squalificato')),
     DropdownMenuItem(value:'left',child:Text('Uscito')),
     DropdownMenuItem(value:'loan',child:Text('Prestito')),
    ],onChanged:(v)=>onStatusChanged(v??''))),
    TextButton.icon(onPressed:onReset,icon:const Icon(Icons.filter_alt_off_outlined),label:const Text('Azzera filtri')),
   ]);
  });
 }
}

class PlayerRolesSummary extends StatelessWidget {
 const PlayerRolesSummary({super.key,required this.player,this.compact=false});
 final Map<String,dynamic> player;
 final bool compact;
 @override Widget build(BuildContext context){
  final labels=<String>[];
  for(final prefix in ['primary','secondary']){
   if(player['${prefix}_role_id']!=null){labels.add(compact
    ? player['${prefix}_role_code'].toString()
    : '${prefix=='primary'?'Primario':'Secondario'}: ${player['${prefix}_role_name']}');}
  }
  return Text(labels.isEmpty?'Ruolo non assegnato':labels.join(compact?' · ':'\n'),
   style:Theme.of(context).textTheme.bodySmall,
   maxLines:compact?2:null,overflow:compact?TextOverflow.ellipsis:null);
 }
}
