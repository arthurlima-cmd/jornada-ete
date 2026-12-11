import 'package:flutter_test/flutter_test.dart';
import 'package:jornada_ete/constantes.dart';
import 'package:jornada_ete/telas/publicar_aviso.dart';

void main() {
  test('categoria Material existe', () {
    expect(tiposDeAviso, contains('Material'));
  });

  test('valida o link do material', () {
    expect(validarLink(''), isNull);
    expect(validarLink('https://drive.google.com/file/d/abc123/view?usp=sharing'), isNull);
    expect(validarLink('https://docs.google.com/document/d/xyz/edit'), isNull);
    expect(validarLink('http://drive.google.com/abc'), isNotNull);
    expect(validarLink('drive.google.com/abc'), isNotNull);
    expect(validarLink('https://'), isNotNull);
    expect(validarLink('https://drive google.com'), isNotNull);
  });
}
