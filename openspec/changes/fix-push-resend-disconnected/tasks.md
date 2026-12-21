# Tasks: fix-push-resend-disconnected

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. O gap não fecha no merge.

TDD (teste primeiro). Backend: `src/main/java/br/com/menthoros/backend`. Front sem mudança de
código esperada (o chip já cobre o estado).

---

## 0. DoR / premissas

- [x] 0.1 Conferir em `develop` `IntervalsIcuPushListener.java:70-82` e
      `IntervalsIcuRetrySchedulerImpl.java:26`. — 2026-12-20, backend `4596100`, front `afeb5d7`:
      `:70-82` mudou de sentido (anotação e corpo de `onPlanoAprovado`, `:72`); o descarte está em
      `reprocessarPlano` `:87-91`, log em `:90`. `RetrySchedulerImpl.java:26` é o início do javadoc
      (estados em `:27-28`, invariante em `:32-37`, reconexão em `:39-44`). Do handoff, todas batem:
      `TreinoPlanejadoRepository.java:224-228` (javadoc `:223-230`) e `:236` (estados `:236-238`),
      `GarminConnectionServiceImpl.java:104-108`, `StatusSincronizacao.java:11`,
      `SyncStatusChip.tsx:29-35`, `AtletaPerfilCoachOutputDto.java:235`. Achados novos:
      `NAO_SINCRONIZADO` é o default do treino (`TreinoPlanejado.java:162`, `:204`); não há evento de
      conexão (ativação em `GarminConnectionServiceImpl.java:61` e `IntervalsIcuOAuthServiceImpl.java:174`).
- [x] 0.2 Respostas do fundador às perguntas Q1, Q3 e Q5 do `proposal.md` (reusar `NAO_SINCRONIZADO`
      ou estado novo; atleta vê o estado; janela do reenvio) e decisão do DoR (engenharia) na Q2
      (disparador), com reescrita dos trechos "conforme Q<n>" da spec. Se a Q1 reusar, ajustar o
      escopo de migration (nenhuma) e tratar A1/A6 como regressão. A Q4 (Gate 3) está fora do DoR; a
      Q6 é sugestão de leitura conjunta, não bloqueia. Sem as respostas, o DoR não passa.
      — 2026-12-21: Q1 reusar `NAO_SINCRONIZADO` (sem migration; A1/A6 como regressão); Q2 evento de
      conexão; Q3 atleta não vê; Q5 só plano vigente/futuro; reescritos proposal, spec e design.
      Fica para o DoR o predicado de "vigente" (semana do plano ou dia do treino).
- [x] 0.2a Respostas do fundador registradas (HND-decisoes-onda-atleta-20261221), 2026-12-21.
      Q4 = D6 candidata a Gate 3 sem change; Q6 = ordem/prioridade decididas junto com a D6
      (decisão conjunta ainda não tomada; não bloqueia o DoR técnico).
- [x] 0.3 Pre-mortem (trilha Full) completo — o de 2026-12-21 parou na cota — incluindo P1 e as
      suposições S1 (reenvio pelo plano inteiro alcança treino já sincronizado) e S2 (Garmin não
      deduplica por `externalId`; identificar a chave em `GarminTrainingAdapter`).
      — 2026-12-21, Codex (read-only), 8 achados conferidos em backend `4596100` e incorporados em
      R6 a R12 do `proposal.md`; P1 corrigida (idempotência do adapter, não do provedor). S1 com
      evidência a favor; S2 com evidência contra na forma original (restrita à resposta perdida).
      S1 e S2 seguem suposição a fechar no DoR (decisão do fundador).
- [ ] 0.4 Primeira leitura do DoR: conferir o recorte da baseline 17/40 (90 dias até 2026-12-20)
      contra o medido em 2026-12-21 (47 planejados, 24 `NAO_SINCRONIZADO`, 17 nos últimos 90 dias):
      registrar se 47/24 são a tabela inteira e se 40 e 17 usam o mesmo recorte de 90 dias.
- [ ] 0.5 Fixar o predicado de "plano vigente/futuro" da Q5 (semana do plano ou dia do treino).
- [ ] 0.6 DoR decide, com base no pre-mortem: fechamento de S1 e S2; forma da seleção sem quebrar a
      reconciliação de órfãos (R6); ponto de publicação do evento do Garmin (R7); tratamento de
      resposta perdida no A12 (R8, R9); limite de durabilidade aceito ou recuperação (R11); save da
      conexão durante o lote (R12).

## 1. RED — backend

- [ ] 1.1 Teste: aprovação sem canal deixa o treino, em banco, no estado de não sincronizado e fora
      dos três estados de retry (A1, A5, A6).
- [ ] 1.2 Teste: conectar o Garmin reenvia os treinos nesse estado uma única vez e eles passam a
      `SINCRONIZADO` (A2, A7).
- [ ] 1.3 Teste: conectar o intervals.icu reenvia os treinos nesse estado uma única vez e eles passam a
      `SINCRONIZADO` (A2, A7).
- [ ] 1.4 Teste: vários treinos, um envio por treino com o mesmo `externalId`; segunda conexão não
      reenvia `SINCRONIZADO` (A4, N3, N7).
- [ ] 1.5 Teste: retry dos três estados atuais inalterado e consulta do scheduler sem `PENDENTE`,
      `NAO_SINCRONIZADO` e `SINCRONIZANDO` (A3, A8).
- [ ] 1.6 Teste: plano não aprovado não entra (N4); sem conexão posterior, nunca `SINCRONIZADO` (N1).
- [ ] 1.7 Teste: falha temporária no reenvio leva ao retry existente (N2); conexão caindo no meio do
      lote não marca envio sem sucesso (N5).
- [ ] 1.8 Teste de concorrência: conexão chegando enquanto o listener processa o mesmo plano empurra
      cada treino uma vez e nenhum fica preso em `SINCRONIZANDO` (A8, N6, R2).

- [ ] 1.9 Teste: plano misto (um `SINCRONIZADO`, um `NAO_SINCRONIZADO`) — ao conectar, só o pendente
      chama o provedor; treino pendente fora da janela da Q5 não é reenviado (A11, N8, N9, S1, R5).
- [ ] 1.10 Teste por canal: dois reenvios do mesmo treino geram uma única criação no provedor —
      intervals.icu pelo mesmo `externalId`, Garmin pela chave identificada na 0.3 (A12, A4, S2, R4).

## 2. GREEN — backend

- [ ] 2.1 Descarte por ausência de canal mantém `NAO_SINCRONIZADO` (Q1, reuso: garantir que não muda;
      sem migration).
- [ ] 2.2 Disparador do reenvio pelo evento de conexão do canal (Q2) nos dois pontos de ativação
      (Garmin e intervals.icu), reusando `reprocessarPlano` e o claim do processor, sem varrer no
      scheduler.
- [ ] 2.3 Janela do reenvio: só plano vigente/futuro (Q5), pelo predicado da 0.5 (R3, N9).
- [ ] 2.4 Seleção do reenvio só de treinos no estado pendente e dentro da janela, antes de chamar o
      envio (A11, N8, S1).
- [ ] 2.5 Idempotência no Garmin pela chave decidida na 0.3 (A12, S2, R4).

## 3. Leitura do estado (A9)

- [ ] 3.1 Conferir que nenhum DTO do atleta passa a expor `statusSincronizacao` e que
      `SyncStatusChip.test.tsx` segue cobrindo `NAO_SINCRONIZADO` ("Envio pendente") e atleta sem
      canal ("Não conectado"). Q1 reusa o estado: chip sem mudança.

## 4. Verificação

- [ ] 4.1 `clean verify` verde no backend (e `npm run lint && npm run build && npm run test:run` no
      front, só se a 3.1 mudar o chip).
- [ ] 4.2 Nenhum backfill; contagem de treinos entregues inalterada pelo PR.

## Validação pós-deploy

Leitura do GAP-147 (A10, handoff HND-push-sem-canal-20261220 A5). O gap não fecha no merge.

- [ ] 5.1 Leitura em produção, por tenant, a partir do deploy em `main` (D0), 30 dias depois:
      treinos `NAO_SINCRONIZADO` de plano aprovado, **dentro da janela da Q5**, que viraram
      `SINCRONIZADO` depois de uma conexão de canal, e treinos aprovados sem canal no momento da
      aprovação; comparar com a baseline de 2026-12-20 (17 `NAO_SINCRONIZADO` de 40 planejados em 90
      dias; 12 dos 17 de atletas sem integração ativa). Q5 = só vigente/futuro: a baseline do reenvio
      dentro da janela é zero e conta só o aprovado depois do deploy. Medição de 2026-12-21 para
      contexto: 47 planejados, 24 `NAO_SINCRONIZADO`, 17 em 90 dias (recorte conferido na 0.4).
      Consultas de leitura:
      - em `tb_treino_planejado`, `data_treino` nos últimos 90 dias: contagem por
        `status_sincronizacao`;
      - dos que estavam `NAO_SINCRONIZADO` em D0 ou foram aprovados depois, os que passaram a
        `SINCRONIZADO` com `tb_integracao_externa` do atleta ativada depois da aprovação;
      - planejados `NAO_SINCRONIZADO` cujo atleta não tem `tb_integracao_externa` ativa (GARMIN ou
        INTERVALS_ICU), por atleta.
  - responsável: fundador · evidência: as três leituras com a data e o tenant
