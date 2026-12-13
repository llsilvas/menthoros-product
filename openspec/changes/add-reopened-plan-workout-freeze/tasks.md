# Tasks: add-reopened-plan-workout-freeze

**`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.** Estas tasks só entram em execução com autorização
separada do fundador (handoff `HND-INI-04-20261210` §5.3) **e** depois de
`fix-athlete-visibility-predicate` mergeada em `develop`.

TDD (teste primeiro). Um worktree por repositório.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run`

Branch: `feat/add-reopened-plan-workout-freeze` nos dois repositórios. Fixtures sintéticas. Nada roda
contra produção.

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
      novos; campos aditivos não quebram. `buildWeekOverview` lê `volumePlanejadoKm` e recebe o volume
      aprovado sem mudança (`D5b`). Análise: `WorkoutAnalysisCard` + `buildWorkoutAnalysisView`.
- [x] 0.5 Questões abertas 1 e 2 do proposal respondidas pelo fundador ou mantidas na premissa, por
      escrito. **Feito 2026-12-12:** 1 selo sem conteúdo, 2 recusar exclusão, 3 destaque na fila.
- **Validação:** resultados registrados no `proposal.md`/`design.md`; `./mvnw clean test`

## 1. Marcador (backend)

- [ ] 1.1 Migration `V123__add_revisao_pendente_to_treino_planejado.sql`, aditiva:
      `revisao_pendente boolean not null default false` e `data_origem_revisao date null` em
      `tb_treino_planejado`; `volume_aprovado_km` em `tb_plano_semanal`, com backfill
      `= volume_planejado_km` para plano `APROVADO` (design `D1`, `D5`, `D5b`). Sem `DROP`.
- [ ] 1.2 Campos em `TreinoPlanejado` e `PlanoSemanal`.
- **Validação:** `./mvnw clean test` (migrations aplicam no banco de teste)

## 2. Ligar e desligar (backend)

- [ ] 2.1 Testes (vermelho) em `TreinoPlanejadoServiceImplTest`: liga em cada caminho de 0.2 com plano
      reaberto; não liga em `APROVADO` (`N7d`) nem em plano nunca aprovado.
- [ ] 2.2 Implementar a marcação (design `D2`), com o contador `plano_treino_revisao_marcado_total`
      incrementado quando o marcador passa de `false` a `true`.
- [ ] 2.3 Teste (vermelho) em `PlanoReviewServiceImplTest`: aprovação limpa o marcador nos dois
      caminhos (`N7b`).
- [ ] 2.4 Implementar a limpeza por entidade na aprovação (design `D3`, sem `update` em lote),
      zerando `data_origem_revisao` e gravando `volumeAprovadoKm`.
- [ ] 2.5 Teste (vermelho) e recusa de exclusão em plano reaberto (`D9`, `N7f`).
- [ ] 2.6 Teste (vermelho): `atualizarTreinoVinculado` não liga o marcador, e `editarTreino` em treino
      `PROVA` de plano reaberto também não (`D8`, `N7i`, `N7i'`).
- [ ] 2.7 Lock pessimista do plano (`findByIdAndTenantIdForUpdate`) em editar, adicionar, excluir,
      aprovar e na reabertura por prova (`D7`); IT concorrente edição × aprovação nas duas ordens (`N7h`).
- [ ] 2.8 Troca de data da prova trava as duas semanas no início, em ordem crescente de
      `semanaInicio` (`D7`). verify: teste em `ProvaServiceImplTest` afirmando a ordem dos locks.
- [ ] 2.9 Teste (vermelho) e gravação de `data_origem_revisao` em `moverTreinoParaData` só quando
      nula, em plano reaberto (`D5`, `N7c'`).
- **Validação:** `./mvnw clean test`

## 3. Predicado por treino e plano do atleta (backend)

- [ ] 3.1 Estender `TreinoPlanejadoVisibilidadeAtletaTest` (vermelho): `N6`, `N7`, `N7e`.
- [ ] 3.2 Constante `TREINO_VISIVEL_AO_ATLETA` em `findVisiveisParaAtletaNoPeriodo`,
      `existsVisivelParaAtleta` e `findFirstForManualMatch`; estender `VisibilidadeAtletaPredicadoUnicoTest`
      (design `D4`, `N7j`).
- [ ] 3.3 Teste (vermelho) em `PlanoServiceImplTest`: `emRevisao`, `diasEmRevisao` (com a origem de
      treino movido) e omissão para `ATLETA`; volume aprovado em revisão; `TECNICO` vê tudo.
- [ ] 3.4 Campos no DTO e omissão em `buscarPlanoPorAtleta` (design `D5`): `diasEmRevisao` com
      destino e origem; `volumePlanejadoKm = volumeAprovadoKm` para `ATLETA` em revisão (`D5b`, `N7m`).
- [ ] 3.5 Teste (vermelho) em `AtletaWorkoutAnalysisServiceImplTest` e omissão da comparação com
      `prescricaoEmRevisao` no DTO quando o planejado está em revisão (`D8b`, `N7l`).
      verify: teste verde; comparação inalterada sem marcador.
- [ ] 3.6 IT do ciclo completo: aprovar → reabrir → editar treino de hoje → `N7`, `N7a` → aprovar →
      `N7b`.
- **Validação:** `./mvnw clean verify`

## 3b. Push respeita o marcador (backend)

- [ ] 3b.1 Testes (vermelho) em `IntervalsIcuPushProcessorTest` e `IntervalsIcuPushListenerTest`:
      `EM_REVISAO` sem mutação, `externalId` mantido no conjunto, sem órfão (`D6`, `N7g`).
- [ ] 3b.2 Resultado `EM_REVISAO` em `claimNaTx`; filtro `revisaoPendente = false` em
      `findAllAguardandoRetryIntervalsIcu`.
- [ ] 3b.3 Teste (vermelho) em `IntervalsIcuPushProcessorTest`: escrita no treino entre o claim e a
      marcação, push com sucesso → `AGUARDANDO_RETRY` com `externalId` gravado; sem escrita →
      `SINCRONIZADO` (`D6b`, `N7k`).
- [ ] 3b.4 Versão do claim no `ClaimResultado`; comparação em `marcarNaTx` com
      `reiniciarSincronizacao` quando diverge (`D6b`).
      verify: 3b.3 verde e `IntervalsIcuPushListenerTest` sem regressão.
- **Validação:** `./mvnw clean verify`

## 4. Selo no plano do atleta (frontend)

- [ ] 4.1 Regenerar o cliente OpenAPI com os campos novos.
- [ ] 4.2 Teste do componente do plano do atleta: selo no plano com `emRevisao`; selo no dia para cada
      data de `diasEmRevisao`.
- [ ] 4.3 Implementar o selo com o texto aprovado (questão aberta 4).
- [ ] 4.4 Teste (vermelho) e aviso em `WorkoutAnalysisCard` quando `prescricaoEmRevisao`: sem bloco de
      comparação, com o aviso de prescrição em revisão (`D8b`, `N7l`). Texto pelo mesmo skill de copy do selo.
- **Validação:** `npm run lint && npm run build && npm run test:run`

## Validação pós-deploy

Depende de autorização específica do fundador. Nenhum gap se encerra com o merge.

- [ ] V1 — Critério `A5` (`N7`, `N7b`) · Ambiente: testes do Railway (`develop`) · Componentes:
      `menthoros-backend` e `menthoros-front`. Com atleta e plano **sintéticos**: aprovar, cadastrar
      prova na semana (reabre), editar o treino de hoje como treinador. Como atleta: plano com selo,
      dia em revisão sem conteúdo, treino do dia vazio. Aprovar: o treino editado aparece.
- [ ] V2 — Métrica · Ambiente: produção · Componente: banco. Depois de 30 dias de uso, contar planos
      com reabertura e treinos marcados, pelo contador `plano_treino_revisao_marcado_total` (`D2`) — o
      banco não guarda o histórico: a aprovação zera `revisao_pendente` e `motivo_reabertura`.
      Métrica exploratória, sem limiar de aprovação: registrar o número, mesmo se zero — o ramo nunca foi
      exercitado.
