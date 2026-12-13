# Tasks: add-reopened-plan-workout-freeze

**`IMPLEMENTATION_AUTHORIZATION = GRANTED`** (fundador, 2026-12-13, no `/implement init` depois do DoR
READY da rodada 3). Deploy em produção e fechamento de gap continuam exigindo decisão separada. `fix-athlete-visibility-predicate` já está mergeada (#286).

**Divisão (2026-12-13):** push em `add-reopened-plan-push-gate`; origem de treino movido, volume e
análise em `add-reopened-plan-derived-views`. Promoção a `main` só com as três mergeadas.

TDD (teste primeiro). Um worktree por repositório.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run`

Branch: `feat/add-reopened-plan-workout-freeze` nos dois repositórios, base `origin/develop` `8135f3d`.
Worktree do backend em `.worktrees/backend-add-reopened-plan-workout-freeze` (2026-12-13); o do front
nasce no bloco 4. Fixtures sintéticas. Nada roda contra produção.

Ordem: 1 → 3.1/3.2 (consulta, independente) → 2.7 (lock, antes de ler o estado do plano na marcação)
→ 2.1–2.6 → 2.8 → 3.3–3.6 → 4.

---

## 0. Verificar as premissas antes de escrever

- [x] 0.1 Confirmar que `findVisiveisParaAtletaNoPeriodo` e `VISIVEL_AO_ATLETA` existem em `develop`.
      Se não, parar: a dependência não foi entregue. **Feito 2026-12-13** em `origin/develop` `8135f3d`:
      `PlanoSemanalRepository:26` e `TreinoPlanejadoRepository:77`; PR #286 mergeado (`c7dce3d`).
- [x] 0.2 Listar **todo** ponto de escrita em `TreinoPlanejado` alcançável pelo treinador com o plano
      em `AGUARDANDO_REVISAO` (editar, mover data, criar, excluir, lote, regeneração). Registrar no
      `design.md` (`D2`). Cada um vira um caso de teste no bloco 2. **Feito 2026-12-12:** tabela em `D2`.
- [x] 0.3 Medir o que a reabertura por prova escreve nos treinos da semana além do treino `PROVA`.
      Se alterar outros treinos, **parar e apresentar** antes do bloco 2. **Feito 2026-12-12:** nenhum vizinho (`D2`).
- [x] 0.6 (`PM-3`, `PM-4`, `PM-5`) Fechar no `design.md` as três pendências do pre-mortem antes do
      bloco 1: gate no processador de push, coordenação edição × aprovação, edição de prova. Se o
      tamanho sair de `M`, **parar e apresentar**. **Feito 2026-12-12:** `D6`–`D10`; `M` depende do split de `D10`.
- [x] 0.4 Localizar no front a tela do plano do atleta e o ponto onde o selo entra; confirmar que
      nenhum outro consumidor do DTO do plano quebra com os campos novos. **Feito 2026-12-13:** selo em
      `features/athlete/pages/AthletePlanPage.tsx`. Outros consumidores do DTO (`buildWeekOverview`,
      `WeekOverviewCard`, `PlanoSemanaPanel`, `PlanoDetalhePanel`, `PlanoPendenteItem`) não leem campos
      novos; campos aditivos não quebram.
- [x] 0.5 Questões abertas 1 e 2 do proposal respondidas pelo fundador ou mantidas na premissa, por
      escrito. **Feito 2026-12-12:** 1 selo sem conteúdo, 2 recusar exclusão, 3 destaque na fila.
- [x] 0.7 Reconferir as linhas citadas no `design.md` (medidas em `d4ae47d`) contra o HEAD de
      `develop` no init; corrigir as que mudaram. **Gate do bloco 2.** **Feito 2026-12-13** contra
      `8135f3d`: todas conferem, exceto `limparReabertura` em `PlanoReviewServiceImpl:117` (era `:116`),
      corrigida no `design.md`.
- **Validação:** resultados registrados no `proposal.md`/`design.md`; `./mvnw clean test`

## 1. Marcador (backend)

- [x] 1.1 Migration `V123__add_revisao_pendente_to_treino_planejado.sql`, aditiva:
      `revisao_pendente boolean not null default false` em `tb_treino_planejado` (design `D1`). Sem `DROP`.
- [x] 1.2 Campo em `TreinoPlanejado`.
      verify: `./mvnw clean test` aplica a `V123` no banco de teste; entidade lê e grava o campo.
- **Validação:** `./mvnw clean test` (migrations aplicam no banco de teste)

## 2. Ligar e desligar (backend)

- [x] 2.1 Testes (vermelho) em `TreinoPlanejadoServiceImplTest`: liga em cada caminho de 0.2 com plano
      reaberto; não liga em `APROVADO` (`N7d`) nem em plano nunca aprovado.
      verify: testes falham pelo motivo certo (marcador ausente), não por compilação.
- [x] 2.2 Implementar a marcação (design `D2`, com a exceção do treino vinculado de `D8`) e o contador
      `plano_treino_revisao_marcado_total` incrementado quando o marcador passa de `false` a `true`.
      verify: 2.1 verde; contador incrementa uma vez por transição.
- [x] 2.3 Teste (vermelho) em `PlanoReviewServiceImplTest`: `aprovarTransicao` limpa o marcador de
      todos os treinos do plano (`N7b`).
- [x] 2.4 Implementar a limpeza por entidade na aprovação (design `D3`, sem `update` em lote).
      verify: 2.3 verde; `@Version` de cada treino limpo incrementa.
- [x] 2.5 Teste (vermelho) e implementar a recusa de exclusão em plano reaberto (`D9`, `N7f`).
      verify: 422 em plano reaberto; plano `AGUARDANDO_REVISAO` nunca aprovado continua excluindo.
- [x] 2.6 Teste (vermelho): `atualizarTreinoVinculado` e `editarTreino` em treino vinculado não ligam o
      marcador; `PROVA` sem vínculo e vinculado convertido em outro tipo ligam (`D8`, `N7i`, `N7i'`, `N7i''`).
      verify: verde depois de 2.2, sem código novo além da regra do `D8`.
- [x] 2.7 Lock pessimista do plano (`findByIdAndTenantIdForUpdate`) em editar, adicionar, excluir,
      aprovar e na reabertura por prova (`D7`); IT concorrente edição × aprovação nas duas ordens (`N7h`).
      verify: IT com duas threads e banco real; nenhum treino com marcador em plano `APROVADO`.
- [x] 2.8 Troca de data da prova trava as duas semanas no início, em ordem crescente de
      `semanaInicio` (`D7`). verify: teste em `ProvaServiceImplTest` afirmando a ordem dos locks.
- **Validação:** `./mvnw clean test`

## 3. Predicado por treino e plano do atleta (backend)

- [x] 3.1 Estender `TreinoPlanejadoVisibilidadeAtletaTest` (vermelho): `N6`, `N7`, `N7e`.
      verify: falha pelo treino marcado ainda devolvido.
- [x] 3.2 Constante `TREINO_VISIVEL_AO_ATLETA` em `findVisiveisParaAtletaNoPeriodo`,
      `existsVisivelParaAtleta` e `findFirstForManualMatch`; estender `VisibilidadeAtletaPredicadoUnicoTest`
      (design `D4`, `N7j`).
      verify: 3.1 verde; `VisibilidadeAtletaPredicadoUnicoTest` exige as duas constantes.
- [x] 3.3 Teste (vermelho) em `PlanoServiceImplTest`: `emRevisao`, `diasEmRevisao` e omissão para
      `ATLETA`; `TECNICO` vê tudo.
- [x] 3.4 Campos no DTO e omissão em `buscarPlanoPorAtleta` (design `D5`).
      verify: 3.3 verde; OpenAPI exposto com `emRevisao` e `diasEmRevisao`.
- [x] 3.5 IT de comportamento do `N7j`: `marcar-perdido` por ID sobre treino em revisão responde 404
      igual ao de ID inexistente; registro manual da mesma data e tipo não vincula.
- [x] 3.6 IT do ciclo completo: aprovar → reabrir → editar treino de hoje → `N7`, `N7a` → aprovar →
      `N7b`.
- **Validação:** `./mvnw clean verify`

## 4. Selo no plano do atleta (frontend)

- [x] 4.1 Regenerar o cliente OpenAPI com os campos novos.
- [x] 4.2 Teste do componente do plano do atleta: selo no plano com `emRevisao`; selo no dia para cada
      data de `diasEmRevisao`.
- [x] 4.3 Implementar o selo com o texto aprovado (questão aberta 4).
- **Validação:** `npm run lint && npm run build && npm run test:run`

## Validação pós-deploy

**Estado:** VALIDATION_PENDING

Engenharia concluída · validação pendente. PRs mergeados em `develop` em 2026-12-13: backend #290
(`18a7ea65`) e front #250 (`8a5d89f6`). O deploy no ambiente de testes ainda não foi observado. A V1
espera autorização do fundador. A V2 conta 30 dias a partir da promoção `develop → main`, que espera
`add-reopened-plan-push-gate` e `add-reopened-plan-derived-views` entrarem em `develop`.

Depende de autorização específica do fundador. Nenhum gap se encerra com o merge.

- [ ] V1 — Critério `A5` (`N7`, `N7b`) · Ambiente: testes do Railway (`develop`) · Componentes:
      `menthoros-backend` e `menthoros-front`. Com atleta e plano **sintéticos**: aprovar, cadastrar
      prova na semana (reabre), editar o treino de hoje como treinador. Como atleta: plano com selo,
      dia em revisão sem conteúdo, treino do dia vazio. Aprovar: o treino editado aparece.
- [ ] V2 — Métrica · Ambiente: produção · Componente: coletor de métricas do backend. Depois de 30
      dias de uso, ler o contador `plano_treino_revisao_marcado_total` (`D2`): transições de treino para
      revisão, não treinos distintos. O contador zera a cada restart; registrar o período coberto pelo
      coletor. Métrica exploratória, sem limiar de aprovação: registrar o número, mesmo se zero.
