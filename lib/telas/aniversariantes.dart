import 'package:flutter/material.dart';

import '../dados/aniversarios.dart';
import '../dados/modelos.dart';
import '../dados/repositorio.dart';
import '../tema.dart';
import '../widgets/comuns.dart';
import 'editar_perfil.dart';

/// Aniversariantes entre os professores (só aparece no perfil de professor).
class AniversariantesTela extends StatefulWidget {
  final Usuario professor;
  const AniversariantesTela({super.key, required this.professor});

  @override
  State<AniversariantesTela> createState() => _AniversariantesTelaState();
}

class _AniversariantesTelaState extends State<AniversariantesTela> {
  late final Stream<List<Usuario>> _professores = Repo.professores();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Aniversariantes')),
      body: StreamBuilder<List<Usuario>>(
        stream: _professores,
        builder: (context, snap) {
          if (snap.hasError) return ErroCarregar(erro: snap.error);
          if (!snap.hasData) return const Carregando();
          final lista = snap.data!;
          // O próprio perfil vem da lista, para refletir a data recém-informada.
          final eu = lista.firstWhere((p) => p.uid == widget.professor.uid,
              orElse: () => widget.professor);
          return _Lista(eu: eu, professores: lista);
        },
      ),
    );
  }
}

class _Item {
  final Usuario pessoa;
  final DiaMes data;
  final int dias;
  const _Item(this.pessoa, this.data, this.dias);
}

class _Lista extends StatelessWidget {
  final Usuario eu;
  final List<Usuario> professores;
  const _Lista({required this.eu, required this.professores});

  @override
  Widget build(BuildContext context) {
    final hoje = DateTime.now();
    final itens = <_Item>[];
    var semData = 0;
    for (final p in professores) {
      final d = DiaMes.ler(p.aniversario);
      if (d == null) {
        semData++;
      } else {
        itens.add(_Item(p, d, d.diasAte(hoje)));
      }
    }
    itens.sort((a, b) {
      final c = a.dias.compareTo(b.dias);
      return c != 0 ? c : a.pessoa.nome.toLowerCase().compareTo(b.pessoa.nome.toLowerCase());
    });

    final deHoje = itens.where((i) => i.dias == 0).toList();
    final proximos = itens.where((i) => i.dias > 0 && i.dias <= 30).toList();

    // Ano inteiro, de janeiro a dezembro.
    final porMes = <int, List<_Item>>{};
    for (final i in itens) {
      porMes.putIfAbsent(i.data.mes, () => []).add(i);
    }
    for (final l in porMes.values) {
      l.sort((a, b) {
        final c = a.data.dia.compareTo(b.data.dia);
        return c != 0 ? c : a.pessoa.nome.toLowerCase().compareTo(b.pessoa.nome.toLowerCase());
      });
    }

    final minhaData = DiaMes.ler(eu.aniversario);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (minhaData == null)
          _ConviteData(eu: eu)
        else
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'Seu aniversário: ${minhaData.porExtenso}',
              style: const TextStyle(color: Cores.textoSecundario),
            ),
          ),
        if (deHoje.isNotEmpty) ...[
          const SizedBox(height: 8),
          _Destaque(itens: deHoje),
        ],
        const TituloSecao('Próximos 30 dias'),
        if (proximos.isEmpty)
          const _Vazio('Nenhum aniversário nos próximos 30 dias.')
        else
          _Bloco(children: [for (final i in proximos) _Linha(item: i, mostrarQuando: true)]),
        const TituloSecao('Ano inteiro'),
        if (itens.isEmpty)
          const _Vazio('Nenhum professor informou a data de aniversário ainda.')
        else
          for (var mes = 1; mes <= 12; mes++)
            if (porMes[mes] != null) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
                child: Text(
                  mesesNome[mes - 1][0].toUpperCase() + mesesNome[mes - 1].substring(1),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: mes == hoje.month ? Cores.azulMedio : Cores.texto,
                  ),
                ),
              ),
              _Bloco(children: [for (final i in porMes[mes]!) _Linha(item: i, mostrarQuando: false)]),
            ],
        if (semData > 0)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              semData == 1
                  ? '1 professor(a) ainda não informou a data.'
                  : '$semData professores ainda não informaram a data.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Cores.textoSecundario, fontSize: 13),
            ),
          ),
        const SizedBox(height: 8),
        const Text(
          'Só professores veem esta lista. O ano de nascimento não é pedido.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Cores.textoSecundario, fontSize: 12),
        ),
      ],
    );
  }
}

class _Destaque extends StatelessWidget {
  final List<_Item> itens;
  const _Destaque({required this.itens});
  @override
  Widget build(BuildContext context) {
    final nomes = itens.map((i) => i.pessoa.nome).join(', ');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Cores.azul,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.cake, color: Cores.amarelo, size: 36),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hoje tem aniversário!',
                  style: TextStyle(color: Cores.amarelo, fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(nomes, style: const TextStyle(color: Colors.white, fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConviteData extends StatelessWidget {
  final Usuario eu;
  const _ConviteData({required this.eu});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Cores.azulClaro,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.cake_outlined, color: Cores.azul),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Você ainda não informou seu aniversário.'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => EditarPerfilTela(usuario: eu)),
            ),
            child: const Text('Informar'),
          ),
        ],
      ),
    );
  }
}

class _Bloco extends StatelessWidget {
  final List<Widget> children;
  const _Bloco({required this.children});
  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Cores.borda),
        ),
        child: Column(children: children),
      );
}

class _Linha extends StatelessWidget {
  final _Item item;
  final bool mostrarQuando;
  const _Linha({required this.item, required this.mostrarQuando});
  @override
  Widget build(BuildContext context) {
    final hoje = item.dias == 0;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: hoje ? Cores.amarelo : Cores.azul,
        foregroundColor: hoje ? Cores.azul : Colors.white,
        child: hoje ? const Icon(Icons.cake) : Text(item.pessoa.iniciais),
      ),
      title: Text(item.pessoa.nome.isEmpty ? 'Professor(a)' : item.pessoa.nome),
      subtitle: Text(item.data.porExtenso),
      trailing: (mostrarQuando || hoje)
          ? Chip(
              label: Text(quandoTexto(item.dias)),
              backgroundColor: hoje ? Cores.amarelo : Cores.azulClaro,
              side: BorderSide.none,
              visualDensity: VisualDensity.compact,
            )
          : null,
    );
  }
}

class _Vazio extends StatelessWidget {
  final String texto;
  const _Vazio(this.texto);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Text(texto, style: const TextStyle(color: Cores.textoSecundario)),
      );
}
