import 'package:flutter/material.dart';

const rosterDepartmentLabels=<String,String>{
 'goalkeeper':'Portieri','defender':'Difensori','midfielder':'Centrocampisti',
 'forward':'Attaccanti','other':'Reparto da verificare','unassigned':'Ruolo da assegnare',
};
class RosterDepartment {
 const RosterDepartment(this.key,this.label,this.players);
 final String key,label;
 final List<Map<String,dynamic>> players;
}
List<RosterDepartment> groupRosterByPrimaryRole(List<Map<String,dynamic>> players){
 final buckets={for(final key in rosterDepartmentLabels.keys)key:<Map<String,dynamic>>[]};
 for(final p in players){
  final String key;
  if(p['primary_role_id']==null){key='unassigned';}
  else{
   final raw=p['primary_role_group']?.toString().trim().toLowerCase();
   // Alias compatibili con eventuali cataloghi precedenti in italiano.
   key=switch(raw){'goalkeeper'||'portiere'||'portieri'=>'goalkeeper',
    'defender'||'difensore'||'difensori'=>'defender',
    'midfielder'||'centrocampista'||'centrocampisti'=>'midfielder',
    'forward'||'attaccante'||'attaccanti'=>'forward',_=>'other'};
  }
  buckets[key]!.add(p);
 }
 for(final rows in buckets.values){rows.sort((a,b){
  final role=(a['primary_role_code']??'').toString().toLowerCase().compareTo((b['primary_role_code']??'').toString().toLowerCase());
  if(role!=0){return role;}
  final name='${a['last_name']} ${a['first_name']}'.toLowerCase().compareTo('${b['last_name']} ${b['first_name']}'.toLowerCase());
  return name!=0?name:a['player_id'].toString().compareTo(b['player_id'].toString());
 });}
 return [for(final entry in rosterDepartmentLabels.entries)if(buckets[entry.key]!.isNotEmpty)RosterDepartment(entry.key,entry.value,buckets[entry.key]!)];
}

class RosterRoleBadge extends StatelessWidget {
 const RosterRoleBadge({super.key,required this.player,this.size=52});
 final Map<String,dynamic> player;final double size;
 @override Widget build(BuildContext context){
  final code=player['primary_role_code']?.toString()??'—';
  final name=player['primary_role_name']?.toString()??'Ruolo da assegnare';
  final scheme=Theme.of(context).colorScheme;
  return Tooltip(message:name,child:Container(width:size,height:size,padding:const EdgeInsets.all(6),
   decoration:BoxDecoration(color:scheme.primaryContainer,borderRadius:BorderRadius.circular(12)),
   child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:Text(code,style:TextStyle(fontSize:15,fontWeight:FontWeight.w700,color:scheme.onPrimaryContainer))))));
 }
}

class RosterGroupedMobileList extends StatelessWidget {
 const RosterGroupedMobileList({super.key,required this.players,required this.itemBuilder});
 final List<Map<String,dynamic>> players;
 final Widget Function(Map<String,dynamic>) itemBuilder;
 @override Widget build(BuildContext context){
  final entries=<Object>[];
  for(final group in groupRosterByPrimaryRole(players)){entries.add(group);entries.addAll(group.players);}
  return ListView.builder(padding:const EdgeInsets.only(bottom:100),itemCount:entries.length,itemBuilder:(context,index){
   final entry=entries[index];
   if(entry is RosterDepartment){return Container(margin:const EdgeInsets.only(top:8,bottom:12),padding:const EdgeInsets.all(12),
    decoration:BoxDecoration(color:Theme.of(context).colorScheme.secondaryContainer,borderRadius:BorderRadius.circular(10)),
    child:Text('${entry.label} · ${entry.players.length}',style:Theme.of(context).textTheme.titleSmall));}
   return itemBuilder(entry as Map<String,dynamic>);
  });
 }
}
