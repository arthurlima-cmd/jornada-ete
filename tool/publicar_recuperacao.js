#!/usr/bin/env node
// Publica no Jornada ETEADC o calendário da Recuperação Final 2026 (Integrado).
// Cria uma "prova" por disciplina e turma (aba Provas) e um aviso por turma (aba Avisos).
//
// Uso, no Cloud Shell (https://shell.cloud.google.com), dentro da pasta do projeto:
//   cd ~/jornada-ete/tool && npm install --no-save firebase-admin@12 && node publicar_recuperacao.js
//
// Opções:
//   --simular   só mostra o que seria publicado, sem gravar nada
//   --apagar    remove tudo o que este script publicou (provas e avisos deste lote)
//
// Pode rodar de novo: os documentos têm identificadores fixos, então nada é duplicado.

const fs = require('fs');
const path = require('path');

const PROJETO = 'compettec-ui6cbh';
const dados = JSON.parse(fs.readFileSync(path.join(__dirname, 'dados', 'recuperacao_final_2026.json'), 'utf8'));
const simular = process.argv.includes('--simular');
const apagar = process.argv.includes('--apagar');

const slug = (t) => String(t || '').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/[^A-Za-z0-9]/g, '');
const DIAS = ['domingo', 'segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado'];

// Hora de início no horário de Brasília (UTC-3): "8h às 9h30" -> 8h, "10h às 11h30" -> 10h.
const horaInicio = (horario) => parseInt(String(horario || '12'), 10) || 12;
function dataDoDia(iso, horario) {
  const [a, m, d] = iso.split('-').map(Number);
  return new Date(Date.UTC(a, m - 1, d, horaInicio(horario) + 3, 0, 0));
}
function rotuloDia(iso) {
  const [a, m, d] = iso.split('-').map(Number);
  const dia = DIAS[new Date(Date.UTC(a, m - 1, d, 15)).getUTCDay()];
  return `${String(d).padStart(2, '0')}/${String(m).padStart(2, '0')} (${dia})`;
}

// ---------- provas: uma por disciplina e turma ----------
const provas = dados.provas.map((p) => ({
  id: `${slug(dados.lote)}_${slug(p.turma)}_${p.data.replace(/-/g, '')}_${slug(p.disciplina)}`,
  doc: {
    disciplina: p.disciplina,
    tipo: 'Recuperação',
    turma: p.turma,
    conteudo: `Recuperação final · ${p.horario}`,
    data: dataDoDia(p.data, p.horario),
    professor_nome: '',
    lote: dados.lote,
  },
}));

// ---------- avisos: um por turma, com o resumo dos três dias ----------
const porTurma = {};
for (const p of dados.provas) {
  ((porTurma[p.turma] ??= {})[p.data] ??= {})[p.horario] ??= [];
  porTurma[p.turma][p.data][p.horario].push(p.disciplina);
}
const avisos = Object.entries(porTurma).map(([turma, dias]) => {
  const linhas = Object.keys(dias).sort().map((d) => {
    const blocos = Object.keys(dias[d]).sort((x, y) => horaInicio(x) - horaInicio(y)).map((h) => `${h}: ${dias[d][h].join(', ')}`);
    return `${rotuloDia(d)} – ${blocos.join(' | ')}`;
  });
  const primeiro = Object.keys(dias).sort()[0];
  return {
    id: `${slug(dados.lote)}_aviso_${slug(turma)}`,
    doc: {
      titulo: dados.titulo,
      mensagem: `Calendário das avaliações de recuperação final da sua turma:\n${linhas.join('\n')}\n` +
        'Confira cada disciplina na aba Provas.',
      tipo: 'Aviso',
      turma,
      data: dataDoDia(primeiro),
      autor_nome: 'Gestão ETE',
      lote: dados.lote,
    },
  };
});

async function main() {
  console.log(`${dados.titulo}: ${provas.length} provas em ${avisos.length} turmas e ${avisos.length} avisos.`);
  if (simular) {
    console.log('\nExemplo de prova:', JSON.stringify(provas[0], null, 1));
    console.log('\nExemplo de aviso:\n' + avisos[0].doc.mensagem);
    console.log('\n(--simular: nada foi gravado)');
    return;
  }

  const admin = require('firebase-admin');
  admin.initializeApp({ projectId: PROJETO });
  const db = admin.firestore();
  const agora = admin.firestore.FieldValue.serverTimestamp();

  const ops = [
    ...provas.map((p) => ({ ref: db.collection('provas').doc(p.id), doc: p.doc })),
    ...avisos.map((a) => ({ ref: db.collection('avisos').doc(a.id), doc: { ...a.doc, criado_em: agora } })),
  ];
  for (let i = 0; i < ops.length; i += 400) {
    const lote = db.batch();
    for (const o of ops.slice(i, i + 400)) {
      if (apagar) lote.delete(o.ref);
      else lote.set(o.ref, o.doc);
    }
    await lote.commit();
  }
  console.log(apagar ? 'Removido do aplicativo.' : 'Publicado! Abra o app nas abas Provas e Avisos.');
}

main().catch((e) => {
  console.error('Erro:', e.message);
  if (/credential|authenticat|permission|refresh_token|metadata/i.test(e.message)) {
    console.error('Falta autorizar o acesso ao Firebase. Rode, com a conta dona do projeto:');
    console.error('  gcloud auth application-default login');
    console.error('  gcloud auth application-default set-quota-project ' + PROJETO);
    console.error('e depois rode este comando de novo.');
  }
  process.exit(1);
});
