# Proposal: fix-athlete-partial-execution

**Tamanho:** M · **Trilha:** Full (backend + front; escrita de estado de execução e vínculo; sem
migration de schema se o modelo existente comportar `PARCIAL`, a confirmar no DoR)
**Iniciativa:** INI-04 — predicado único de visibilidade e publicação ao atleta (fatia nova)
**Gaps:** GAP-148 (P1 · CONFIRMED · FRAGMENTED · HIGH · TWO_ROUTES)
**Evidências:** EV-20261205-226, EV-20261205-251, EV-20261205-325, EV-20261205-326
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta, decisão de ordenação do fundador).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente (pre-mortem obrigatório pela trilha
  Full).
- Backend conferido em `develop` `18a7ea65`, front em `develop` `8a5d89f6`.
- Gap **não** fecha no merge.

## Problema

`TreinoExecucaoStatus` tem seis estados e `PARCIAL` é um deles (`TreinoExecucaoStatus.java:11`), mas
nenhum fluxo o atribui: o estado existe no enum e não tem escrita.

A tela do treino do dia oferece "Concluí o treino" (`AthleteWorkoutPage.tsx:132`), mas o botão não
fecha o treino planejado: navega para o registro manual pré-preenchido
(`AthleteWorkoutPage.test.tsx:69`), que cria `TreinoRealizado` por `registrarTreinoManualAtleta`
(`TreinoServiceImpl.java:618`). O match desse caminho (`findFirstForManualMatch`,
`TreinoPlanejadoRepository.java:158`) não vincula ao planejado.

Medido em produção: **46 de 48** treinos realizados sem `treino_planejado_id`. A aderência e o volume
são calculados sobre um estado que não representa o que o atleta fez (E6), e toda decisão do treinador
herda o erro.

Leitura refutada que a spec não deve repetir: a afirmação de que a tela só oferecia pular está errada
no `develop` atual — o botão existe; o defeito é o destino dele.

## Escopo

- "Concluí o treino" fecha o treino planejado da data: grava `REALIZADO` e o vínculo ao
  `TreinoRealizado` da conclusão, em vez de navegar ao log manual.
- Execução parcial passa a ser gravável a partir da tela e da importação, com `PARCIAL`. A
  representação do parcial (fração ou etapas concluídas) é decisão de DoR sobre o modelo existente.
- O registro manual continua existindo para o treino avulso e, quando casar com um planejado, respeita
  a mesma regra de visibilidade promovida em `athlete-plan-visibility` (plano não aprovado não vincula).

## Fora de escopo

- Não altera fórmula de aderência nem de volume.
- Não mexe no fechamento semanal (GAP-149) nem na visibilidade do vínculo (GAP-159).
- Não cria estado novo no enum e não faz backfill dos 46 realizados.
- Não mexe no app do treinador.

## Critérios de aceite

- **A1.** Com o treino planejado de hoje aprovado, "Concluí o treino" grava `REALIZADO` no planejado
  e vínculo ao realizado; a tela não navega para o log manual.
- **A2.** O treino concluído aparece em aderência e volume pelo vínculo novo, não por inferência.
- **A3.** Execução parcial grava `PARCIAL` com a representação decidida no DoR, e a tela mostra o
  estado parcial em vez de PENDENTE ou REALIZADO.
- **A4.** Registro manual de treino avulso (sem planejado correspondente) continua funcionando igual.
- **A5.** Plano em `AGUARDANDO_REVISAO` ou `REJEITADO` não recebe vínculo pelo match manual nem pela
  conclusão (regra de visibilidade vigente).
- **A6.** Teste assere o vínculo novo em banco (não só o status), e a ausência de vínculo em plano não
  aprovado.

## Cenários negativos

- **N1.** Plano não aprovado na data: "Concluí o treino" não vincula nem altera o plano.
- **N2.** Dois cliques em "Concluí o treino": um único `TreinoRealizado` e um único vínculo.
- **N3.** Treino já pulado: não oferece concluir.
- **N4.** Atividade importada do relógio no mesmo dia do planejado: não duplica vínculo nem realizado.
- **N5.** Falha no meio da escrita: nenhum estado parcial persistido.
- **N6.** Atleta sem plano na data: comportamento atual do registro manual preservado.
- **N7.** Treino de prova concluído: campos de prova seguem como estão hoje.

## Riscos

- **R1.** Escrita no caminho de conclusão afeta aderência e volume de quem já concluiu. Mitigação: sem
  backfill nesta change; o histórico não muda.
- **R2.** `PARCIAL` sem representação de "quanto" vira rótulo opaco. Mitigação: decisão no DoR antes de
  codar.

## Rollback

Reverter o PR. Sem migration de schema se o modelo comportar `PARCIAL`; o vínculo novo é aditivo.
