// Testes das regras do Firestore no emulador.
// Correr (na pasta firebase/): npx firebase emulators:exec --only firestore --project demo-quizlux "node teste/regras.test.mjs"
import { readFileSync } from 'node:fs';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, setDoc, updateDoc, getDoc, getDocs, collection, query, where, serverTimestamp, Timestamp } from 'firebase/firestore';

const env = await initializeTestEnvironment({
  projectId: 'demo-quizlux',
  firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'), host: '127.0.0.1', port: 8080 },
});

let falhas = 0, total = 0;
async function caso(nome, f) {
  total++;
  try { await f(); console.log('ok   ', nome); }
  catch (e) { falhas++; console.log('FALHA', nome, '\n      ', e.message.split('\n')[0]); }
}
const db = (uid) => env.authenticatedContext(uid).firestore();
const anon = () => env.unauthenticatedContext().firestore();
const dez = Array.from({ length: 10 }, (_, i) => `q${i}`);
const hoje = (() => { const d = new Date(); return `${d.getUTCFullYear()}${String(d.getUTCMonth() + 1).padStart(2, '0')}${String(d.getUTCDate()).padStart(2, '0')}`; })();
const inicial = () => ({ respostas: [], vista: 0, vistaEm: serverTimestamp(), inicio: serverTimestamp() });
const espera = (ms) => new Promise((r) => setTimeout(r, ms));

async function novoDuelo(uid, id, extra = {}) {
  await setDoc(doc(db(uid), 'duelos', id), {
    criador: uid, convidado: null, participantes: [uid], perguntas: dez, topico: null,
    alcunhas: { [uid]: uid === 'ana' ? 'Ana' : 'Rui' }, desforraDe: null, criadoEm: serverTimestamp(), ...extra,
  });
}

// --- jogadores
await caso('cria o próprio perfil com XP 0', () => assertSucceeds(setDoc(doc(db('ana'), 'jogadores/ana'), { alcunha: 'Ana', xp: 0, xpEm: serverTimestamp(), criadoEm: serverTimestamp() })));
await caso('não cria perfil de outro', () => assertFails(setDoc(doc(db('ana'), 'jogadores/rui'), { alcunha: 'Rui', xp: 0, xpEm: serverTimestamp(), criadoEm: serverTimestamp() })));
await caso('não começa com XP', () => assertFails(setDoc(doc(db('rui'), 'jogadores/rui'), { alcunha: 'Rui', xp: 5000, xpEm: serverTimestamp(), criadoEm: serverTimestamp() })));
await caso('alcunha inválida recusada', () => assertFails(setDoc(doc(db('rui'), 'jogadores/rui'), { alcunha: 'x', xp: 0, xpEm: serverTimestamp(), criadoEm: serverTimestamp() })));
await caso('cria perfil do Rui', () => assertSucceeds(setDoc(doc(db('rui'), 'jogadores/rui'), { alcunha: 'Rui Zé', xp: 0, xpEm: serverTimestamp(), criadoEm: serverTimestamp() })));
await caso('muda a alcunha', () => assertSucceeds(updateDoc(doc(db('ana'), 'jogadores/ana'), { alcunha: 'Ana P.' })));
await caso('XP logo a seguir à criação é recusado (10 s)', () => assertFails(updateDoc(doc(db('ana'), 'jogadores/ana'), { xp: 100, xpEm: serverTimestamp() })));
await env.withSecurityRulesDisabled(async (c) => updateDoc(doc(c.firestore(), 'jogadores/ana'), { xpEm: Timestamp.fromMillis(Date.now() - 60000) }));
await caso('XP acima de 2000 recusado', () => assertFails(updateDoc(doc(db('ana'), 'jogadores/ana'), { xp: 2500, xpEm: serverTimestamp() })));
await caso('soma XP', () => assertSucceeds(updateDoc(doc(db('ana'), 'jogadores/ana'), { xp: 1500, xpEm: serverTimestamp() })));
await caso('XP não desce', async () => {
  await env.withSecurityRulesDisabled(async (c) => updateDoc(doc(c.firestore(), 'jogadores/ana'), { xpEm: Timestamp.fromMillis(Date.now() - 60000) }));
  await assertFails(updateDoc(doc(db('ana'), 'jogadores/ana'), { xp: 10, xpEm: serverTimestamp() }));
});
await caso('sem sessão não lê', () => assertFails(getDoc(doc(anon(), 'jogadores/ana'))));

// --- duelos
await caso('cria duelo', () => assertSucceeds(novoDuelo('ana', 'ABC234')));
await caso('código fora do alfabeto recusado', () => assertFails(novoDuelo('ana', 'ABCD10')));
await caso('duelo com 9 perguntas recusado', () => assertFails(novoDuelo('ana', 'ABC235', { perguntas: dez.slice(1) })));
await caso('não cria duelo em nome de outro', () => assertFails(setDoc(doc(db('rui'), 'duelos', 'ABC236'), {
  criador: 'ana', convidado: null, participantes: ['ana'], perguntas: dez, topico: null, alcunhas: { ana: 'Ana' }, desforraDe: null, criadoEm: serverTimestamp() })));
await caso('não cria duelo já com convidado escolhido', () => assertFails(novoDuelo('ana', 'ABC237', { convidado: 'rui', participantes: ['ana', 'rui'], alcunhas: { ana: 'Ana', rui: 'Rui' } })));
await caso('qualquer jogador abre um duelo pelo código', () => assertSucceeds(getDoc(doc(db('rui'), 'duelos/ABC234'))));
await caso('o criador não entra como convidado', () => assertFails(updateDoc(doc(db('ana'), 'duelos/ABC234'), { convidado: 'ana', participantes: ['ana', 'ana'], 'alcunhas.ana': 'Ana' })));
await caso('entrar não pode mudar as perguntas', () => assertFails(updateDoc(doc(db('rui'), 'duelos/ABC234'), { convidado: 'rui', participantes: ['ana', 'rui'], 'alcunhas.rui': 'Rui', perguntas: dez.slice().reverse() })));
await caso('o Rui entra pelo código', () => assertSucceeds(updateDoc(doc(db('rui'), 'duelos/ABC234'), { convidado: 'rui', participantes: ['ana', 'rui'], 'alcunhas.rui': 'Rui' })));
await caso('um terceiro já não entra', () => assertFails(updateDoc(doc(db('eva'), 'duelos/ABC234'), { convidado: 'eva', participantes: ['ana', 'eva'], 'alcunhas.eva': 'Eva' })));
await caso('lista os próprios duelos', () => assertSucceeds(getDocs(query(collection(db('rui'), 'duelos'), where('participantes', 'array-contains', 'rui')))));
await caso('não lista os duelos dos outros', () => assertFails(getDocs(query(collection(db('eva'), 'duelos'), where('participantes', 'array-contains', 'rui')))));
await caso('desforra com o adversário', () => assertSucceeds(novoDuelo('rui', 'DEF234', { convidado: 'ana', participantes: ['rui', 'ana'], alcunhas: { rui: 'Rui', ana: 'Ana' }, desforraDe: 'ABC234' })));
await caso('desforra com quem não jogou recusada', () => assertFails(novoDuelo('rui', 'DEF235', { convidado: 'eva', participantes: ['rui', 'eva'], alcunhas: { rui: 'Rui', eva: 'Eva' }, desforraDe: 'ABC234' })));

// --- turnos
const turno = (uid, id = 'ABC234') => doc(db(uid), `duelos/${id}/turnos/${uid}`);
await caso('quem não participa não joga', () => assertFails(setDoc(turno('eva'), inicial())));
await caso('turno não pode começar com respostas', () => assertFails(setDoc(turno('ana'), { ...inicial(), respostas: [{ r: 1, ms: 100 }] })));
await caso('a Ana começa o turno', () => assertSucceeds(setDoc(turno('ana'), inicial())));
await caso('não recomeça o turno', () => assertFails(setDoc(turno('ana'), inicial())));
await caso('não salta para a pergunta 1 sem responder', () => assertFails(updateDoc(turno('ana'), { vista: 1, vistaEm: serverTimestamp() })));
await caso('opção 4 recusada', () => assertFails(updateDoc(turno('ana'), { respostas: [{ r: 4, ms: 900 }] })));
await caso('pontuação escrita recusada', () => assertFails(updateDoc(turno('ana'), { respostas: [{ r: 1, ms: 900 }], pontos: 9999 })));
await caso('responde à pergunta 0', () => assertSucceeds(updateDoc(turno('ana'), { respostas: [{ r: 1, ms: 900 }] })));
await caso('não responde outra vez à pergunta 0', () => assertFails(updateDoc(turno('ana'), { respostas: [{ r: 2, ms: 500 }] })));
await caso('não acrescenta resposta sem abrir a pergunta 1', () => assertFails(updateDoc(turno('ana'), { respostas: [{ r: 1, ms: 900 }, { r: 0, ms: 900 }] })));
await caso('abre a pergunta 1', () => assertSucceeds(updateDoc(turno('ana'), { vista: 1, vistaEm: serverTimestamp() })));
await caso('não muda a resposta anterior', () => assertFails(updateDoc(turno('ana'), { respostas: [{ r: 2, ms: 900 }, { r: 0, ms: 900 }] })));
await caso('o Rui não escreve no turno da Ana', () => assertFails(updateDoc(doc(db('rui'), 'duelos/ABC234/turnos/ana'), { respostas: [{ r: 1, ms: 900 }, { r: 0, ms: 900 }] })));
await caso('o Rui lê o turno da Ana (duelo fantasma)', () => assertSucceeds(getDoc(doc(db('rui'), 'duelos/ABC234/turnos/ana'))));
await caso('a Eva não lê o turno da Ana', () => assertFails(getDoc(doc(db('eva'), 'duelos/ABC234/turnos/ana'))));
// Tempo declarado mais rápido do que o servidor viu: a pergunta abriu há 20 s.
await env.withSecurityRulesDisabled(async (c) => updateDoc(doc(c.firestore(), 'duelos/ABC234/turnos/ana'), { vistaEm: Timestamp.fromMillis(Date.now() - 20000) }));
await caso('tempo de 1 s declarado 20 s depois é recusado', () => assertFails(updateDoc(turno('ana'), { respostas: [{ r: 1, ms: 900 }, { r: 0, ms: 1000 }] })));
await caso('tempo esgotado aceite a qualquer momento', () => assertSucceeds(updateDoc(turno('ana'), { respostas: [{ r: 1, ms: 900 }, { r: -1, ms: 10000 }] })));
await caso('turno completo: a pergunta 10 não existe', async () => {
  await env.withSecurityRulesDisabled(async (c) => updateDoc(doc(c.firestore(), 'duelos/ABC234/turnos/ana'), {
    vista: 9, respostas: Array.from({ length: 10 }, () => ({ r: 0, ms: 1000 })) }));
  await assertFails(updateDoc(turno('ana'), { vista: 10, vistaEm: serverTimestamp() }));
});

// --- Daily 10
const jogada = (uid, dia = hoje) => doc(db(uid), `daily/${dia}/jogadas/${uid}`);
await caso('joga o Daily 10 de hoje', () => assertSucceeds(setDoc(jogada('ana'), inicial())));
await caso('segunda participação no mesmo dia recusada', () => assertFails(setDoc(jogada('ana'), inicial())));
await caso('Daily 10 de outro dia recusado', () => assertFails(setDoc(jogada('rui', '20250101'), inicial())));
await caso('responde no Daily 10', () => assertSucceeds(updateDoc(jogada('ana'), { respostas: [{ r: 3, ms: 4000 }] })));

// --- denúncias e atividade
await caso('denuncia uma pergunta', () => assertSucceeds(setDoc(doc(db('rui'), 'denuncias/d1'), { pergunta: 'q1', motivo: 'errada', lingua: 'pt-PT', uid: 'rui', em: serverTimestamp() })));
await caso('motivo fora da lista recusado', () => assertFails(setDoc(doc(db('rui'), 'denuncias/d2'), { pergunta: 'q1', motivo: 'xpto', lingua: 'pt-PT', uid: 'rui', em: serverTimestamp() })));
await caso('jogador não lê denúncias', () => assertFails(getDoc(doc(db('rui'), 'denuncias/d1'))));
await caso('regista o dia de hoje', () => assertSucceeds(setDoc(doc(db('rui'), `atividade/rui/dias/${hoje}`), { em: serverTimestamp() })));
await caso('não regista outro dia', () => assertFails(setDoc(doc(db('rui'), 'atividade/rui/dias/20250101'), { em: serverTimestamp() })));
await env.withSecurityRulesDisabled(async (c) => setDoc(doc(c.firestore(), 'config/admins'), { uids: ['andre'] }));
await caso('admin lê denúncias e duelos', async () => {
  await assertSucceeds(getDoc(doc(db('andre'), 'denuncias/d1')));
  await assertSucceeds(getDocs(collection(db('andre'), 'duelos')));
  await assertSucceeds(getDocs(collection(db('andre'), 'atividade/rui/dias')));
});

await env.cleanup();
console.log(`\n${total - falhas} de ${total} casos passaram.`);
process.exit(falhas ? 1 : 0);
