# Tasks: add-reopened-plan-derived-views

**`IMPLEMENTATION_AUTHORIZATION = GRANTED` (2026-12-15).** A mãe (`add-reopened-plan-workout-freeze`)
e a `add-reopened-plan-push-gate` estão mergeadas em `develop`.

TDD (teste primeiro). Um worktree por repositório.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run`

Branch: `feat/add-reopened-plan-derived-views` nos dois repositórios. Fixtures sintéticas. Nada roda
contra produção.

---

## 0. Verificar as premissas

- [x] 0.1 Confirmar em `develop` o marcador `revisaoPendente`, a limpeza na aprovação e os campos
      `emRevisao`/`diasEmRevisao` (mãe mergeada). Se não, parar.
- [x] 0.2 Reconferir as linhas citadas no `design.md` e o número da migration (próxima livre depois
      da `V123` da mãe) contra o HEAD de `develop`.
      Conferido em 2026-12-15 (`e98328e`): `V123` é a última, `V124` livre; `marcarRevisaoSePlanoReaberto`
      `:245`, `ajustarVolumePlano` `:253`, chamadas `:183-184`, `ProvaNoPlanoService` (em `services/plano/`)
      `removeIf :179`, total `:190,250,308`, `reabrirRevisao :193`, `PlanoReviewServiceImpl.publicarTreinosEmRevisao :380`.
- [x] 0.3 Questão aberta 1 do proposal respondida em 2026-12-15: a narrativa **não** é regenerada na aprovação.
- [x] 0.4 Rejeição conferida em 2026-12-15: `REJEITADO` é terminal e o atleta não o visualiza
      (`PlanoReviewServiceImpl.validarTransicao`, `PlanoReviewStatus`). Nada a limpar na rejeição.

- [x] 0.5 Decidido pelo fundador em 2026-12-15: o alvo acompanha o treino `PROVA`, como na geração
      (`PlanGenerationPersister:502-505`). Implementação (`D2`, task 3.4): o fluxo da prova grava
      `volumeAlvoKm = volumePlanejadoKm` depois de recalcular o planejado, e o alvo exibido ao atleta em
      revisão é o planejado derivado; não há delta próprio do alvo.

## 1. Schema (backend)

- [x] 1.1 Migration `V124__add_derived_review_fields.sql`, aditiva e sem backfill:
      `data_origem_revisao date null` e `distancia_aprovada_km numeric(10,3) null` em
      `tb_treino_planejado`; `dias_origem_revisao varchar(100) null` em `tb_plano_semanal`. Sem `DROP`.
- [x] 1.2 Campos em `TreinoPlanejado` e `PlanoSemanal`.
- [x] 1.3 Teste de migration (banco real): colunas criadas, linhas existentes intactas.
- **Validação:** `./mvnw clean test`

## 2. Captura e origem do treino movido (backend)

- [x] 2.1 Extrair a distância efetiva de `ProvaNoPlanoService.distanciaTreinoPlanejado` para um ponto
      compartilhado e passá-la a `ajustarVolumePlano` em `adicionarTreino`, `editarTreino` (inclusive a
      decisão de a distância ter mudado) e `excluirTreino`, com teste de treino com distância só nas
      etapas: adicionar→consultar→editar→aprovar com recarga do banco (`D1`, `D2`).
- [x] 2.2 Teste (vermelho) e `capturarAprovado` em `editarTreino`, antes de `moverTreinoParaData` e do
      patch: sempre que o plano está reaberto e o marcador está desligado, inclusive treino vinculado à
      prova; recaptura enquanto desligado, congelada depois; treino criado na reabertura não é capturado
      (`D1`, `N7c'`, `N7c3`).
- [x] 2.3 Teste (vermelho) e entrada da origem em `dias_origem_revisao` quando o marcador liga;
      `diasEmRevisao` com a união de `dataTreino` dos omitidos e a lista, em `semTreinosEmRevisao` (`D1`).
- [x] 2.4 Teste de integração (vermelho, banco real com `flush`/`clear`): A→B + prova em B, prova
      cancelada ou movida: o selo de A permanece (`D1`, `N7c''`).
- [x] 2.5 Aprovação zera captura de todos os treinos (`publicarTreinosEmRevisao` passa a percorrer todos,
      sem o filtro por marcador), lista de origens; aprovação→reabertura→nova edição
      captura de novo (`D1`, `D2`).

## 3. Volume aprovado (backend)

- [x] 3.1 Teste (vermelho) e cálculo do volume planejado do atleta em revisão: atual menos o desvio dos
      treinos em revisão, com clamp em zero; casos `N7m`, `N7m'` (plano `APROVADO` editado e reaberto) e
      `N7m''` (edição oculta + prova no lugar) (`D2`).
- [x] 3.2 Teste (vermelho) e `ajustarVolumePlano` recebendo a variação líquida em uma chamada só, com
      clamp único (`editarTreino` deixa de chamar duas vezes); sequência planejado 5, edição 20 → 10 dá zero
      (`D2`).
- [x] 3.3 Teste (vermelho) e troca dos dois volumes para `ATLETA` em revisão em `buscarPlanoPorAtleta`,
      com `@org.springframework.transaction.annotation.Transactional(readOnly = true, isolation =
      REPEATABLE_READ)` no próprio `buscarPlanoPorAtleta` (o import da classe é
      `jakarta.transaction.Transactional`, sem esses atributos; usar o nome qualificado, como em `:493`,
      sem tocar nos outros métodos) e conferir que o mapper não escreve, nos dois ramos (`ATLETA` e `TECNICO`), conferindo que nenhum chamador o
      envolve em outra transação (o isolamento seria ignorado); `TECNICO` vê os atuais; teste de
      integração com duas transações (`D2`, `N7m`).
- [x] 3.4 Teste (vermelho) e `volumeAlvoKm = volumePlanejadoKm` nos três pontos de `ProvaNoPlanoService`
      (`:190,250,308`), logo depois de recalcular o planejado; plano antigo com alvo diferente do planejado:
      o atleta em revisão vê o planejado derivado e a primeira escrita corrige o alvo; sequência planejado
      10 → edição oculta 20 → prova de 5 no lugar → aprovação: planejado e alvo 5 (`D2`, `N7m'`, `N7m3`).
- **Validação:** `./mvnw clean test`

## 4. Análise do realizado (backend)

- [x] 4.1 Teste (vermelho) em `AtletaWorkoutAnalysisServiceImplTest` e omissão da comparação e do
      veredito com `prescricaoEmRevisao` no DTO (`D3`, `N7l`).
- [x] 4.2 Teste (vermelho) em `WorkoutAnalysisPromptDataBuilderTest` e omissão do bloco `planned` em
      revisão (`D3`, `N7l'`). Leitor transacional separado (`REQUIRES_NEW`, `readOnly`, `REPEATABLE_READ`,
      outro bean) que recebe o id e devolve os dados do bloco `planned` materializados; `build` recebe o
      resultado; o listener e o endpoint não mudam de transação. Teste de integração com duas transações.
- **Validação:** `./mvnw clean verify`

## 5. Aviso na análise e selo (frontend)

- [x] 5.1 Portar `prescricaoEmRevisao` ao tipo manual (o cliente de `src/api` é curado à mão; a regeneração crua foi descartada, ver `CLAUDE.md` do front) e acrescentar o campo ao tipo manual
      `AthleteWorkoutAnalysis`, com a propagação em `buildWorkoutAnalysisView` (teste do adapter).
- [x] 5.2 Teste (vermelho) e aviso em `WorkoutAnalysisCard` quando `prescricaoEmRevisao`: sem bloco de
      comparação, com o aviso de prescrição em revisão (`D3`, `N7l`). Texto pelo skill de copy, junto
      do selo da mãe.
- [x] 5.3 Teste (vermelho) e selo de revisão também no dia com outro treino visível (`WeekAgendaRow`),
      para origem e destino (`D1`, `D1-sel`).
- [x] 5.4 E2E (Playwright): análise `PENDING` e `COMPLETED` de treino em revisão com aviso e sem
      comparação, e a comparação de volta após a aprovação (`D3`, `N7l`).
- **Validação:** `npm run lint && npm run build && npm run test:run && npm run test:e2e`

## Validação pós-deploy

**Estado:** VALIDATION_PENDING

Engenharia concluída em 2026-12-15: backend #292 (`20fa9c7f`) e front #251 (`9e076065`) mergeados em `develop`. Deploy em testes (Railway, ambiente `develop`) observado em 2026-12-15: backend `20fa9c7f` (SUCCESS, depois `SLEEPING` por ociosidade) e front `9e076065` (idem), os commits de merge dos PRs. A V1 ainda não foi executada; o primeiro acesso acorda os serviços. Produção (`main`) segue em `421da059`/`3df23bdf`, sem esta change.

Depende de autorização específica do fundador. Nenhum gap se encerra com o merge.

- [ ] V1 — Critérios `N7c'`, `N7m`, `N7l` · Ambiente: testes do Railway (`develop`) · Componentes:
      `menthoros-backend` e `menthoros-front`. Com atleta e plano sintéticos: aprovar, reabrir por prova,
      mover um treino e mudar a distância de outro. Como atleta: selo na origem e no destino, volume
      igual ao aprovado, análise de treino vinculado sem comparação e com aviso. Aprovar: volume e
      comparação novos.
