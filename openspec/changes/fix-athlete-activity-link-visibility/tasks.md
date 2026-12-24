# Tasks: fix-athlete-activity-link-visibility

**DoR READY em 2026-12-24** sobre `08d2c55f` (spec-reviewer; Codex dispensado pelo fundador para as
re-passadas). Init em 2026-12-24: branch `fix/fix-athlete-activity-link-visibility` em backend
(`47c5bce`) e front (`e104b11`). Q1–Q12 decididas. O gap não fecha no merge.

**Ordem de execução:** 1.x (RED backend; os IT de 1.6–1.8, 1.11, 1.15, 1.16 num único
`TreinoPlanejadoVinculoAtletaIT`) → 2.1 (contrato) → 2.2 e 2.5 (consultas (a)/(b) e regra D7) → 2.4 →
2.3 → 3.0 (RED front) → 3.1–3.5 → 4.x. O front depende só do contrato de 2.1.

**Implementação (2026-12-24):** backend `3fcb598`, front `d3d5a24` + `b568854` (achado do QA) na branch `fix/fix-athlete-activity-link-visibility`. Desvios de verificação, sem mudança de comportamento: a 1.5 e a 1.14 ficaram em `TreinoMapperPlanLinkTest` (mapper sem `planLink` e JSON sem a chave; o `PlanGenerationContextLoader` usa o mesmo `treinoMapper::toOutputDto`, então não ganhou teste próprio); a 1.9 é coberta pelo teste unitário A6/N7/N9 e pelo caso de ocupação do IT; a 1.15 compara statements SQL da lista com e sem o vínculo (diferença exata de 2, para 1 e 3 atividades). `clean verify` verde (16090 testes, 518 IT); front lint, build e 3561 testes verdes.

TDD (teste primeiro). Backend: `src/main/java/br/com/menthoros/backend`. Front:
`src/features/athlete`.

---

## 0. DoR / premissas

- [x] 0.1 Respostas do fundador às perguntas Q1, Q2 e Q4 do `proposal.md` (P-01 e o conflito A2 × A6,
      saída do estado "não vinculada", limiar do GAP-159) e reescrita dos trechos "conforme Q<n>" da
      spec. A Q3 (Gate 3) está fora do DoR. — 2026-12-21, HND-decisoes-onda-atleta-20261221.
- [x] 0.4 Respostas do fundador às perguntas Q5 (ordem na onda frente ao alerta antes do fechamento)
      e Q6 (planejado já vinculado a outra atividade) acrescentadas na revisão de 2026-12-21, e
      reescrita de N7. Veredito da revisão de produto: RECONSIDER, que virou **Refine** com a Q1 = "A
      com corte" (2026-12-21). Q5: 5ª posição; Q6: nada a mostrar.
- [x] 0.2 Conferir em `develop` as linhas citadas e o modelo de leitura do atleta. — 2026-12-20,
      backend `4596100`, front `afeb5d7`: `TreinoRealizadoOutputDto` sem `treinoPlanejado`/
      `reconciliation` (0 ocorrências) e `GET /me/treinos` em `AtletaTreinoController.java:182` batem;
      `ManualReconciliationController.java:63,86,120,151,183,230,252` batem (7, não 4);
      `EncerramentoSemanaServiceImpl.java:188` (`elegiveis`) bate. Não bate: `/me/treinos/hoje` (`:83`)
      devolve `TreinoHojeDto`, não o DTO do realizado. Achado novo: o vínculo inverso já é lido pelo
      atleta em `GET /api/v1/planos/{id}` (`PlanoTreinoController.java:79-80`,
      `TreinoPlanejadoOutputDto.java:102`, front `useShareWorkout.ts:75-86`).
- [x] 0.3 Pre-mortem (trilha Full). — incorporado na revisão de 2026-12-21 (N5 com dois níveis, N6,
      N7); handoff HND-decisoes-onda-atleta-20261221, seção 3. Não se roda outro.
- [x] 0.5 Respostas do fundador registradas (HND-decisoes-onda-atleta-20261221), 2026-12-21.

## 1. RED — backend

- [x] 1.1 Teste: DTO do atleta expõe estado do vínculo e planejado (A1).
      verify: unitário em `TreinoServiceImplTest` (`@Nested ListarTreinosRecentes`, repositórios mockados, DTO real); `./mvnw test -Dtest=TreinoServiceImplTest`; asserta `planLink.state = LINKED`
- [x] 1.2 Teste: atividade vinculada traz data e tipo do planejado do próprio atleta (A5), inclusive
      com o planejado de data fora da janela da lista (D6, D7 passo 2).
      verify: unitário em `TreinoServiceImplTest` (`@Nested ListarTreinosRecentes`, repositórios mockados, DTO real); `./mvnw test -Dtest=TreinoServiceImplTest`; fixture com o planejado vinculado dois dias antes do início da janela
- [x] 1.3 Teste: atividade sem vínculo em dia com planejado visível devolve "não vinculada" (A2, A6).
      verify: unitário em `TreinoServiceImplTest` (`@Nested ListarTreinosRecentes`, repositórios mockados, DTO real); `./mvnw test -Dtest=TreinoServiceImplTest`
- [x] 1.4 Teste: atividade sem vínculo em dia sem planejado não devolve "não vinculada" (A6, Q1).
      verify: unitário em `TreinoServiceImplTest` (`@Nested ListarTreinosRecentes`, repositórios mockados, DTO real); `./mvnw test -Dtest=TreinoServiceImplTest`
- [x] 1.5 Teste: o DTO do atleta não carrega `ReconciliationStatus` em nenhum valor (A7).
      verify: serialização do `TreinoRealizadoOutputDto` com `ObjectMapper` da aplicação, `@ParameterizedTest @EnumSource(ReconciliationStatus)` + nulo: o JSON não tem `reconciliationStatus` nem valor do enum; `./mvnw test -Dtest=TreinoRealizadoOutputDtoJsonTest`
- [x] 1.6 Teste: vínculo de outro atleta não é exposto (N1, A4).
      verify: unitário em `TreinoServiceImplTest` (`@Nested ListarTreinosRecentes`, repositórios mockados, DTO real); `./mvnw test -Dtest=TreinoServiceImplTest` (planejado de outro atleta não entra em (a)/(b)) e `TreinoPlanejadoVinculoAtletaIT` (Testcontainers/Postgres, consultas (a) e (b) de D6 com fixtures de plano visível, reaberto, `AGUARDANDO_REVISAO` sem reabertura e `revisaoPendente`); `./mvnw verify -Dtest=none -Dsurefire.failIfNoSpecifiedTests=false -Dit.test=TreinoPlanejadoVinculoAtletaIT` com dois atletas e dois tenants
- [x] 1.7 Teste: planejado de plano fora de `VISIVEL_AO_ATLETA` não conta como dia com plano e não é
      exposto (N5).
      verify: `TreinoPlanejadoVinculoAtletaIT` (Testcontainers/Postgres, consultas (a) e (b) de D6 com fixtures de plano visível, reaberto, `AGUARDANDO_REVISAO` sem reabertura e `revisaoPendente`); `./mvnw verify -Dtest=none -Dsurefire.failIfNoSpecifiedTests=false -Dit.test=TreinoPlanejadoVinculoAtletaIT`
- [x] 1.8 Teste: treino com `revisaoPendente = true` em plano visível não conta como dia com plano e,
      vinculado a uma atividade, não expõe data, tipo nem estado (N6, N5).
      verify: `TreinoPlanejadoVinculoAtletaIT` (Testcontainers/Postgres, consultas (a) e (b) de D6 com fixtures de plano visível, reaberto, `AGUARDANDO_REVISAO` sem reabertura e `revisaoPendente`); `./mvnw verify -Dtest=none -Dsurefire.failIfNoSpecifiedTests=false -Dit.test=TreinoPlanejadoVinculoAtletaIT`; mais o caso vinculado em unitário em `TreinoServiceImplTest` (`@Nested ListarTreinosRecentes`, repositórios mockados, DTO real); `./mvnw test -Dtest=TreinoServiceImplTest`
- [x] 1.9 Teste: atividade sem vínculo em dia cujo planejado visível já está vinculado a outra
      atividade não recebe o planejado da outra nem o estado "não vinculada" (N7, Q6).
      verify: unitário em `TreinoServiceImplTest` (`@Nested ListarTreinosRecentes`, repositórios mockados, DTO real); `./mvnw test -Dtest=TreinoServiceImplTest`
- [x] 1.10 Teste: atividade triada pelo treinador como não planejada não recebe estado, e a gravada
      pelo sistema como `NAO_PLANEJADO` segue a regra de A2 (N8, Q7).
      verify: unitário em `TreinoServiceImplTest` (`@Nested ListarTreinosRecentes`, repositórios mockados, DTO real); `./mvnw test -Dtest=TreinoServiceImplTest`; `reconciledBy = "SYSTEM"` × id de treinador
- [x] 1.11 Teste: dia cujo único planejado livre é `DESCANSO` não dá "não vinculada" (N9, Q8).
      verify: unitário em `TreinoServiceImplTest` (`@Nested ListarTreinosRecentes`, repositórios mockados, DTO real); `./mvnw test -Dtest=TreinoServiceImplTest` e caso `DESCANSO` em `TreinoPlanejadoVinculoAtletaIT` (Testcontainers/Postgres, consultas (a) e (b) de D6 com fixtures de plano visível, reaberto, `AGUARDANDO_REVISAO` sem reabertura e `revisaoPendente`); `./mvnw verify -Dtest=none -Dsurefire.failIfNoSpecifiedTests=false -Dit.test=TreinoPlanejadoVinculoAtletaIT`
- [x] 1.12 Teste: atividade `CANCELADO` continua na lista sem `planLink` (N10, Q9).
      verify: unitário em `TreinoServiceImplTest` (`@Nested ListarTreinosRecentes`, repositórios mockados, DTO real); `./mvnw test -Dtest=TreinoServiceImplTest`
- [x] 1.13 Teste: duas atividades sem vínculo com um planejado livre e devido no dia recebem as duas
      "não vinculada" (N11).
      verify: unitário em `TreinoServiceImplTest` (`@Nested ListarTreinosRecentes`, repositórios mockados, DTO real); `./mvnw test -Dtest=TreinoServiceImplTest`
- [x] 1.14 Teste: `planLink` ausente nas respostas fora de `GET /me/treinos` (mapper e contexto do
      prompt do plano) (A10, D6).
      verify: teste do mapper (`planLink` nulo em `toOutputDto`) e do `PlanGenerationContextLoader` (os realizados do contexto saem sem `planLink`); serialização sem a chave `planLink`; `./mvnw test -Dtest='TreinoMapper*Test,PlanGenerationContextLoader*Test'`
- [x] 1.15 Teste: a lista faz no máximo duas consultas de planejados por requisição (D6 (a) e (b)),
      qualquer que seja o número de atividades, e só a (b) quando nenhuma tem vínculo (D6).
      verify: `TreinoPlanejadoVinculoAtletaIT` (Testcontainers/Postgres, consultas (a) e (b) de D6 com fixtures de plano visível, reaberto, `AGUARDANDO_REVISAO` sem reabertura e `revisaoPendente`); `./mvnw verify -Dtest=none -Dsurefire.failIfNoSpecifiedTests=false -Dit.test=TreinoPlanejadoVinculoAtletaIT`; conta **statements SQL** com Hibernate statistics (`getPrepareStatementCount`) para 1 e para N atividades, com (a) e (b) em projeção (id, data, tipo, ocupação por `tp.treinoRealizado IS NULL`/`NOT EXISTS`), sem carregar a entidade — destino do Minor da re-revisão de 2026-12-24 (o inverso `@OneToOne` LAZY faz um select por planejado carregado)
- [x] 1.16 Teste: planejado vinculado a atividade `CANCELADO` continua ocupado, e outra atividade sem
      vínculo no dia não recebe estado (N12, Q12).
      verify: unitário em `TreinoServiceImplTest` (`@Nested ListarTreinosRecentes`, repositórios mockados, DTO real); `./mvnw test -Dtest=TreinoServiceImplTest` e caso de ocupação por `CANCELADO` em `TreinoPlanejadoVinculoAtletaIT` (Testcontainers/Postgres, consultas (a) e (b) de D6 com fixtures de plano visível, reaberto, `AGUARDANDO_REVISAO` sem reabertura e `revisaoPendente`); `./mvnw verify -Dtest=none -Dsurefire.failIfNoSpecifiedTests=false -Dit.test=TreinoPlanejadoVinculoAtletaIT`

## 2. GREEN — backend

- [x] 2.1 Expor o estado do vínculo e o planejado (data e tipo) na leitura da atividade do atleta
      (A1, A5; contrato `planLink` de `design.md` D6, preenchido só em `listarTreinosRecentes`).
      verify: 1.1, 1.2, 1.5 e 1.14 verdes; `./mvnw clean test`
- [x] 2.2 Regra do "dia com plano visível" para o estado "não vinculada" com os dois níveis,
      reaproveitando `PlanoSemanalRepository.VISIVEL_AO_ATLETA` e
      `TreinoPlanejadoRepository.TREINO_VISIVEL_AO_ATLETA` como o match manual (A2, A6, N5, N6, Q1); o planejado vinculado só é exposto se passar nos dois (A1, A5).
      verify: 1.3, 1.4, 1.6–1.8 e 1.15 verdes; `./mvnw clean test` + o IT de 1.6
- [x] 2.4 Atividade extra em dia já cumprido por outra atividade: nenhum estado nem planejado (N7, Q6).
      verify: 1.9 e 1.16 verdes
- [x] 2.5 Regra completa de `design.md` D7 (triagem do treinador, `DESCANSO`, `CANCELADO`) com a
      consulta em lote de D6 (N8–N11, A10).
      verify: 1.10–1.13 verdes; `./mvnw clean verify`
- [x] 2.3 Manter `hasAnyRole` dos endpoints de conciliação (A3).
      verify: `git diff origin/develop -- src/main/java/br/com/menthoros/backend/controller/ManualReconciliationController.java` vazio; `ManualReconciliationControllerIT` verde no `verify`

## 3. GREEN — front

- [x] 3.0 Teste de componente (RED): o item da `RecentTrainingsList` mostra data e tipo do planejado
      quando vinculado, "não vinculada" só quando o DTO indica dia com plano e nada nos demais casos
      (A1, A5, A2, A6, N6, N7; superfície `design.md` D4), e nada quando `planLink` falta (ordem de
      deploy). `LINKED` sem `plannedDate` ou `plannedType` renderiza sem quebrar (M3 do DoR).
      verify: `npx vitest run src/features/athlete/components/RecentTrainingsList.test.tsx` vermelho antes de 3.1; tipo `planLink?` opcional em `src/types/TreinoManual`
- [x] 3.1 Item da `RecentTrainingsList` (`/athlete/training/log`) mostra estado e planejado
      correspondente com data e tipo (A1, A5); sem tela de detalhe nova (D4).
      verify: teste de 3.0 verde; `npm run lint && npm run build`
- [x] 3.2 Estado "não vinculada" só nos casos de A2/A6 (Q1).
      verify: teste de 3.0 verde (casos `UNLINKED` × ausente)
- [x] 3.3 Teste de componente: nenhum texto reproduz estado interno de conciliação (A7).
      verify: mesmo arquivo de teste: nenhum texto contém `NAO_PLANEJADO`, `AMBIGUO`, `PENDENTE` nem outro valor do enum
- [x] 3.4 Teste de componente: o estado "não vinculada" traz a linha de orientação para falar com o
      treinador, sem botão de escrita (A8, Q2).
      verify: mesmo arquivo de teste: linha de orientação presente e nenhum `button` no estado `UNLINKED`
- [x] 3.5 Cobertura de teste para vínculo manual e planejado removido (N4, N2).
      verify: mesmo arquivo de teste: vínculo manual renderiza como `LINKED`; `planLink` ausente (planejado removido) não quebra

## 4. Verificação

- [x] 4.1 `clean verify` verde no backend; `npm run lint && npm run build && npm run test:run` no front.
      verify: saída dos comandos verde; contagem de testes e ITs no relatório
- [x] 4.2 Nenhum endpoint de escrita criado.
      verify: `git diff origin/develop` sem `@PostMapping`, `@PutMapping`, `@PatchMapping` ou `@DeleteMapping` novos no backend

## Validação pós-deploy

Leitura do GAP-159 (A9, handoff HND-vinculo-atividade-20261220 A5), re-cortada. O gap não fecha no
merge.

- [ ] 5.1 Leitura em produção, por tenant, nos 30 dias a partir do deploy em `main` (D0; a data
      absoluta D0 + 30 é gravada aqui no `/done` que registrar o deploy): atividades vinculadas e
      atividades sem vínculo elegíveis a A2, com os números absolutos (baseline 2026-12-20, definição
      anterior ao Q11: 8 de 71 vinculadas; 4 de 71 em dia planejado sem vínculo). Não usar a razão bruta
      vinculadas ÷ total. Abaixo de 80%: não reprova a change (Q4/Q11); o número vai ao fundador como
      sinal para a derivada D4. Amostra da tela divergente da regra: defeito da change.
      **Limiar (Q4, decidida em 2026-12-21; sem limiar de efeito, conferência do recorte):**
      vinculadas em dia com plano visível (dois níveis) ÷ (essas vinculadas + sem vínculo em dia com
      plano visível) **≥ 80% nos 30 dias a partir de D0**; baseline 8/12 = 67% (90 dias até 2026-12-20).
      Consultas de leitura:
      - vinculadas: em `tb_treino_realizado`, `count(*)` com `treino_planejado_id is not null`;
        para o limiar, só as que têm o planejado de plano visível ao atleta e `revisao_pendente = false`
        (os dois níveis);
      - sem vínculo elegíveis (Q11, alinhado a A2/D7): em `tb_treino_realizado` com
        `treino_planejado_id is null`, `status_sincronizacao` diferente de `CANCELADO` e fora de
        (`reconciliation_status = 'NAO_PLANEJADO'` com `reconciled_by` diferente de `SYSTEM`), as que têm
        em `tb_treino_planejado` um treino do mesmo atleta na mesma `data_treino`, de plano visível ao
        atleta, `revisao_pendente = false`, `tipo_treino` diferente de `DESCANSO` e sem realizado
        vinculado (nenhum `tb_treino_realizado.treino_planejado_id` apontando para ele, cancelado
        inclusive; Q12);
      - conferência da tela: para uma amostra de cada grupo, a tela do atleta mostra planejado (data e
        tipo) nas vinculadas, "não vinculada" só no segundo grupo e nada nas atividades em dia sem
        plano.
  - responsável: fundador · limiar de fechamento: ≥ 80% em 30 dias (Q4) · evidência: as duas contagens e a
    amostra da tela, com a data
