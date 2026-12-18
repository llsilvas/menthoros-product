# Tasks — fix-atleta-edit-save-error

Repositório afetado: `apps/menthoros-front` (branch `fix/fix-atleta-edit-save-error`, em worktree).
Origem: HND-erro-edicao-atleta-20261218. **Implementação NÃO autorizada.** Ordem: 1 → 2 → 3 → 4 → 5.

## 1. Mensagem e `code` no diálogo (as duas telas)

- [ ] 1.1 (CA1, CA2, CA3) Teste primeiro, depois `descreverErroSalvarAtleta(error): { message; code? }` em `src/components/features/atleta/` (puro). Casos, com `ApiError` construído com `body` no formato real: 409 com `message`; 400 com `fields` (2 campos, sem repetição, ordem do corpo); 400 com `message`; 400 com `fields` vazio → texto padrão; 500 sem corpo → texto padrão; erro que não é `ApiError` → texto padrão; `body.code` string devolvido; nenhuma saída contém "Generic Error". verify: `npx vitest run <arquivo>`.
- [ ] 1.2 (CA1, CA2, CA4, CA6) `AtletaDialog` usa a função no `catch` (substitui `error.message`). Testes de componente (hoje não há caso de rejeição em `AtletaDialog.test.tsx`): `onSave` rejeita com 409/400 em edição e em criação → diálogo aberto, valores preservados, mensagem esperada; digitar apaga a mensagem; corrigir e salvar chama `onClose`; Cancelar chama `onClose` sem nova chamada de `onSave`. verify: `npm run test:run`.

## 2. Admin (`useCrud` + `AtletasList`)

- [ ] 2.1 (CA7, CA9) Teste primeiro de `useCrud` (serviço simulado): `updateAtleta` e `createAtleta` rejeitam com a **mesma instância** de `ApiError` recebida, com `loading:false` e `error:null` no estado; sucesso recarrega a lista; falha só no `loadAtletas` não rejeita e preenche `error` (comportamento atual). Depois relançar nos dois e recolocar `loading:false`. `deleteAtleta`/`loadAtletas` intocados. verify: `npm run test:run`.
- [ ] 2.2 (CA7, CA8) Teste de integração `AtletasList` + `AtletaDialog` (serviço simulado, sem busca ativa): recusa 409 (edição e criação) mantém o diálogo aberto e sem banner; recusa → corrigir → salvar fecha e a lista mostra o valor novo; recusa → cancelar fecha sem gravar; sucesso fecha. `handleSave` deve funcionar sem alteração (a rejeição já impede o `handleCloseDialog`); só ajustar se o teste mostrar o contrário. verify: `npm run test:run`.

## 3. Treinador (`CoachAthletesPage`)

- [ ] 3.1 (CA1–CA6) Teste de componente de `CoachAthletesPage` com `AtletasService` simulado: editar com 409 → diálogo aberto, valores preservados, mensagem do servidor, sem "Generic Error"; 400 com `fields` → texto padrão + mensagens; criação com 409 → mensagem do servidor, não "Atleta já existe"; sucesso fecha e recarrega o roster. Se montar a página inteira for inviável, registrar aqui o motivo e cobrir o mesmo cenário pelo E2E da 4.1. **Sem alteração em `CoachAthletesPage.tsx`** (o erro já sobe). verify: `npm run test:run`.

## 4. Fluxo crítico

- [ ] 4.1 E2E em `tests/e2e/atletas/` (estender `editar-data-nascimento.spec.ts` ou novo spec), rota `/coach/athletes`, papel TECNICO: 409 simulado na rede ao editar → diálogo aberto com a mensagem do servidor; depois corrigir e salvar fecha. verify: `npm run test:e2e` nos specs de atletas.
- [ ] 4.2 E2E do ADMIN em `/atletas`: se o helper de login do E2E suportar o papel `ADMIN`, cobrir o 409 na edição; senão registrar aqui o adiamento com motivo (CA7 fica coberta pela 2.2).

## 5. Validação final

- [ ] 5.1 `npm run lint && npm run build && npm run test:run`. Conferência manual: 409 e 400 provocados em `/coach/athletes` e em `/atletas`, edição e criação.

## Estimativa

S (aprox. 1 dia). Uma função pura, uma troca no `catch` do diálogo, relançar em duas funções do hook e testes.
