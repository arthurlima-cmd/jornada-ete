// Prévia em imagem do campo de seleção de turma (antes e depois da correção).
// Só roda no APK de teste (PREVIA=1), onde as fontes Roboto estão disponíveis.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jornada_ete/constantes.dart';
import 'package:jornada_ete/tema.dart';
import 'package:jornada_ete/widgets/comuns.dart';

final _pular = Platform.environment['PREVIA'] != '1';
final _chave = GlobalKey();
const _roboto = TextStyle(fontFamily: 'Roboto');

Future<void> _fontes() async {
  final pasta = Platform.environment['FONTES_MATERIAL'] ?? '';
  final roboto = FontLoader('Roboto');
  for (final f in Directory(pasta).listSync()) {
    final n = f.path.split('/').last;
    if (n.startsWith('Roboto') && n.endsWith('.ttf')) {
      roboto.addFont(Future.value(ByteData.view(File(f.path).readAsBytesSync().buffer)));
    }
  }
  await roboto.load();
  final icones = FontLoader('MaterialIcons');
  icones.addFont(Future.value(
      ByteData.view(File('$pasta/MaterialIcons-Regular.otf').readAsBytesSync().buffer)));
  await icones.load();
}

/// Como o campo era antes da correção (rótulo descia por cima da dica).
class _CampoAntigo extends StatelessWidget {
  const _CampoAntigo();
  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Turma',
          prefixIcon: Icon(Icons.groups_outlined),
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        ),
        isEmpty: true,
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: null,
            isExpanded: true,
            hint: const Text('Selecione'),
            items: [for (final o in turmasPadrao) DropdownMenuItem(value: o, child: Text(o))],
            onChanged: (_) {},
          ),
        ),
      );
}

Widget _tela(String titulo, Widget campo) => RepaintBoundary(
      key: _chave,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: temaJornada().copyWith(
          textTheme: temaJornada().textTheme.apply(fontFamily: 'Roboto'),
        ),
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(titulo,
                      style: _roboto.copyWith(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 16),
                  campo,
                ],
              ),
            ),
          ),
        ),
      ),
    );

Future<void> _salvar(WidgetTester tester, String nome) async {
  await tester.pump(const Duration(milliseconds: 600));
  final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(_chave));
  final bytes = await tester.runAsync(() async {
    final img = await b.toImage(pixelRatio: 2.5);
    final d = await img.toByteData(format: ui.ImageByteFormat.png);
    return d!.buffer.asUint8List();
  });
  File('previa/$nome.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!);
}

void main() {
  setUpAll(() async {
    if (!_pular) await _fontes();
  });

  testWidgets('prévia do campo de turma', (tester) async {
    tester.view.physicalSize = const Size(412, 300) * 2.5;
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_tela('Antes', const _CampoAntigo()));
    await _salvar(tester, '1_antes');

    String? escolhida;
    Widget novo() => StatefulBuilder(
          builder: (context, set) => CampoSelecao(
            rotulo: 'Turma',
            valor: escolhida,
            opcoes: turmasPadrao,
            icone: Icons.groups_outlined,
            dica: 'Selecione a turma',
            onChanged: (v) => set(() => escolhida = v),
          ),
        );
    await tester.pumpWidget(_tela('Depois (vazio)', novo()));
    await _salvar(tester, '2_depois_vazio');

    escolhida = turmasPadrao[3];
    await tester.pumpWidget(_tela('Depois (turma escolhida)', novo()));
    await _salvar(tester, '3_depois_escolhida');

    tester.view.physicalSize = const Size(412, 700) * 2.5;
    escolhida = null;
    await tester.pumpWidget(_tela('Depois (lista aberta)', novo()));
    await tester.tap(find.text('Selecione a turma'));
    await tester.pump(const Duration(milliseconds: 600));
    await _salvar(tester, '4_depois_lista');
  }, skip: _pular);
}
