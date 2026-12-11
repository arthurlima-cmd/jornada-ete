// Prévia em imagem da categoria Material (formulário e cartão).
// Só roda no APK de teste (PREVIA=1), onde as fontes Roboto estão disponíveis.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jornada_ete/constantes.dart';
import 'package:jornada_ete/tema.dart';
import 'package:jornada_ete/dados/modelos.dart';
import 'package:jornada_ete/telas/aba_avisos.dart';
import 'package:jornada_ete/telas/publicar_aviso.dart';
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

Widget _tela(String titulo, Widget conteudo) => RepaintBoundary(
      key: _chave,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: temaJornada().copyWith(
          textTheme: temaJornada().textTheme.apply(fontFamily: 'Roboto'),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              textStyle: const TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w600),
            ),
          ),
        ),
        home: Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(titulo, style: _roboto.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  conteudo,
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
    await initializeDateFormatting('pt_BR');
    if (!_pular) await _fontes();
  });

  testWidgets('prévia da categoria Material', (tester) async {
    tester.view.physicalSize = const Size(412, 900) * 2.5;
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final form = GlobalKey<FormState>();
    final titulo = TextEditingController(text: 'Material da aula 5');
    final mensagem = TextEditingController(text: 'Apostila da aula 5 e lista de exercícios.');
    final linkOk = TextEditingController(text: 'https://drive.google.com/drive/folders/1AbCdEf');
    final linkRuim = TextEditingController(text: 'drive.google.com/aula5');
    await tester.pumpWidget(_tela(
      'Publicar aviso',
      Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SeletorDia(valor: 'Material', dias: tiposDeAviso, onChanged: (_) {}),
            const SizedBox(height: 12),
            CampoSelecao(
              rotulo: 'Para quem',
              valor: '2º TDG A',
              opcoes: [todasAsTurmas, ...turmasPadrao],
              icone: Icons.groups_outlined,
              dica: 'Selecione a turma',
              onChanged: (_) {},
            ),
            const SizedBox(height: 12),
            TextFormField(controller: titulo, decoration: const InputDecoration(labelText: 'Título')),
            const SizedBox(height: 12),
            TextFormField(
                controller: mensagem,
                minLines: 2,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Mensagem')),
            const SizedBox(height: 12),
            CampoLink(controller: linkOk),
            const SizedBox(height: 16),
            Text('Link inválido (o app avisa):', style: _roboto.copyWith(fontSize: 13)),
            const SizedBox(height: 8),
            CampoLink(controller: linkRuim),
          ],
        ),
      ),
    ));
    form.currentState!.validate();
    await tester.pump();
    await _salvar(tester, '1_formulario_material');

    tester.view.physicalSize = const Size(412, 620) * 2.5;
    final agora = DateTime.now();
    await tester.pumpWidget(_tela(
      'Avisos e eventos',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SeletorDia(valor: 'Material', dias: const ['Todos', ...tiposDeAviso], onChanged: (_) {}),
          const SizedBox(height: 12),
          CartaoAviso(
            aviso: Aviso(
              id: 'm1',
              titulo: 'Material da aula 5',
              mensagem: 'Apostila da aula 5 e lista de exercícios.',
              tipo: 'Material',
              turma: '2º TDG A',
              data: DateTime(agora.year, agora.month, agora.day).add(const Duration(days: 3)),
              criadoEm: agora,
              autor: null,
              autorNome: 'Arthur Lima',
              link: 'https://drive.google.com/drive/folders/1AbCdEf',
            ),
          ),
          CartaoAviso(
            aviso: Aviso(
              id: 'a1',
              titulo: 'Reunião de pais',
              mensagem: 'Sexta-feira, às 19h, no auditório.',
              tipo: 'Aviso',
              turma: todasAsTurmas,
              data: null,
              criadoEm: agora.subtract(const Duration(hours: 3)),
              autor: null,
              autorNome: 'Gestão ETE',
            ),
          ),
        ],
      ),
    ));
    await _salvar(tester, '2_cartao_material');
  }, skip: _pular);
}
