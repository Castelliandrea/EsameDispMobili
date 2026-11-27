import 'package:flutter/material.dart';

Future<String?> showGoalZonePicker(BuildContext context,{required String title,String? selected})=>showDialog<String>(context:context,builder:(context)=>AlertDialog(
 title:Text(title),
 content:SingleChildScrollView(child:SizedBox(width:420,child:Column(mainAxisSize:MainAxisSize.min,children:[
  const Text('Direzione di attacco dell’autore: verso l’alto ↑\nPorta avversaria in alto · porta della sua squadra in basso',textAlign:TextAlign.center),const SizedBox(height:12),
  ClipRRect(borderRadius:BorderRadius.circular(12),child:AspectRatio(aspectRatio:0.8,child:Stack(children:[
   Positioned.fill(child:CustomPaint(painter:_ZonePitchPainter())),
   GridView.builder(padding:EdgeInsets.zero,physics:const NeverScrollableScrollPhysics(),itemCount:30,
    gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:6,childAspectRatio:2/3),
    itemBuilder:(context,index){final column=String.fromCharCode(65+index%6);final row=5-index~/6;final code='$column$row';final active=code==selected;
     return Semantics(button:true,selected:active,label:'Zona $code',child:Material(color:active?const Color(0xFFFFD56A):Colors.transparent,child:InkWell(
      onTap:()=>Navigator.pop(context,code),child:Container(decoration:BoxDecoration(border:Border.all(color:Colors.white54,width:0.5)),alignment:Alignment.center,
       child:Text(code,style:TextStyle(color:active?Colors.black:Colors.white,fontWeight:FontWeight.w700,fontSize:16))),
     )));
    }),
  ]))),
  const SizedBox(height:12),const Text('Colonne A–F da sinistra a destra. Fasce 1–5 dalla propria porta alla porta avversaria. La zona indica l’origine del tiro o del passaggio, non il punto di arrivo.',textAlign:TextAlign.center),
 ]))),
 actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Annulla')),OutlinedButton(onPressed:()=>Navigator.pop(context,''),child:const Text('Zona non nota / rimuovi'))],
));
class _ZonePitchPainter extends CustomPainter{
 @override void paint(Canvas canvas,Size size){
  canvas.drawRect(Offset.zero&size,Paint()..color=const Color(0xFF246F45));
  final p=Paint()..color=Colors.white38..style=PaintingStyle.stroke..strokeWidth=2;
  final r=Rect.fromLTWH(3,3,size.width-6,size.height-6);canvas.drawRect(r,p);
  canvas.drawLine(Offset(0,size.height/2),Offset(size.width,size.height/2),p);canvas.drawCircle(Offset(size.width/2,size.height/2),size.width*0.13,p);
  canvas.drawRect(Rect.fromLTWH(size.width*0.2,3,size.width*0.6,size.height*0.16),p);
  canvas.drawRect(Rect.fromLTWH(size.width*0.2,size.height*0.84-3,size.width*0.6,size.height*0.16),p);
 }
 @override bool shouldRepaint(covariant _ZonePitchPainter oldDelegate)=>false;
}
