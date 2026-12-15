import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legal_slate/logic.dart';
void main(){
 test('money exact and plural forms',(){expect(parseMoney('5 000 000'),500000000);expect(moneyWords(500000000),'Пять миллионов рублей 00 копеек');expect(moneyWords(200101),'Две тысячи один рубль 01 копейка');expect(parseMoney('1,001'),isNull);});
 test('passport and date',(){expect(validateField('sellerSeries','45 12'),isNull);expect(validateField('buyerNumber','12345'),isNotNull);expect(validateField('date','31.02.2026'),isNotNull);});
 test('docx archive and XML escaping',(){final a=ZipDecoder().decodeBytes(makeDocx('А & Б'));expect(a.findFile('[Content_Types].xml'),isNotNull);expect(utf8.decode(a.findFile('word/document.xml')!.content as List<int>),contains('А &amp; Б'));});
}
