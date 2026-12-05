import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../dados/aniversarios.dart';
import '../dados/modelos.dart';
import '../dados/repositorio.dart';
import '../widgets/campo_turma.dart';
import '../widgets/comuns.dart';

/// "Suas informações": agora o botão Salvar grava de verdade
/// (no protótipo ele só executava print).
class EditarPerfilTela extends StatefulWidget {
  final Usuario usuario;
  const EditarPerfilTela({super.key, required this.usuario});
  @override
  State<EditarPerfilTela> createState() => _EditarPerfilTelaState();
}

class _EditarPerfilTelaState extends State<EditarPerfilTela> {
  final _form = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.usuario.nome);
  late final _matricula = TextEditingController(text: widget.usuario.matricula);
  late String? _turma = widget.usuario.turma.isEmpty ? null : widget.usuario.turma;
  late DiaMes? _aniversario = DiaMes.ler(widget.usuario.aniversario);
  bool _salvando = false;

  @override
  void dispose() {
    _nome.dispose();
    _matricula.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _salvando = true);
    try {
      final nome = _nome.text.trim();
      await Repo.atualizarPerfil(
        widget.usuario.uid,
        nome: nome,
        matricula: _matricula.text.trim(),
        turma: widget.usuario.ehProfessor ? null : _turma,
        aniversario: widget.usuario.ehProfessor ? (_aniversario?.codigo ?? '') : null,
      );
      await FirebaseAuth.instance.currentUser?.updateDisplayName(nome);
      if (!mounted) return;
      mostrarAviso(context, 'Dados atualizados.');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) mostrarAviso(context, mensagemDeErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _escolherAniversario() async {
    final escolhido = await showDialog<DiaMes>(
      context: context,
      builder: (_) => _DialogoAniversario(inicial: _aniversario),
    );
    if (escolhido != null) setState(() => _aniversario = escolhido);
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.usuario;
    return Scaffold(
      appBar: AppBar(title: const Text('Suas informações')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nome,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nome completo',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) =>
                    (v ?? '').trim().length < 3 ? 'Informe seu nome.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: u.email,
                enabled: false,
                decoration: const InputDecoration(
                  labelText: 'E-mail (não pode ser alterado)',
                  prefixIcon: Icon(Icons.mail_outline),
                ),
              ),
              const SizedBox(height: 12),
              if (!u.ehProfessor) ...[
                CampoTurma(
                  valor: _turma,
                  onChanged: (v) => setState(() => _turma = v),
                ),
                const SizedBox(height: 12),
              ],
              if (u.ehProfessor) ...[
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _escolherAniversario,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Aniversário (dia e mês)',
                      prefixIcon: const Icon(Icons.cake_outlined),
                      helperText: 'Aparece só para professores, na lista de aniversariantes.',
                      suffixIcon: _aniversario == null
                          ? const Icon(Icons.edit_calendar_outlined)
                          : IconButton(
                              tooltip: 'Remover data',
                              icon: const Icon(Icons.close),
                              onPressed: () => setState(() => _aniversario = null),
                            ),
                    ),
                    child: Text(_aniversario?.porExtenso ?? 'Toque para informar'),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _matricula,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Número de matrícula',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _salvando ? null : _salvar,
                child: Text(_salvando ? 'Salvando...' : 'Salvar alterações'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// Escolha do dia e do mês (sem o ano).
class _DialogoAniversario extends StatefulWidget {
  final DiaMes? inicial;
  const _DialogoAniversario({this.inicial});
  @override
  State<_DialogoAniversario> createState() => _DialogoAniversarioState();
}

class _DialogoAniversarioState extends State<_DialogoAniversario> {
  late int _mes = widget.inicial?.mes ?? DateTime.now().month;
  late int _dia = widget.inicial?.dia ?? 1;

  @override
  Widget build(BuildContext context) {
    final maxDia = diasNoMes[_mes - 1];
    if (_dia > maxDia) _dia = maxDia;
    return AlertDialog(
      title: const Text('Seu aniversário'),
      content: Row(
        children: [
          SizedBox(
            width: 80,
            child: DropdownButtonFormField<int>(
              key: ValueKey('dia-$_mes'),
              initialValue: _dia,
              decoration: const InputDecoration(labelText: 'Dia'),
              items: [
                for (var d = 1; d <= maxDia; d++) DropdownMenuItem(value: d, child: Text('$d')),
              ],
              onChanged: (v) => setState(() => _dia = v ?? _dia),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<int>(
              key: ValueKey(_mes),
              initialValue: _mes,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Mês'),
              items: [
                for (var m = 1; m <= 12; m++)
                  DropdownMenuItem(
                    value: m,
                    child: Text(mesesNome[m - 1][0].toUpperCase() + mesesNome[m - 1].substring(1)),
                  ),
              ],
              onChanged: (v) => setState(() => _mes = v ?? _mes),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () => Navigator.pop(context, DiaMes(_mes, _dia)),
          child: const Text('OK'),
        ),
      ],
    );
  }
}
