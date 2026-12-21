# Tasks: fix-athlete-partial-execution

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. O gap não fecha no merge.

TDD (teste primeiro). Backend: `src/main/java/br/com/menthoros/backend`. Front:
`src/features/athlete`.

---

## 0. DoR / premissas

- [x] 0.1 Confirmar em `develop` as linhas citadas: `TreinoExecucaoStatus.java:11`,
      `AthleteWorkoutPage.tsx:132`, `TreinoServiceImpl.java:618`,
      `TreinoPlanejadoRepository.java:158`. — 2026-12-20, backend `4596100`, front `afeb5d7`: todas
      batem. Também as do handoff: `MetricasAdesaoService.java:97-140`, `IntervalsIcuActivityMapper.java:87`,
      `TreinoServiceImpl.java:645-650`, `AtletaProgressServiceImpl.java:176-182`; a fila mudou de linha
      (`CoachAttentionQueueServiceImpl.java:289`, `CoachAttentionSignalEvaluator.java:143/147`). O teste
      da navegação ao log está em `AthleteWorkoutPage.test.tsx:69`.
- [ ] 0.2 Respostas do fundador às perguntas Q1 a Q4 e Q6 a Q8 do `proposal.md` (representação do
      parcial, leitor que manda, importação, passo de relato, limiar do gap, quem declara o parcial,
      leitura do treinador) e reescrita dos trechos "conforme Q<n>" da spec. A Q5 está fora do DoR.
      Sem as respostas, o DoR não passa.
- [ ] 0.3 Confirmar se há migration necessária para o parcial.
- [x] 0.4 Pre-mortem (trilha Full). — 2026-12-20, Codex adversarial sobre backend `4596100` e front
      `afeb5d7`: 8 achados, 6 verificados no código e conferidos nesta sessão; viraram R5 a R10 no
      `proposal.md`, A5b e N8 na spec e as tasks 1.4, 1.5, 1.11, 1.12 e 2.6. Corrigiu um fato da
      proposal (o match manual já vincula). Revisão de produto (product-reviewer): Refine leve,
      incorporada (A8b, A9b, N3, N5, N7, Q7, Q8, consultas da 5.1).

## 1. RED — backend

- [ ] 1.1 Teste: concluir treino planejado grava `REALIZADO` e vínculo ao realizado (A1, A6).
- [ ] 1.2 Teste: plano fora de `VISIVEL_AO_ATLETA` não recebe vínculo; treino com `revisaoPendente` em
      plano visível também não; reaberto sem revisão pendente recebe (A5, A5b, N1).
- [ ] 1.3 Teste: parcial grava `PARCIAL` (A3).
- [ ] 1.4 Teste: clique duplo não duplica, com duas transações reais e retry após resposta perdida (N2,
      R6).
- [ ] 1.5 Teste: atividade importada no mesmo dia não duplica, nas duas ordens (concluir → importar e
      importar → concluir) e com falha da conciliação Garmin (N4, R5).
- [ ] 1.6 Teste: um treino `PARCIAL` lido pela aderência diária e pela fila de atenção dá a mesma
      leitura (A7, conforme Q2).
- [ ] 1.7 Teste: atividade importada em dia de treino planejado segue a regra declarada na Q3 (A8).
- [ ] 1.8 Teste: realizado de conclusão direta aceita o relato (RPE e wellness) e o readiness lê o RPE
      (A9); sem RPE, o fator vem ausente, não zero (A9b).
- [ ] 1.9 Teste: importação casando com o planejado aprovado grava o vínculo e não duplica ao
      reprocessar (A8b, só se a Q3 for cortar).
- [ ] 1.10 Teste: falha no meio da conclusão não deixa estado nem realizado (N5); prova concluída
      mantém os campos de prova (N7).
- [ ] 1.11 Teste: pulo do dia recusado em `PARCIAL` (N8, R9); conclusão concorrente com o fechamento
      semanal não perde o estado.
- [ ] 1.12 Teste: readiness com vários realizados no mesmo dia lê o RPE da regra determinística
      definida (R7).

## 2. GREEN — backend

- [ ] 2.1 Escrita de conclusão no serviço de treino do atleta com vínculo.
- [ ] 2.2 Regra de visibilidade aplicada ao vínculo por conclusão e ao match manual.
- [ ] 2.3 Escrita de `PARCIAL` pela tela, conforme Q1; pela importação só se a Q3 definir critério.
- [ ] 2.4 Ajuste do leitor declarado como exceção na Q2 (A7).
- [ ] 2.5 Importação grava o vínculo ao planejado aprovado da data (A8b, só se a Q3 for cortar).
- [ ] 2.6 Pulo do dia recusa `PARCIAL` (N8).

## 3. GREEN — front

- [ ] 3.1 "Concluí o treino" chama a conclusão em vez de navegar ao log manual (A1).
- [ ] 3.2 Estado parcial visível na tela do treino (A3).
- [ ] 3.3 Teste existente que assere a navegação para o registro manual é atualizado (A4 preservado
      para treino avulso).
- [ ] 3.4 Passo de relato na conclusão direta (A9, forma conforme Q4), com teste de componente que
      assere que o passo aparece depois do toque e que pular não bloqueia a conclusão.
- [ ] 3.5 Teste de componente: treino já pulado não oferece "Concluí o treino" (N3).

## 4. Verificação

- [ ] 4.1 `clean verify` verde no backend; `npm run lint && npm run build && npm run test:run` no front.
- [ ] 4.2 Nenhum backfill; contagem de realizados sem vínculo inalterada pelo PR.

## Validação pós-deploy

Leitura do GAP-148 (A10, handoff HND-parcial-execucao-20261220 A4). O gap não fecha no merge.

- [ ] 5.1 Leitura em produção, por semana, a partir do deploy em `main` (D0): taxa de realizados com
      `treino_planejado_id` em dia com planejado (baseline recortado 8/12, 90 dias até 2026-12-20) e
      taxa semanal de `PARCIAL` entre os
      planejados da semana; mais a divergência entre aderência e fila em dia com parcial (alvo 0).
      Consultas de leitura, por tenant:
      - vínculo: em `tb_treino_realizado` com `data_treino >= D0` **e** com treino planejado visível
        do mesmo atleta na mesma data, `count(treino_planejado_id)` ÷ `count(*)`; fora do denominador
        o histórico (sem backfill) e as atividades em dia sem plano (nada a vincular);
      - parcial: em `tb_treino_planejado` com `data_treino` na semana, linhas com
        `status_treino = 'PARCIAL'` ÷ total da semana;
      - divergência: para cada planejado `PARCIAL`, comparar o valor da aderência diária do dia com a
        classificação da fila do atleta; listar os casos que divergem.
  - responsável: fundador · limiar de fechamento: Q6 (pendente) · evidência: as três leituras por
    semana, com a data
