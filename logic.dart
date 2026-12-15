import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';

const fields = <String,String>{
  'seller':'ФИО продавца', 'sellerSeries':'Серия паспорта продавца',
  'sellerNumber':'Номер паспорта продавца', 'sellerCode':'Код подразделения продавца',
  'buyer':'ФИО покупателя', 'buyerSeries':'Серия паспорта покупателя',
  'buyerNumber':'Номер паспорта покупателя', 'buyerCode':'Код подразделения покупателя',
  'address':'Адрес объекта', 'cadastre':'Кадастровый номер', 'price':'Сумма, ₽',
  'date':'Дата сделки (ДД.ММ.ГГГГ)',
};
String? validateField(String key, String raw) {
  final v = raw.trim();
  if(v.isEmpty) return 'Заполните поле';
  if(key.endsWith('Series') && !RegExp(r'^\d{4}$').hasMatch(v.replaceAll(' ',''))) return 'Нужно 4 цифры';
  if(key.endsWith('Number') && !RegExp(r'^\d{6}$').hasMatch(v.replaceAll(' ',''))) return 'Нужно 6 цифр';
  if(key.endsWith('Code') && !RegExp(r'^\d{3}-\d{3}$').hasMatch(v)) return 'Формат XXX-XXX';
  if(key=='cadastre' && !RegExp(r'^\d{2}:\d{2}:\d+:\d+$').hasMatch(v)) return 'Проверьте кадастровый номер';
  if(key=='price' && (parseMoney(v)??0)<=0) return 'Введите положительную сумму до 999 999 999 999,99';
  if(key=='date') {
    final p=v.split('.');
    if(p.length!=3 || !RegExp(r'^\d{2}\.\d{2}\.\d{4}$').hasMatch(v)) return 'Формат ДД.ММ.ГГГГ';
    final d=int.parse(p[0]), m=int.parse(p[1]), y=int.parse(p[2]);
    final dt=DateTime(y,m,d);
    if(y<1900 || dt.day!=d || dt.month!=m || dt.year!=y) return 'Некорректная дата';
  }
  return null;
}
int? parseMoney(String raw) {
  final s=raw.replaceAll(RegExp(r'\s'),'').replaceAll(',','.');
  if(!RegExp(r'^\d{1,12}(\.\d{1,2})?$').hasMatch(s)) return null;
  final p=s.split('.');
  return int.parse(p[0])*100+(p.length==2?int.parse(p[1].padRight(2,'0')):0);
}
String plural(int n, List<String> forms) {
  if(n%100>=11 && n%100<=14) return forms[2];
  return n%10==1?forms[0]:n%10>=2 && n%10<=4?forms[1]:forms[2];
}
String triplet(int n, bool female) {
  const h=['','сто','двести','триста','четыреста','пятьсот','шестьсот','семьсот','восемьсот','девятьсот'];
  const t=['','','двадцать','тридцать','сорок','пятьдесят','шестьдесят','семьдесят','восемьдесят','девяносто'];
  const teens=['десять','одиннадцать','двенадцать','тринадцать','четырнадцать','пятнадцать','шестнадцать','семнадцать','восемнадцать','девятнадцать'];
  final u=['',female?'одна':'один',female?'две':'два','три','четыре','пять','шесть','семь','восемь','девять'];
  return [h[n~/100],if(n%100>=10 && n%100<20) teens[n%10] else ...[t[n~/10%10],u[n%10]]].where((s)=>s.isNotEmpty).join(' ');
}
String moneyWords(int cents) {
  final rub=cents~/100;
  final parts=<String>[];
  const scales=[['','',''],['тысяча','тысячи','тысяч'],['миллион','миллиона','миллионов'],['миллиард','миллиарда','миллиардов']];
  var rest=rub;
  for(var i=0;rest>0;i++,rest~/=1000) {
    final n=rest%1000;
    if(n>0) parts.insert(0,[triplet(n,i==1),if(i>0) plural(n,scales[i])].join(' '));
  }
  final kop=cents%100;
  final result='${parts.isEmpty?'ноль':parts.join(' ')} ${plural(rub,['рубль','рубля','рублей'])} ${kop.toString().padLeft(2,'0')} ${plural(kop,['копейка','копейки','копеек'])}';
  return result[0].toUpperCase()+result.substring(1);
}
String xmlEscape(String s)=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'),'');
Uint8List makeDocx(String text) {
  final archive=Archive();
  void add(String name,String value){final b=utf8.encode(value);archive.addFile(ArchiveFile(name,b.length,b));}
  add('[Content_Types].xml','<?xml version="1.0" encoding="UTF-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>');
  add('_rels/.rels','<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>');
  final paragraphs=text.split('\n').map((line)=>'<w:p><w:r><w:rPr><w:rFonts w:ascii="Times New Roman" w:hAnsi="Times New Roman" w:cs="Times New Roman"/><w:sz w:val="24"/></w:rPr><w:t xml:space="preserve">${xmlEscape(line)}</w:t></w:r></w:p>').join();
  add('word/document.xml','<?xml version="1.0" encoding="UTF-8"?><w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>$paragraphs<w:sectPr><w:pgSz w:w="11906" w:h="16838"/><w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134"/></w:sectPr></w:body></w:document>');
  return Uint8List.fromList(ZipEncoder().encode(archive)!);
}
