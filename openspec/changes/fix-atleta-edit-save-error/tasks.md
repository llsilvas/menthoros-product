# Tasks — fix-atleta-edit-save-error

Repositório afetado: `apps/menthoros-front` (branch `fix/fix-atleta-edit-save-error`, em worktree).
Origem: HND-erro-edicao-atleta-20261218. **Implementação NÃO autorizada.** Ordem: 1 → 2 → 3 → 4 → 5.
Em toda task de teste, o teste vem primeiro e **tem de falhar na base** pela asserção do defeito (linha `falha na base:`).

## 1. Mensagem e `code` no diálogo (as duas telas)

- [ ] 1.1 (CA1, CA2, CA3, CA10) `descreverErroSalvarAtleta(error): { message; code? }` em `src/components/features/atleta/` (puro). Casos de **regressão** (passam já com a função nova; o defeito é provado em 1.2 e 3.1), com `ApiError` construído com `body` no formato real: 409 com `message`; 400 com `fields` (2 campos, sem repetição, na ordem do corpo); 400 com `message`; 400 com `fields` vazio → texto padrão; **500 sem corpo → texto padrão; 500 com `message` → texto padrão, não a `message` (regra do 5xx)**; 503 com `message` → texto padrão; erro que não é `ApiError` → texto padrão; `body.code` string devolvido também no 5xx; nenhuma saída contém "Generic Error". verify: `npx vitest run <arquivo>`. falha na base: o arquivo de teste não compila (a função não existe); por isso esta task só prova o contrato da função, e a asserção do defeito ("Generic Error" exibido) está em 1.2 e 3.1.
- [ ] 1.2 (CA1, CA2, CA4, CA6, CA10) `AtletaDialog` usa a função no `catch` (substitui `error.message`, `AtletaDialog.tsx:154`). Testes de componente (hoje não há caso de rejeição em `AtletaDialog.test.tsx`): `onSave` rejeita com 409/400/500-com-message em edição e em criação → diálogo aberto, valores preservados, mensagem esperada; digitar apaga a mensagem; corrigir e salvar chama `onClose`; Cancelar chama `onClose` sem nova chamada de `onSave`. verify: `npm run test:run`. falha na base: o diálogo exibe `error.message` cru.

## 2. Admin (`useCrud` + `AtletasList`)

- [ ] 2.1 (CA7, CA9) Teste de `useCrud` (serviço simulado): `updateAtleta` e `createAtleta` rejeitam com a **mesma instância** de `ApiError` recebida, com `loading:false` e `error:null` no estado; sucesso recarrega a lista; falha só no `loadAtletas` não rejeita e preenche `error` (comportamento atual). Depois relançar nos dois e recolocar `loading:false`. `deleteAtleta`/`loadAtletas` intocados. verify: `npm run test:run`. falha na base: o hook resolve a promessa e guarda a mensagem em `error` (`src/hooks/features/useCrud.ts:85-91`, `:61-67`).
- [ ] 2.2 (CA7, CA8, CA10) Teste de integração `AtletasList` + `AtletaDialog` (serviço simulado, sem busca ativa): recusa 409 (edição e criação), **400 com `fields` e 400 com `message`** e 500-com-message mantêm o diálogo aberto e sem banner; recusa → corrigir → salvar fecha e a lista mostra o valor novo; recusa → cancelar fecha sem gravar; sucesso fecha. `handleSave` deve funcionar sem alteração (a rejeição já impede o `handleCloseDialog`); só ajustar se o teste mostrar o contrário. verify: `npm run test:run`. falha na base: o diálogo fecha após a recusa (`AtletasList.tsx:146-153`).

- [ ] 2.3 (CA7) Falha do `GET` que antecede o `PUT` em `useCrud.updateAtleta` (serviço simulado: `getAtleta` rejeita; `PUT` não é chamado): o hook rejeita com o mesmo erro, `loading:false`, sem banner; em `AtletasList` o diálogo permanece aberto com os valores e a mensagem pelas regras de CA1/CA2. verify: `npm run test:run`. falha na base: o hook engole o erro e o diálogo fecha (`useCrud.ts:85-91`).

## 3. Treinador (`CoachAthletesPage`)

- [ ] 3.1 (CA1, CA2, CA3, CA4, CA5, CA6, CA10) **Arquivo de teste novo** para `CoachAthletesPage` **com o `AtletaDialog` real** (o `CoachAthletesPage.test.tsx` existente mocka o diálogo em `:60`: **não mockar `AtletaDialog`**; copiar dele só os stubs de `DataGrid` (`:25`), `useCoachRoster` e `useOutletContext`), com `AtletasService` simulado: editar com 409 → diálogo aberto, valores preservados, mensagem do servidor, sem "Generic Error"; 400 com `fields` (peso 301, altura 99) → `Revise os dados informados: …`; 409 com `body.code` → `descreverErroSalvarAtleta` (embrulhado em `vi.fn` por `vi.mock` com `importOriginal`) recebe a mesma instância do `ApiError` e devolve o `code`; criação com 409 → mensagem do servidor, não "Atleta já existe"; 500 com `message` → texto padrão; recusa → corrigir → salvar fecha; recusa → cancelar fecha sem nova gravação; sucesso fecha, recarrega o roster e o grid mostra o valor alterado. Assim CA2, CA3 e CA6 ficam provados pelo caminho `/coach/athletes`. **Sem alteração em `CoachAthletesPage.tsx`** (o erro já sobe). verify: `npm run test:run`. falha na base: o 409 exibe "Generic Error: status: 409…" e a criação exibe "Atleta já existe".

## 4. Fluxo crítico (os dois obrigatórios)

- [ ] 4.1 E2E em `tests/e2e/atletas/` (estender `editar-data-nascimento.spec.ts` ou novo spec), rota `/coach/athletes`, papel TECNICO: 409 simulado na rede ao editar → diálogo aberto com a mensagem do servidor; depois corrigir e salvar fecha. verify: `npm run test:e2e` nos specs de atletas. falha na base: o diálogo mostra "Generic Error".
- [ ] 4.2 E2E do ADMIN em `/#/atletas` com `autenticarComPkce` e papel `ADMIN` (`tests/fixtures/pkceAuth.ts:62`, padrão `ADMIN`): 409 simulado na rede ao editar → diálogo permanece aberto com a mensagem do servidor. Obrigatório (sem cláusula de adiamento). verify: `npm run test:e2e` nos specs de atletas. falha na base: o diálogo fecha sem mensagem.

## 5. Validação final

- [ ] 5.1 `npm run lint && npm run build && npm run test:run`. Conferência manual: 409 provocado (dois atletas de teste com o mesmo e-mail; `unique` em `Atleta.java:46`) e 400 provocado com **peso 301 e altura 99** em `/coach/athletes` e em `/atletas`, edição e criação.

## Estimativa

S (aprox. 1 dia). Uma função pura, uma troca no `catch` do diálogo, relançar em duas funções do hook e testes.
