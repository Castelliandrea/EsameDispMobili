import 'package:supabase_flutter/supabase_flutter.dart';

String trainingDate(DateTime d)=>'${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
String trainingDateLabel(dynamic raw){final d=DateTime.tryParse(raw?.toString()??'');return d==null?'—':'${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year}';}
String trainingTimeLabel(dynamic raw){final s=raw?.toString()??'';return s.length>=5?s.substring(0,5):'—';}
String trainingStatusLabel(dynamic s)=>switch(s){'completed'=>'Svolta','cancelled'=>'Annullata',_=>'Programmata'};
class TrainingSessionsRepository {
 final _client=Supabase.instance.client;
 Future<Map<String,dynamic>> list(String season,DateTime from,DateTime to)async=>Map<String,dynamic>.from(await _client.rpc('training_sessions_list',params:{'p_season_id':season,'p_from':trainingDate(from),'p_to':trainingDate(to)}) as Map);
 Future<Map<String,dynamic>> get(String id)async=>Map<String,dynamic>.from(await _client.rpc('training_session_get',params:{'p_training_id':id}) as Map);
 Future<void> save(Map<String,dynamic> params)async{await _client.rpc('training_session_save',params:params);}
}
