# Tasks: fix-athlete-activity-link-visibility

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. Depende da Q1 (P-01: ver, ver e
contestar, ou ver com o corte do A6). O gap não fecha no merge.

TDD (teste primeiro). Backend: `src/main/java/br/com/menthoros/backend`. Front:
`src/features/athlete`.

---

## 0. DoR / premissas

- [ ] 0.1 Respostas do fundador às perguntas Q1, Q2 e Q4 do `proposal.md` (P-01 e o conflito A2 × A6,
      saída do estado "não vinculada", limiar do GAP-159) e reescrita dos trechos "conforme Q<n>" da
      spec. A Q3 (Gate 3) está fora do DoR. Sem as respostas, o DoR não passa.
- [ ] 0.4 Respostas do fundador às perguntas Q5 (ordem na onda frente ao alerta antes do fechamento)
      e Q6 (planejado já vinculado a outra atividade) acrescentadas na revisão de 2026-12-21, e
      reescrita de N7. Veredito da revisão de produto: RECONSIDER, que vira Refine se a Q1 for
      "A com corte".
- [x] 0.2 Conferir em `develop` as linhas citadas e o modelo de leitura do atleta. — 2026-12-20,
      backend `4596100`, front `afeb5d7`: `TreinoRealizadoOutputDto` sem `treinoPlanejado`/
      `reconciliation` (0 ocorrências) e `GET /me/treinos` em `AtletaTreinoController.java:182` batem;
      `ManualReconciliationController.java:63,86,120,151,183,230,252` batem (7, não 4);
      `EncerramentoSemanaServiceImpl.java:188` (`elegiveis`) bate. Não bate: `/me/treinos/hoje` (`:83`)
      devolve `TreinoHojeDto`, não o DTO do realizado. Achado novo: o vínculo inverso já é lido pelo
      atleta em `GET /api/v1/planos/{id}` (`PlanoTreinoController.java:79-80`,
      `TreinoPlanejadoOutputDto.java:102`, front `useShareWorkout.ts:75-86`).
- [ ] 0.3 Pre-mortem (trilha Full).

## 1. RED — backend

- [ ] 1.1 Teste: DTO do atleta expõe estado do vínculo e planejado (A1).
- [ ] 1.2 Teste: atividade vinculada traz data e tipo do planejado do próprio atleta (A5).
- [ ] 1.3 Teste: atividade sem vínculo em dia com planejado visível devolve "não vinculada" (A2, A6).
- [ ] 1.4 Teste: atividade sem vínculo em dia sem planejado não devolve "não vinculada" (A6, conforme
      Q1).
- [ ] 1.5 Teste: o DTO do atleta não carrega `ReconciliationStatus` em nenhum valor (A7).
- [ ] 1.6 Teste: vínculo de outro atleta não é exposto (N1, A4).
- [ ] 1.7 Teste: planejado de plano fora de `VISIVEL_AO_ATLETA` não conta como dia com plano e não é
      exposto (N5).
- [ ] 1.8 Teste: treino com `revisaoPendente = true` em plano visível não conta como dia com plano e,
      vinculado a uma atividade, não expõe data, tipo nem estado (N6, N5).
- [ ] 1.9 Teste: atividade sem vínculo em dia cujo planejado visível já está vinculado a outra
      atividade não recebe o planejado da outra; o estado segue a Q6 (N7, conforme Q6).

## 2. GREEN — backend

- [ ] 2.1 Expor o estado do vínculo e o planejado (data e tipo) na leitura da atividade do atleta
      (A1, A5; fonte conforme `design.md` D1).
- [ ] 2.2 Regra do "dia com plano visível" para o estado "não vinculada" com os dois níveis,
      reaproveitando `PlanoSemanalRepository.VISIVEL_AO_ATLETA` e
      `TreinoPlanejadoRepository.TREINO_VISIVEL_AO_ATLETA` como o match manual (A2, A6, N5, N6,
      conforme Q1); o planejado vinculado só é exposto se passar nos dois (A1, A5).
- [ ] 2.4 Atividade extra em dia já cumprido por outra atividade (N7, conforme Q6).
- [ ] 2.3 Manter `hasAnyRole` dos endpoints de conciliação (A3).

## 3. GREEN — front

- [ ] 3.0 Teste de componente (RED): o item da `RecentTrainingsList` mostra data e tipo do planejado
      quando vinculado, "não vinculada" só quando o DTO indica dia com plano e nada nos demais casos
      (A1, A5, A2, A6, N6, N7; superfície `design.md` D4).
- [ ] 3.1 Item da `RecentTrainingsList` (`/athlete/training/log`) mostra estado e planejado
      correspondente com data e tipo (A1, A5); sem tela de detalhe nova (D4).
- [ ] 3.2 Estado "não vinculada" só nos casos de A2/A6, conforme Q1.
- [ ] 3.3 Teste de componente: nenhum texto reproduz estado interno de conciliação (A7).
- [ ] 3.4 Teste de componente: o estado "não vinculada" traz a orientação para falar com o treinador
      ou é declarado informativo (A8, conforme Q2).
- [ ] 3.5 Cobertura de teste para vínculo manual e planejado removido (N4, N2).

## 4. Verificação

- [ ] 4.1 `clean verify` verde no backend; `npm run lint && npm run build && npm run test:run` no front.
- [ ] 4.2 Nenhum endpoint de escrita criado.

## Validação pós-deploy

Leitura do GAP-159 (A9, handoff HND-vinculo-atividade-20261220 A5), re-cortada. O gap não fecha no
merge.

- [ ] 5.1 Leitura em produção, por tenant, 90 dias até a data da leitura e a partir do deploy em
      `main` (D0): atividades vinculadas e atividades em dia com treino planejado visível sem vínculo,
      com os números absolutos (baseline 2026-12-20: 8 de 71 vinculadas; 4 de 71 em dia planejado sem
      vínculo). Não usar a razão bruta vinculadas ÷ total.
      Consultas de leitura:
      - vinculadas: em `tb_treino_realizado`, `count(*)` com `treino_planejado_id is not null`;
      - em dia planejado sem vínculo: em `tb_treino_realizado` com `treino_planejado_id is null`, as que
        têm em `tb_treino_planejado` um treino do mesmo atleta na mesma `data_treino`, de plano visível
        ao atleta e com `revisao_pendente = false` (os dois níveis, N5/N6);
      - conferência da tela: para uma amostra de cada grupo, a tela do atleta mostra planejado (data e
        tipo) nas vinculadas, "não vinculada" só no segundo grupo e nada nas atividades em dia sem
        plano.
  - responsável: fundador · limiar de fechamento: Q4 (pendente) · evidência: as duas contagens e a
    amostra da tela, com a data
