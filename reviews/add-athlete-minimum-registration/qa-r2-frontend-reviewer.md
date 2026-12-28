---
seq: 29
change: add-athlete-minimum-registration
gate: qa
kind: review
round: 2
reviewer: frontend-reviewer
verdict: não informado
commit: ceb799ab6c0e1e728aba2ceb7264ad998ad72999
date: 2026-12-28
---
**QA rodada 2, commit `ceb799a`: sem achados Críticos nem Importantes.** Não encontrei regressão de criação nem de edição, nem problema de segurança novo. Revisão só por leitura; não rodei build, testes nem E2E.

Os caminhos abaixo são relativos a `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/front-add-athlete-minimum-registration`.

**Conferido**
- **Desmarcar lesão ativa:** vai `{ nome, temLesao: false }`, sem descrição, mesmo que o texto tenha sido editado antes. `toPayload` omite o campo (`src/components/features/atleta/AtletaDialog.tsx:93`) e `toAlteracoes` só itera o payload (`:112-115`).
- **Marcar lesão que já tinha descrição gravada:** a descrição continua indo (`:116`).
- **Limpar campo na edição:** texto só com espaços agora conta como apagado (`:158`). Em `objetivo`, por exemplo, mostra "Objetivo é obrigatório", em vez de enviar `'   '` como antes.
- **Limpar e-mail na edição:** continua enviando `email: ''`.
- **Teste novo** (`AtletaDialog.test.tsx:121-138`): não passaria sem a correção. Sem o ajuste em `vazio`, `objetivo: '   '` iria no payload. Sem o ajuste da lesão, `descricaoLesao: 'joelho'` iria. O `toStrictEqual` pega os dois.
- **Tipos:** `email` obrigatório e `nivelExperiencia` opcional só mudaram em `CreateAtleta`; `Atleta.email` segue opcional. Não vi chamador quebrado por essa mudança.
- **Comentário do `OnboardingService`:** bate com os `@PreAuthorize` do `OnboardingController` no worktree do backend desta change (POST só `ATLETA`; GET `ATLETA`, `TECNICO` e `ADMIN`).

**Menor**
1. `src/components/features/atleta/AtletaDialog.test.tsx`: falta teste de edição que substitua um campo preenchido (ex.: Objetivo) por `'   '` e espere o bloqueio sem chamar `onSave`. É o efeito novo de `vazio` sobre `apagou`; o teste novo cobre só criação.
2. `AtletaDialog.tsx:116`: nos testes que listei não vi nenhum que marque a lesão na edição de um atleta com `descricaoLesao` já gravada e `temLesao: false`. Se essa linha sumir, a descrição deixa de ir. A lacuna é anterior ao commit.
3. `AtletaDialog.tsx:116`: `atual.temLesao &&` é redundante, porque `alterado.temLesao` verdadeiro só vem de `atual`. `if (alterado.temLesao)` basta.
4. `src/api/services/OnboardingService.ts:37`: o `@throws 403` ainda diz só "atleta tentando editar onboarding de outro". Pelo novo comentário da classe, `TECNICO`/`ADMIN` também recebem 403 na escrita.
