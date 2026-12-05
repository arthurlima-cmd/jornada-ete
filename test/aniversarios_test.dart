import 'package:flutter_test/flutter_test.dart';
import 'package:jornada_ete/dados/aniversarios.dart';

void main() {
  test('lê e grava o formato MM-DD', () {
    final d = DiaMes.ler('03-12')!;
    expect(d.mes, 3);
    expect(d.dia, 12);
    expect(d.codigo, '03-12');
    expect(d.porExtenso, '12 de março');
    expect(DiaMes.ler(''), isNull);
    expect(DiaMes.ler('13-01'), isNull);
    expect(DiaMes.ler('04-31'), isNull);
    expect(DiaMes.ler('02-29'), isNotNull);
  });

  test('conta os dias até o próximo aniversário', () {
    final hoje = DateTime(2026, 12, 5);
    expect(const DiaMes(12, 5).diasAte(hoje), 0);
    expect(const DiaMes(12, 6).diasAte(hoje), 1);
    expect(const DiaMes(12, 4).diasAte(hoje), 364);
    expect(const DiaMes(1, 1).diasAte(hoje), 27);
    expect(quandoTexto(0), 'Hoje');
    expect(quandoTexto(1), 'Amanhã');
    expect(quandoTexto(9), 'Em 9 dias');
  });

  test('29 de fevereiro em ano não bissexto cai no dia 28', () {
    final p = const DiaMes(2, 29).proximaData(DateTime(2027, 1, 10));
    expect(p, DateTime(2027, 2, 28));
    expect(const DiaMes(2, 29).proximaData(DateTime(2028, 1, 10)), DateTime(2028, 2, 29));
  });
}
