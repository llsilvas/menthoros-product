# Proposal: fix-push-resend-disconnected

**Tamanho:** S · **Trilha:** Full (backend; listener de push, pontos de conexão dos dois canais e
invariante do scheduler de retry; sem migration se a Q1 reusar `NAO_SINCRONIZADO`)
**Iniciativa:** INI-17
**Gaps:** GAP-147
**Evidências:** EV-20261205-273, EV-20261205-287, EV-20261205-340,
HND-push-sem-canal-20261220 (adendo do CPO de 2026-12-20,
`menthoros-brain/10-Product/Engineering Handoffs/INI-17/HND-push-sem-canal-20261220.md`)
INI-17 = higiene de UX. GAP-147 = P1 · CONFIRMED · BROKEN · HIGH · SINGLE_ROUTE_JUSTIFIED.
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente (pre-mortem pela trilha Full).
- Backend conferido em `develop` `18a7ea65`.
- 2026-12-20: refinada com o handoff HND-push-sem-canal-20261220 (seções 2, 3, 4 e 7); linhas
  reconferidas em backend develop `4596100` e front develop `afeb5d7`. Tamanho e trilha não mudam.
- Gap **não** fecha no merge.

## Problema

Quando o plano é aprovado sem canal conectado, o envio é descartado e nunca reenviado.

- `IntervalsIcuPushListener.onPlanoAprovado` (`:72`) chama `reprocessarPlano` (`:87`). Sem conexão
  ativa (`connectionService.conexaoDeCanal` vazio, `:88-89`), registra o log "Push intervals.icu
  ignorado: sem conexão ativa" (`:90`) e retorna (`:91`), sem tocar o treino. *Correção do refine de
  2026-12-20:* a versão anterior citava `:70-82`; em `4596100` essas linhas são a anotação e o corpo
  de `onPlanoAprovado`, e o descarte está em `reprocessarPlano`.
- *Correção do refine de 2026-12-20:* a change cobre **os dois canais**, Garmin e intervals.icu, não
  só intervals.icu. `conexaoDeCanal` busca a conexão ativa em `INTERVALS_ICU` **e** `GARMIN`
  (`GarminConnectionServiceImpl.java:104-108`) e o listener empurra pelo canal que achar; o texto do
  log e o nome das classes dizem "intervals.icu" por herança.
- O scheduler de retry cobre apenas `AGUARDANDO_RETRY`, `ERRO_TEMPORARIO` e `ERRO_LIMITE_RATE`
  (query em `TreinoPlanejadoRepository.java:236-238`; javadoc em
  `IntervalsIcuRetrySchedulerImpl.java:26-30`, a linha `:26` citada antes é o início do javadoc).
- *Correção do refine de 2026-12-20:* o scheduler é **proibido por invariante** de varrer
  `PENDENTE`/`NAO_SINCRONIZADO` (`TreinoPlanejadoRepository.java:223-230`,
  `IntervalsIcuRetrySchedulerImpl.java:32-37`): o treino recém-aprovado pertence ao listener, e
  varrê-lo duplicaria o processamento. O escopo anterior ("varrer esse estado no scheduler") violava
  essa invariante; o disparador do reenvio passa a ser a Q2.
- *Correção do refine de 2026-12-20:* `NAO_SINCRONIZADO` **já existe** no enum ("Treino ainda não foi
  enviado para plataforma externa", `StatusSincronizacao.java:11`) e é o valor **default** do treino
  (`TreinoPlanejado.java:162` e `:204`). Ou seja: o treino descartado por falta de canal já fica
  persistido em `NAO_SINCRONIZADO`, igual ao treino que nunca foi tentado. O defeito não é a ausência
  de estado; é que nada volta a esse estado depois. A decisão 0.2 não exige valor novo no enum (Q1).
- O retry existente, quando o atleta perdeu a conexão depois do push original, pula o treino sem
  mutar estado e retoma sozinho quando ele reconecta (`IntervalsIcuRetrySchedulerImpl.java:39-44`).
  Só o que nunca saiu de `NAO_SINCRONIZADO` fica sem recuperação.
- Não existe evento de conexão de canal hoje. A conexão é ativada em
  `GarminConnectionServiceImpl.java:61` (chamado por `GarminOAuthServiceImpl.java:167`) e em
  `IntervalsIcuOAuthServiceImpl.java:174`.
- O reenvio manual exige `APROVADO`, então o predicado existe no envio e não no descarte.

Quem vê o estado hoje (reconferido em front `afeb5d7`): o treinador, pelo chip de envio
(`SyncStatusChip.tsx`): atleta sem canal → "Não conectado" (`:29-35`, vence qualquer status); atleta
com canal e treino em `NAO_SINCRONIZADO` → "Envio pendente" (`:53-57`); coberto por
`SyncStatusChip.test.tsx:16` e `:77-90`. Nenhum DTO do atleta expõe `statusSincronizacao`: o único DTO
é o do treinador (`AtletaPerfilCoachOutputDto.java:235`).

Medido em produção pelo CPO (2026-12-20, leitura), 90 dias: 40 treinos planejados — `SINCRONIZADO`
22, `NAO_SINCRONIZADO` 17, `SINCRONIZADO_PARCIAL` 1. Os 17 são todos `PERDIDO`; 12 deles são de 3
atletas sem integração ativa e 5 de 1 atleta com integração ativa. 6 atletas têm plano no período;
3 têm integração ativa (2 GARMIN, 1 INTERVALS_ICU).

**Achado a conferir na leitura:** o handoff traz dois números para `NAO_SINCRONIZADO`. A seção 2 diz
**17** (recorte: `tb_treino_planejado`, 90 dias até 2026-12-20). A pergunta 1 da seção 7 diz **24
treinos hoje** (recorte não declarado; pode ser a tabela inteira, sem janela). Esta proposal não
escolhe entre os dois: a baseline da leitura pós-deploy é **17 de 40 (90 dias)**, a que o A5 do
handoff cita, e a primeira leitura registra o recorte do 24.

Consequência (E5): o plano aparece aprovado no app e não chega ao relógio, sem recuperação posterior
nem quando o atleta conecta o dispositivo. O reenvio ao conectar resolve os 5 treinos do atleta que já
tem canal (e os futuros); os 12 de atletas sem integração só se resolvem quando alguém conectar.

## Escopo

- Treino descartado por ausência de canal fica em estado persistido de não sincronizado,
  distinguível de erro de envio (reuso de `NAO_SINCRONIZADO` ou estado novo: Q1).
- Ao conectar o canal (Garmin ou intervals.icu), os treinos nesse estado, de plano aprovado, são
  reenviados uma única vez pelo caminho de push existente. O disparador é a Q2; a recomendação é o
  evento de conexão, sem reabrir a invariante do scheduler.

## Fora de escopo

- Não altera o fluxo de push bem-sucedido nem o retry existente dos três estados atuais.
- Não cria canal novo nem muda a integração com os provedores Garmin/intervals.icu (o ponto de
  ativação da conexão pode só publicar o disparador da Q2).
- Não mexe no app do treinador: o chip existente já distingue "Não conectado" e "Envio pendente".
- Não expõe o estado ao atleta (Q3).
- Sem backfill dos treinos nunca enviados.
- Convite para conectar o canal na aprovação do plano (handoff, seção 8): **candidata a Gate 3**,
  fora desta change em qualquer caso (Q4).

## Critérios de aceite

- **A1.** Aprovação sem canal conectado deixa estado persistido de não sincronizado, em vez de só log.
- **A2.** Ao conectar o canal, os treinos nesse estado são reenviados.
- **A3.** Os três estados de retry atuais seguem funcionando como hoje.
- **A4.** O reenvio é idempotente: não duplica treino no provedor.
- **A5.** Estado distinguível de erro temporário na leitura do treino.

Critérios de produto do handoff HND-push-sem-canal-20261220 (seção 4; lá numerados A1 a A5,
renumerados aqui para não colidir):

- **A6** (HND A1). Aprovação sem canal conectado deixa o treino em estado persistido de não
  sincronizado, distinguível de `ERRO_TEMPORARIO` (e dos demais estados de retry). Verifica-se com o
  cenário de aprovação sem canal, asserindo o estado em banco.
- **A7** (HND A2). Ao conectar o canal, os treinos nesse estado são reenviados uma única vez e o
  estado atualiza, **nos dois canais**. Verifica-se com um cenário por canal: conexão Garmin e conexão
  intervals.icu.
- **A8** (HND A3). O retry dos três estados atuais segue igual, e treino em processamento
  (`SINCRONIZANDO`) não é reenviado: a invariante do repositório (`TreinoPlanejadoRepository.java:223-230`)
  é preservada. Verifica-se com o cenário de retry e um de concorrência (conexão chegando enquanto o
  listener processa o mesmo plano).
- **A9** (HND A4). A spec declara quem vê o estado: o treinador, pelo chip existente (sem mudança de
  tela); o atleta não vê nesta change, salvo texto definido na Q3. Verifica-se conferindo que nenhum
  DTO do atleta passa a expor `statusSincronizacao` e que o teste do chip continua cobrindo
  `NAO_SINCRONIZADO`.
- **A10** (HND A5). A leitura pós-deploy fica registrada: treinos `NAO_SINCRONIZADO` que viraram
  `SINCRONIZADO` ao conectar, e treinos aprovados sem canal no momento da aprovação, comparados com 17
  de 40 e 12 de 17 (2026-12-20). A leitura e as consultas ficam na `## Validação pós-deploy` do
  `tasks.md`.

## Cenários negativos

- **N1.** Sem canal e sem conectar depois: o treino não é marcado como sincronizado.
- **N2.** Canal conectado, mas push falha: o estado vai para retry existente, não para o novo estado.
- **N3.** Vários treinos pendentes ao conectar: cada um é reenviado uma única vez.
- **N4.** Plano não aprovado: não é enviado nem marcado (predicado de aprovação preservado).
- **N5.** Desconexão no meio do lote: nenhum treino fica marcado como enviado sem sucesso.
- **N6.** Conexão chega enquanto o listener processa o mesmo plano: nenhum treino é empurrado duas
  vezes e nenhum fica preso em `SINCRONIZANDO` (A8).
- **N7.** Reconectar de novo (segundo evento de conexão) não reenvia treino já `SINCRONIZADO`.

## Métrica de sucesso

Do handoff (seção 3), medida depois do deploy:

- treinos `NAO_SINCRONIZADO` de plano aprovado que viram `SINCRONIZADO` depois da conexão do canal
  (baseline: 17 `NAO_SINCRONIZADO` de 40 planejados, 90 dias até 2026-12-20);
- treinos aprovados sem canal no momento da aprovação (baseline: 12 dos 17 são de atletas sem
  integração ativa). Este número não cai com esta change — só com a proposta derivada (seção 8); é
  acompanhado para separar o que o reenvio alcança do que não alcança.

O gap não fecha no merge: fecha com a leitura pós-deploy (5.1).

## Open Questions & Assumptions

Do handoff, seção 7. Nenhuma vira critério de aceite: cada resposta muda o texto dos critérios
acima, não os substitui.

- **Q1. Reusar `NAO_SINCRONIZADO` ou criar estado novo?** (fundador) Recomendação do CPO: reusar;
  estado novo só se a leitura precisar separar "nunca tentado" de "tentado sem canal", o que hoje
  ninguém pede. Substitui a antiga decisão 0.2. Se reusar: sem migration e A1/A6 se cumprem pelo
  default (`TreinoPlanejado.java:162`), restando garantir que o descarte não mude o estado; se criar:
  migration aditiva e o chip precisa do valor novo.
- **Q2. Quem dispara o reenvio:** evento de conexão do canal ou varredura do scheduler? (fundador/DoR)
  Recomendação do CPO: **evento de conexão**; a varredura de `NAO_SINCRONIZADO` é proibida pela
  invariante do repositório e teria de ser reaberta com critério.
- **Q3. O atleta passa a ver o estado** ("ainda não enviado ao relógio")? (fundador) Recomendação do
  CPO: não nesta change; o treinador já vê. Aviso ao atleta é a proposta derivada.
- **Q4. Fora do DoR.** A proposta derivada (handoff, seção 8: convite para conectar o canal na
  aprovação) vira candidata a Gate 3? Decisão de roadmap; não entra nesta change em nenhum caso e o
  DoR não espera por ela.

Premissas:

- **P1.** O reenvio reusa `reprocessarPlano` e o claim do processor (transição condicional +
  `@Version`, `IntervalsIcuPushProcessor.java:27`, `:164-174`) com o `externalId` determinístico
  (`IntervalsIcuPushListener.java:58-60`); a idempotência no provedor (A4) vem daí. A confirmar no
  pre-mortem.
- **P2.** O recorte dos 24 `NAO_SINCRONIZADO` da Q1 do handoff é conferido na primeira leitura; não
  muda a baseline 17/40.

## Riscos

- **R1.** O reenvio pode duplicar o push. Mitigação: A4, N3, N6 e N7, com o claim e o `externalId`
  determinístico já existentes no processor (P1); o disparador não varre estado que o listener
  ainda não tocou (A8).
- **R2.** O evento de conexão roda junto com a aprovação do plano (atleta conecta logo depois de
  aprovar). Mitigação: N6 e o teste de concorrência da 1.8.
- **R3.** Reenviar plano antigo: treinos de semanas passadas em `NAO_SINCRONIZADO` (todos `PERDIDO`
  hoje) chegariam ao relógio. A janela do reenvio (só plano vigente/futuro, ou todos) é escolha do
  DoR junto da Q2.

## Rollback

Reverter o PR. Backend; sem migration se a Q1 reusar `NAO_SINCRONIZADO`, migration aditiva se criar
estado novo.
