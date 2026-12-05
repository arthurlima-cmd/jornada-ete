/// Regras de datas dos aniversariantes (sem Firebase, para poder testar).
library;

const List<String> mesesNome = [
  'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
  'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
];

/// Dias de cada mês (fevereiro com 29, para quem nasceu em ano bissexto).
const List<int> diasNoMes = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];

/// Data de aniversário sem o ano.
class DiaMes {
  final int mes; // 1 a 12
  final int dia; // 1 a 31
  const DiaMes(this.mes, this.dia);

  /// Lê o formato salvo no Firestore ("MM-DD"). Devolve null se vazio ou inválido.
  static DiaMes? ler(String texto) {
    final m = RegExp(r'^(\d{1,2})-(\d{1,2})$').firstMatch(texto.trim());
    if (m == null) return null;
    final mes = int.parse(m.group(1)!);
    final dia = int.parse(m.group(2)!);
    if (mes < 1 || mes > 12 || dia < 1 || dia > diasNoMes[mes - 1]) return null;
    return DiaMes(mes, dia);
  }

  /// Formato salvo no Firestore: "03-12".
  String get codigo => '${mes.toString().padLeft(2, '0')}-${dia.toString().padLeft(2, '0')}';

  /// Texto para a tela: "12 de março".
  String get porExtenso => '$dia de ${mesesNome[mes - 1]}';

  /// Próxima data em que o aniversário acontece, a partir de [hoje] (inclusive).
  /// 29 de fevereiro cai em 28 de fevereiro nos anos que não são bissextos.
  DateTime proximaData(DateTime hoje) {
    final base = DateTime(hoje.year, hoje.month, hoje.day);
    DateTime noAno(int ano) {
      final ultimoDia = DateTime(ano, mes + 1, 0).day;
      return DateTime(ano, mes, dia > ultimoDia ? ultimoDia : dia);
    }

    final esteAno = noAno(base.year);
    return esteAno.isBefore(base) ? noAno(base.year + 1) : esteAno;
  }

  /// Quantos dias faltam (0 = hoje).
  int diasAte(DateTime hoje) {
    final base = DateTime.utc(hoje.year, hoje.month, hoje.day);
    final p = proximaData(hoje);
    return DateTime.utc(p.year, p.month, p.day).difference(base).inDays;
  }
}

/// "Hoje", "Amanhã", "Em 5 dias".
String quandoTexto(int dias) {
  if (dias == 0) return 'Hoje';
  if (dias == 1) return 'Amanhã';
  return 'Em $dias dias';
}
