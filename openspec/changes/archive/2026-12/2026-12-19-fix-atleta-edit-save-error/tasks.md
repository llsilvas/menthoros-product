# Tasks — fix-atleta-edit-save-error

Repositório afetado: `apps/menthoros-front` (branch `fix/fix-atleta-edit-save-error`, em worktree).
Origem: HND-erro-edicao-atleta-20261218. **Implementação autorizada em 2026-12-19.** Ordem: 1 → 2 → 3 → 4 → 5.
Em toda task de teste, o teste vem primeiro e **tem de falhar na base** pela asserção do defeito (linha `falha na base:`). Exceção declarada: a 1.1 só prova o contrato da função (na base o arquivo não compila); o defeito é provado em 1.2 e 3.1. Também o arquivo do `code` (3.2) falha na base por import ausente (`vi.mock` do módulo novo). "Base" = `develop` do front (`9e07606`, conferido no `init` de 2026-12-19) **sem** as tasks anteriores; seguindo a ordem 1→2→3, parte dos testes posteriores já passa com as correções anteriores, e casos de preservação (diálogo aberto com valores, cancelar) podem passar na base por já serem o comportamento atual do treinador.

**Encerramento (2026-12-19):** front PR #252 mergeado em `develop` (`9bd91eb`). 11/11 tasks; sem validação pós-deploy. `/qa` pós-merge aprovado: lint, build e 3346 testes verdes; revisores e Codex sem Critical nem Important.
**Adiado:** CA2 e a parte de `fields` de CA6 e CA7, que dependem de uma change própria de backend (o 400 de `@Valid` chega sem `fields`), **ainda não criada**. Ver "Ressalva" no `proposal.md`.

Dependências: 1.1 → 1.2 → {3.1, 3.2, 4.1}; 1.2 + 2.1 → {2.2, 2.3, 4.2}; tudo → 5.1 → 5.2. O CA3 se lê com a precedência do CA10: em 5xx o `code` fica acessível, mas o texto é o padrão.
Execução: lint, build e Vitest podem rodar em paralelo. O E2E **não** roda junto com o build no mesmo worktree: o `webServer` do `playwright.config.ts` também gera `dist`.

## 1. Mensagem e `code` no diálogo (as duas telas)

- [x] 1.1 (CA1, CA2, CA3, CA10) `describeAthleteSaveError(error): { message; code? }` em **arquivo próprio** `src/components/features/atleta/describeAthleteSaveError.ts` (puro; módulo separado do componente para o `vi.mock` da 3.2 interceptar a chamada). Casos de **regressão** (passam já com a função nova; o defeito é provado em 1.2 e 3.1), com `ApiError` construído com `body` no formato real: 409 com `message`; 400 com `fields` (2 campos, na ordem do corpo; **dois campos com a mesma mensagem → uma só ocorrência**); 400 com `message` e `fields` juntos → a `message`; `message` vazia ou só espaços → trata como ausente (cai em `fields`, senão no texto padrão); 4xx com `body` `null`, `undefined` ou string (HTML de proxy) → texto padrão, sem lançar; 400 com `fields` vazio → texto padrão; **500 sem corpo → texto padrão; 500 com `message` → texto padrão, não a `message` (regra do 5xx)**; 503 com `message` → texto padrão; erro que não é `ApiError` → texto padrão; `body.code` string devolvido também no 5xx; **`body.code` não string → `code` ausente; `fields` com valor não string ou vazio → valor ignorado (nunca "undefined" no texto), e sem nenhum valor útil → texto padrão**; nenhuma saída gerada sem `body.message` contém "Generic Error" (a `message` do servidor é exibida como veio). verify: `npx vitest run src/components/features/atleta/describeAthleteSaveError.test.ts`. falha na base: o arquivo de teste não compila (a função não existe); por isso esta task só prova o contrato da função, e a asserção do defeito ("Generic Error" exibido) está em 1.2 e 3.1.
- [x] 1.2 (CA1, CA2, CA4, CA6, CA10) `AtletaDialog` usa a função no `catch` (substitui `error.message`, `AtletaDialog.tsx:154`). Testes de componente (hoje não há caso de rejeição em `AtletaDialog.test.tsx`). Nas fixtures, o 3º argumento do `ApiError` (`message`) é o **texto técnico da base** ("Generic Error…"/"Atleta já existe"/"Dados inválidos"), nunca o texto esperado do servidor, para o teste não dar falso verde: `onSave` rejeita com 409/400/500-com-message em edição e em criação → diálogo aberto, valores preservados, mensagem esperada; digitar apaga a mensagem; corrigir e salvar chama `onClose`; Cancelar chama `onClose` sem nova chamada de `onSave`. verify: `npx vitest run src/components/features/atleta`. falha na base: o diálogo exibe `error.message` cru.

## 2. Admin (`useCrud` + `AtletasList`)

- [x] 2.1 (CA7, CA9) **Inclui a alteração de produção em `useCrud.updateAtleta` e `createAtleta`** (relançar o erro original, `loading:false`, sem preencher o banner). Teste de `useCrud` (arquivo novo `src/hooks/features/useCrud.test.ts`, serviço simulado): `updateAtleta` e `createAtleta` rejeitam com a **mesma instância** de `ApiError` recebida, com `loading:false` e `error:null` no estado; sucesso recarrega a lista; falha só no `loadAtletas` não rejeita e preenche `error` (comportamento atual). `deleteAtleta`/`loadAtletas` intocados. verify: `npx vitest run src/hooks/features/useCrud.test.ts`. falha na base: o hook resolve a promessa e guarda a mensagem em `error` (`src/hooks/features/useCrud.ts:85-91`, `:61-67`).
- [x] 2.2 (CA7, CA8, CA9, CA10) Teste de integração `AtletasList` + `AtletaDialog` (arquivo novo `src/pages/atletas/AtletasList.test.tsx`; `AtletaDialog` real, demais diálogos com stub; serviço simulado, sem busca ativa): recusa 409 (edição e criação), **400 com `fields` e 400 com `message`** e 500-com-message mantêm o diálogo aberto e sem banner; recusa → corrigir → salvar fecha e a lista mostra o valor novo; recusa → cancelar fecha sem gravar; sucesso fecha; **gravação com sucesso e falha só na recarga da lista → diálogo fechado e banner visível com o erro de carregamento (CA9)**. `handleSave` deve funcionar sem alteração (a rejeição já impede o `handleCloseDialog`); só ajustar se o teste mostrar o contrário. verify: `npx vitest run src/pages/atletas`. falha na base: o diálogo fecha após a recusa (`AtletasList.tsx:146-153`).

- [x] 2.3 (CA7) Falha do `GET` que antecede o `PUT` em `useCrud.updateAtleta` (serviço simulado: `buscarAtletaPorId` rejeita; `PUT` não é chamado): o hook rejeita com o mesmo erro, `loading:false`, sem banner; em `AtletasList` o diálogo permanece aberto com os valores e a mensagem pelas regras de CA1/CA2. verify: `npx vitest run src/hooks/features/useCrud.test.ts src/pages/atletas`. falha na base: o hook engole o erro e o diálogo fecha (`useCrud.ts:85-91`).

## 3. Treinador (`CoachAthletesPage`)

- [x] 3.1 (CA1, CA2, CA4, CA5, CA6, CA10) Casos do defeito em **arquivo novo** `src/features/coach/pages/CoachAthletesPage.saveError.test.tsx`, **com o `AtletaDialog` real** (o `CoachAthletesPage.test.tsx` mocka o diálogo em `:60`: **não mockar `AtletaDialog`**; copiar dele os stubs de `DataGrid` (`:25`), `useCoachRoster`, `useOutletContext` e dos demais diálogos) e `AtletasService` simulado. O 3º argumento do `ApiError` é técnico, como na 1.2. Casos:
      - edição: 409 → diálogo aberto, valores preservados, mensagem do servidor, sem "Generic Error"; 400 com `fields` (peso 301, altura 99) → `Revise os dados informados: …`; 400 com `message` → a `message`; 500 com `message` → texto padrão;
      - criação: 409 → mensagem do servidor, não "Atleta já existe"; 400 com `fields`;
      - recusa → corrigir → salvar fecha; recusa → cancelar fecha sem nova gravação;
      - sucesso fecha, e o stub do roster devolve a linha atualizada **somente** na chamada de `fetchRoster` posterior ao salvamento: o teste verifica que essa chamada ocorreu e que o grid mostra o valor novo (renderizar de novo ao fechar o diálogo não prova a recarga).
      **Sem alteração em `CoachAthletesPage.tsx`** (o erro já sobe). verify: `npx vitest run src/features/coach/pages/CoachAthletesPage.saveError.test.tsx`. falha na base: o 409 exibe "Generic Error: status: 409…" e a criação exibe "Atleta já existe".
- [x] 3.2 (CA3) Caso do `code` em **arquivo novo separado** `src/features/coach/pages/CoachAthletesPage.saveErrorCode.test.tsx` (o `vi.mock` do módulo novo quebraria o da 3.1 no import na base), também com o `AtletaDialog` real: 409 com `body.code` → `describeAthleteSaveError` (embrulhado em `vi.fn` por `vi.mock` com `importOriginal`) recebe a mesma instância do `ApiError` e devolve o `code`. verify: `npx vitest run src/features/coach/pages/CoachAthletesPage.saveErrorCode.test.tsx`. falha na base: import ausente (exceção do cabeçalho).

## 4. Fluxo crítico (os dois obrigatórios)

- [x] 4.1 E2E em `tests/e2e/atletas/` (estender `editar-data-nascimento.spec.ts` ou novo spec), rota `/coach/athletes`, papel TECNICO: 409 simulado na rede com `page.route` sobre as chamadas de atletas, no padrão de `editar-data-nascimento.spec.ts` e com lista de fixture mínima ao editar → diálogo aberto com a mensagem do servidor; depois corrigir e salvar fecha. verify: `npm run test:e2e` nos specs de atletas. falha na base: o diálogo mostra "Generic Error".
- [x] 4.2 E2E do ADMIN em `/#/atletas` com `autenticarComPkce` e papel `ADMIN` (`tests/fixtures/pkceAuth.ts:62`, padrão `ADMIN`): 409 simulado na rede com `page.route`, no padrão de `lista.spec.ts` e com lista de fixture mínima ao editar → diálogo permanece aberto com a mensagem do servidor. Obrigatório (sem cláusula de adiamento). verify: `npm run test:e2e` nos specs de atletas. falha na base: o diálogo fecha sem mensagem.

## 5. Validação final

- [x] 5.1 `npm run lint && npm run build && npm run test:run`. Conferência manual: 409 provocado (dois atletas de teste com o mesmo e-mail; `unique` em `Atleta.java:46`) e 400 provocado com **peso 301 e altura 99** em `/coach/athletes` e em `/atletas`, edição e criação.
      Registro 2026-12-19: lint, build, `test:run` (3346) e `test:e2e` (215) verdes; vermelho na base comprovado antes da correção (25 unitários e os 2 E2E novos). Conferência com backend real (jar de 2026-12-15, banco descartável, emissor de token de teste), navegador, nas duas telas, edição e criação:
      - **409 (e-mail de outro atleta): OK** nos 4 casos. Mensagem do servidor, valores preservados, sem banner; corrigir e salvar fecha (edição), cancelar fecha.
      - **400 (peso 301, altura 99): CA2 NÃO atendido** nos 4 casos. O corpo real é `ProblemDetail` (`{"type","title","status","detail":"Invalid request content.",...}`), **sem `fields`**, e a tela mostra o texto padrão. Causa: `spring.mvc.problemdetails.enabled: true` (`application.yml:19`) põe o handler do Spring à frente do `GlobalExceptionHandler`, que não tem `@Order`; já anotado em `OnboardingControllerTest.java:64`. A conferência 3 do `proposal.md` leu o handler, não a resposta. **Decisão do fundador (2026-12-19): fechar a task com a ressalva registrada no `proposal.md`; CA2 fica dependente de uma change de backend.**

- [x] 5.2 Antes do PR, alinhar a redação do `proposal.md`, sem mudar comportamento: CA3 remete à precedência do 5xx; a lista de tasks com `falha na base:` fica completa; "passam na base" vira "passam após implementar a função". verify: `grep -n "passam na base" proposal.md` não devolve nada, e CA3 cita CA10.

## Destino dos Minor dos pareceres de `3e60fef6` (rodada 6, READY nos dois)

| Minor | Destino |
|---|---|
| Codex 1 (CA3 × 5xx) | cabeçalho + 5.2 |
| Codex 2 (CA9 sem integração) | 2.2 |
| Codex 3, spec-reviewer 2 (redação histórica) | 5.2 |
| spec-reviewer 1 (3.1 grande) | dividida em 3.1 e 3.2 |
| spec-reviewer 3 (entradas da 1.1) | 1.1 |
| spec-reviewer 6 (E2E não conferido) | conferido no `init`: os dois specs usam `page.route`, e `autenticarComPkce` usa `ADMIN` por padrão |
| Ambos: 4.3 de `add-injury-clearance-flow` | resolvido naquela change (4.3c aponta para `CoachAthletesPage` + `AtletaDialog`) |
| Codex 5, 6, 7; spec-reviewer 5, 7, 8 | já aceitos no `proposal.md` (OQ7 e tabelas de destino) |

## Estimativa

S (aprox. 1 dia). Uma função pura, uma troca no `catch` do diálogo, relançar em duas funções do hook e testes.
