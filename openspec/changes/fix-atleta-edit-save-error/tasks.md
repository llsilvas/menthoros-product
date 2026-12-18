# Tasks — fix-atleta-edit-save-error

Repositório afetado: `apps/menthoros-front` (branch `fix/fix-atleta-edit-save-error`, em worktree).
Origem: HND-erro-edicao-atleta-20261218. **Implementação NÃO autorizada.** Ordem: 1 → 2 → 3 → 4 → 5.
Em toda task de teste, o teste vem primeiro e **tem de falhar na base** pela asserção do defeito (linha `falha na base:`).

## 1. Mensagem e `code` no diálogo (as duas telas)

- [ ] 1.1 (CA1, CA2, CA3, CA10) `descreverErroSalvarAtleta(error): { message; code? }` em `src/components/features/atleta/` (puro). Casos, com `ApiError` construído com `body` no formato real: 409 com `message`; 400 com `fields` (2 campos, sem repetição, na ordem do corpo); 400 com `message`; 400 com `fields` vazio → texto padrão; **500 sem corpo → texto padrão; 500 com `message` → texto padrão, não a `message` (regra do 5xx)**; 503 com `message` → texto padrão; erro que não é `ApiError` → texto padrão; `body.code` string devolvido também no 5xx; nenhuma saída contém "Generic Error". verify: `npx vitest run <arquivo>`. falha na base: a função não existe (e `error.message` do 409 exibe "Generic Error").
- [ ] 1.2 (CA1, CA2, CA4, CA6, CA10) `AtletaDialog` usa a função no `catch` (substitui `error.message`, `AtletaDialog.tsx:154`). Testes de componente (hoje não há caso de rejeição em `AtletaDialog.test.tsx`): `onSave` rejeita com 409/400/500-com-message em edição e em criação → diálogo aberto, valores preservados, mensagem esperada; digitar apaga a mensagem; corrigir e salvar chama `onClose`; Cancelar chama `onClose` sem nova chamada de `onSave`. verify: `npm run test:run`. falha na base: o diálogo exibe `error.message` cru.

## 2. Admin (`useCrud` + `AtletasList`)

- [ ] 2.1 (CA7, CA9) Teste de `useCrud` (serviço simulado): `updateAtleta` e `createAtleta` rejeitam com a **mesma instância** de `ApiError` recebida, com `loading:false` e `error:null` no estado; sucesso recarrega a lista; falha só no `loadAtletas` não rejeita e preenche `error` (comportamento atual). Depois relançar nos dois e recolocar `loading:false`. `deleteAtleta`/`loadAtletas` intocados. verify: `npm run test:run`. falha na base: o hook resolve a promessa e guarda a mensagem em `error` (`src/hooks/features/useCrud.ts:85-91`, `:61-67`).
- [ ] 2.2 (CA7, CA8, CA10) Teste de integração `AtletasList` + `AtletaDialog` (serviço simulado, sem busca ativa): recusa 409 (edição e criação) e 500-com-message mantêm o diálogo aberto e sem banner; recusa → corrigir → salvar fecha e a lista mostra o valor novo; recusa → cancelar fecha sem gravar; sucesso fecha. `handleSave` deve funcionar sem alteração (a rejeição já impede o `handleCloseDialog`); só ajustar se o teste mostrar o contrário. verify: `npm run test:run`. falha na base: o diálogo fecha após a recusa (`AtletasList.tsx:146-153`).

## 3. Treinador (`CoachAthletesPage`)

- [ ] 3.1 (CA1, CA2, CA3, CA6, CA10) **Arquivo de teste novo** para `CoachAthletesPage` **com o `AtletaDialog` real** (o `CoachAthletesPage.test.tsx` existente mocka o diálogo em `:60` e o DataGrid em `:25`; não reaproveitar esses mocks), com `AtletasService` simulado: editar com 409 → diálogo aberto, valores preservados, mensagem do servidor, sem "Generic Error"; 400 com `fields` (peso 301, altura 99) → `Revise os dados informados: …`; 409 com `body.code` → o erro recebido pelo diálogo é o `ApiError` original e o `code` fica acessível; criação com 409 → mensagem do servidor, não "Atleta já existe"; 500 com `message` → texto padrão; sucesso fecha e recarrega o roster. Assim CA2, CA3 e CA6 ficam provados pelo caminho `/coach/athletes`. **Sem alteração em `CoachAthletesPage.tsx`** (o erro já sobe). verify: `npm run test:run`. falha na base: o 409 exibe "Generic Error: status: 409…" e a criação exibe "Atleta já existe".

## 4. Fluxo crítico (os dois obrigatórios)

- [ ] 4.1 E2E em `tests/e2e/atletas/` (estender `editar-data-nascimento.spec.ts` ou novo spec), rota `/coach/athletes`, papel TECNICO: 409 simulado na rede ao editar → diálogo aberto com a mensagem do servidor; depois corrigir e salvar fecha. verify: `npm run test:e2e` nos specs de atletas. falha na base: o diálogo mostra "Generic Error".
- [ ] 4.2 E2E do ADMIN em `/#/atletas` com `autenticarComPkce` e papel `ADMIN` (`tests/fixtures/pkceAuth.ts:62`, padrão `ADMIN`): 409 simulado na rede ao editar → diálogo permanece aberto com a mensagem do servidor. Obrigatório (sem cláusula de adiamento). verify: `npm run test:e2e` nos specs de atletas. falha na base: o diálogo fecha sem mensagem.

## 5. Validação final

- [ ] 5.1 `npm run lint && npm run build && npm run test:run`. Conferência manual: 409 provocado e 400 provocado com **peso 301 e altura 99** em `/coach/athletes` e em `/atletas`, edição e criação.

## Estimativa

S (aprox. 1 dia). Uma função pura, uma troca no `catch` do diálogo, relançar em duas funções do hook e testes.
