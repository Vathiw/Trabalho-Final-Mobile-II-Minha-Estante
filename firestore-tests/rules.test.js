// Testes das regras do Firestore no emulador local (projeto "demo-", sem nuvem).
// Executar: cd firestore-tests && npm test
import { after, before, beforeEach, test } from 'node:test';
import { readFileSync } from 'node:fs';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { deleteDoc, doc, getDoc, serverTimestamp, setDoc, updateDoc } from 'firebase/firestore';

let env;

const livro = (ownerUid) => ({
  ownerUid,
  title: 'Dom Casmurro',
  author: 'Machado de Assis',
  year: 1899,
  coverUrl: null,
  status: 'wantToRead',
  rating: 0,
  notes: '',
  updatedAt: serverTimestamp(),
});

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-minha-estante',
    firestore: { rules: readFileSync('../firestore.rules', 'utf8'), host: '127.0.0.1', port: 8085 },
  });
});

beforeEach(async () => {
  await env.clearFirestore();
  // Usuário A já tem um livro na estante.
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'users/userA/shelf/OL1W'), { ...livro('userA'), updatedAt: new Date() });
  });
});

after(async () => {
  await env.cleanup();
});

const asUser = (uid) => env.authenticatedContext(uid).firestore();

test('PERMITIDO: usuário A lê o próprio livro', async () => {
  await assertSucceeds(getDoc(doc(asUser('userA'), 'users/userA/shelf/OL1W')));
});

test('PERMITIDO: usuário A cria livro válido na própria estante', async () => {
  await assertSucceeds(setDoc(doc(asUser('userA'), 'users/userA/shelf/OL2W'), livro('userA')));
});

test('PERMITIDO: usuário A atualiza status, nota e anotações', async () => {
  await assertSucceeds(
    updateDoc(doc(asUser('userA'), 'users/userA/shelf/OL1W'), {
      status: 'read',
      rating: 5,
      notes: 'Ótimo',
      updatedAt: serverTimestamp(),
    }),
  );
});

test('PERMITIDO: usuário A remove o próprio livro', async () => {
  await assertSucceeds(deleteDoc(doc(asUser('userA'), 'users/userA/shelf/OL1W')));
});

test('NEGADO: usuário B tenta ler a estante do usuário A', async () => {
  await assertFails(getDoc(doc(asUser('userB'), 'users/userA/shelf/OL1W')));
});

test('NEGADO: usuário B tenta apagar livro do usuário A', async () => {
  await assertFails(deleteDoc(doc(asUser('userB'), 'users/userA/shelf/OL1W')));
});

test('NEGADO: visitante sem login tenta ler', async () => {
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'users/userA/shelf/OL1W')));
});

test('NEGADO: criar livro com ownerUid de outro usuário', async () => {
  await assertFails(setDoc(doc(asUser('userA'), 'users/userA/shelf/OL3W'), livro('userB')));
});

test('NEGADO: nota fora do intervalo 0..5', async () => {
  await assertFails(
    updateDoc(doc(asUser('userA'), 'users/userA/shelf/OL1W'), { rating: 9, updatedAt: serverTimestamp() }),
  );
});

test('NEGADO: alterar o título no update (campo não editável)', async () => {
  await assertFails(
    updateDoc(doc(asUser('userA'), 'users/userA/shelf/OL1W'), { title: 'Outro', updatedAt: serverTimestamp() }),
  );
});

test('NEGADO: qualquer caminho fora de users/{uid}/shelf', async () => {
  await assertFails(setDoc(doc(asUser('userA'), 'config/global'), { x: 1 }));
});
