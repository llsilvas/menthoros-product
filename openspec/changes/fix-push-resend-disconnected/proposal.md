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
- 2026-12-21: revisão de produto (veredito Refine) e pre-mortem parcial (Codex, cota esgotada)
  incorporados: A1/A6 declarado proteção contra regressão sob reuso; janela do reenvio promovida a
  Q5; seleção só de treinos pendentes (A11) e idempotência por canal (A12) viram critérios; achados
  do pre-mortem entram como SUPOSIÇÃO a verificar no DoR (S1, S2). Tamanho e trilha não mudam.
- **Alcance baixo, declarado:** o reenvio resolve 5 dos 17 treinos perdidos (1 atleta com canal);
  os 12 de 3 atletas sem canal dependem da proposta derivada (convite a conectar, handoff seção 8,
  fora desta change). Ver Q6.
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
  *Revisão de 2026-12-21:* se a Q1 reusar `NAO_SINCRONIZADO`, A1 (e A6) já vale hoje pelo default
  (`TreinoPlanejado.java:162` e `:204`): com reuso, A1/A6 é **proteção contra regressão** (o descarte
  não pode passar a mudar o estado), **não entrega**. A entrega desta change é o reenvio (A2/A7,
  A11, A12).
- **A2.** Ao conectar o canal, os treinos nesse estado são reenviados.
- **A3.** Os três estados de retry atuais seguem funcionando como hoje.
- **A4.** O reenvio é idempotente: não duplica treino no provedor. Verificável por canal em A12.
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

Critérios acrescentados na revisão de 2026-12-21 (achados 5 e 6 do pre-mortem, ver S1 e S2):

- **A11.** O reenvio ao conectar seleciona **só** treinos de plano aprovado no estado pendente
  (decidido na Q1) e dentro da janela decidida na Q5; treino `SINCRONIZADO`, `SINCRONIZADO_PARCIAL`,
  `SINCRONIZANDO` ou em estado de retry do mesmo plano não é reenviado. Verifica-se com o cenário de
  plano misto (N8): um treino `SINCRONIZADO` e um `NAO_SINCRONIZADO` no mesmo plano, conexão do canal,
  só o segundo gera chamada ao provedor.
- **A12.** Idempotência verificada **por canal**: no intervals.icu, reenviar o mesmo treino usa o
  mesmo `externalId` determinístico (upsert, `IntervalsIcuPushListener.java:58-60`) e não cria
  segundo evento; no Garmin, reenviar o mesmo treino não cria segundo workout no dispositivo, pela
  chave que o DoR identificar para o Garmin (S2). Verifica-se com um cenário por canal: dois
  reenvios do mesmo treino, uma única criação no provedor (mock do adapter).

## Cenários negativos

- **N1.** Sem canal e sem conectar depois: o treino não é marcado como sincronizado.
- **N2.** Canal conectado, mas push falha: o estado vai para retry existente, não para o novo estado.
- **N3.** Vários treinos pendentes ao conectar: cada um é reenviado uma única vez.
- **N4.** Plano não aprovado: não é enviado nem marcado (predicado de aprovação preservado).
- **N5.** Desconexão no meio do lote: nenhum treino fica marcado como enviado sem sucesso.
- **N6.** Conexão chega enquanto o listener processa o mesmo plano: nenhum treino é empurrado duas
  vezes e nenhum fica preso em `SINCRONIZANDO` (A8).
- **N7.** Reconectar de novo (segundo evento de conexão) não reenvia treino já `SINCRONIZADO`.
- **N8.** Plano com treinos mistos (um `SINCRONIZADO`, um `NAO_SINCRONIZADO`): ao conectar, só o
  pendente é reenviado (A11).
- **N9.** Treino pendente fora da janela da Q5: não é reenviado ao conectar.

## Métrica de sucesso

Do handoff (seção 3), medida depois do deploy, **dentro da janela decidida na Q5**:

- treinos `NAO_SINCRONIZADO` de plano aprovado, dentro da janela, que viram `SINCRONIZADO` depois da
  conexão do canal (baseline: 17 `NAO_SINCRONIZADO` de 40 planejados, 90 dias até 2026-12-20). Se a
  Q5 escolher "só vigente/futuro", a baseline dentro da janela é **zero** (os 17 atuais são
  `PERDIDO`, de semanas passadas) e a métrica conta só treinos aprovados depois do deploy; se escolher
  "todos", os 17 entram na contagem;
- treinos aprovados sem canal no momento da aprovação (baseline: 12 dos 17 são de atletas sem
  integração ativa). Este número não cai com esta change — só com a proposta derivada (seção 8); é
  acompanhado para separar o que o reenvio alcança do que não alcança.

Alcance esperado: o reenvio só alcança treinos de atleta que conecta o canal. Na baseline isso é 5
dos 17 (1 atleta); os 12 restantes dependem da proposta derivada (Q6).

O gap não fecha no merge: fecha com a leitura pós-deploy (5.1).

## Open Questions & Assumptions

Do handoff, seção 7. Nenhuma vira critério de aceite: cada resposta muda o texto dos critérios
acima, não os substitui.

- **Q1. Reusar `NAO_SINCRONIZADO` ou criar estado novo?** (fundador) Recomendação do CPO: reusar;
  estado novo só se a leitura precisar separar "nunca tentado" de "tentado sem canal", o que hoje
  ninguém pede. Substitui a antiga decisão 0.2. Se reusar: sem migration e A1/A6 se cumprem pelo
  default (`TreinoPlanejado.java:162`), restando garantir que o descarte não mude o estado (A1/A6
  vira proteção contra regressão, não entrega); se criar: migration aditiva e o chip precisa do
  valor novo.
- **Q2. Quem dispara o reenvio:** evento de conexão do canal ou varredura do scheduler? (DoR
  (engenharia), com ciência do fundador; re-rotulada na revisão de 2026-12-21: é pergunta de desenho)
  Recomendação do CPO: **evento de conexão**; a varredura de `NAO_SINCRONIZADO` é proibida pela
  invariante do repositório e teria de ser reaberta com critério.
- **Q3. O atleta passa a ver o estado** ("ainda não enviado ao relógio")? (fundador) Recomendação do
  CPO: não nesta change; o treinador já vê. Aviso ao atleta é a proposta derivada.
- **Q4. Fora do DoR.** A proposta derivada (handoff, seção 8: convite para conectar o canal na
  aprovação) vira candidata a Gate 3? Decisão de roadmap; não entra nesta change em nenhum caso e o
  DoR não espera por ela.
- **Q5. Janela do reenvio: só treinos de plano vigente/futuro, ou todos os pendentes?** (fundador;
  acrescentada na revisão de 2026-12-21, promovida do R3/task 0.2) Consequência de cada resposta:
  "só vigente/futuro" deixa a métrica de reenvio com baseline zero (os 17 atuais são `PERDIDO`) e o
  efeito só aparece em treinos aprovados depois do deploy; "todos" manda ao relógio treinos de
  semanas passadas. A Métrica de sucesso e a 5.1 medem dentro da janela escolhida.
- **Q6. Olhar esta change junto com a proposta derivada?** (fundador; acrescentada na revisão de
  2026-12-21) Esta change resolve 5 dos 17 treinos perdidos; os 12 de atletas sem canal só se
  resolvem com o convite a conectar (handoff seção 8, Q4). Sugestão: o fundador decide prioridade e
  ordem das duas juntas, para não ler o alcance baixo desta como falha dela.

Premissas:

- **P1.** O reenvio reusa `reprocessarPlano` e o claim do processor (transição condicional +
  `@Version`, `IntervalsIcuPushProcessor.java:27`, `:164-174`) com o `externalId` determinístico
  (`IntervalsIcuPushListener.java:58-60`); a idempotência no provedor (A4) vem daí no intervals.icu.
  No Garmin, ver S2. A confirmar no DoR (A12).
- **S1. SUPOSIÇÃO a verificar no DoR** (pre-mortem Codex parcial, 2026-12-21): o claim do processor
  impede envios simultâneos do mesmo treino, mas não impede reenviar um treino já sincronizado se o
  reenvio reutilizar o envio do plano inteiro (`reprocessarPlano` itera todos os treinos do plano).
  O reenvio ao conectar poderia alcançar treinos além dos pendentes. Coberto por A11/N8.
- **S2. SUPOSIÇÃO a verificar no DoR** (pre-mortem Codex parcial, 2026-12-21): o Garmin não usaria
  o `externalId` como chave de deduplicação (só o intervals.icu, `IntervalsIcuPushListener.java:58-60`);
  reenviar pelo Garmin poderia criar workout duplicado no dispositivo. Coberto por A12 e R4.
- **P2.** O recorte dos 24 `NAO_SINCRONIZADO` da Q1 do handoff é conferido na primeira leitura; não
  muda a baseline 17/40.

## Riscos

- **R1.** O reenvio pode duplicar o push. Mitigação: A4, N3, N6 e N7, com o claim e o `externalId`
  determinístico já existentes no processor (P1); o disparador não varre estado que o listener
  ainda não tocou (A8).
- **R2.** O evento de conexão roda junto com a aprovação do plano (atleta conecta logo depois de
  aprovar). Mitigação: N6 e o teste de concorrência da 1.8.
- **R3.** Reenviar plano antigo: treinos de semanas passadas em `NAO_SINCRONIZADO` (todos `PERDIDO`
  hoje) chegariam ao relógio. A janela do reenvio é a Q5 (fundador); N9 cobre o corte.
- **R4.** Duplicata no Garmin se ele não deduplicar por `externalId` (S2). Mitigação: A12 com cenário
  próprio do Garmin; se o DoR confirmar S2, o reenvio só chama o Garmin para treino sem id de workout
  armazenado (ou atualiza pelo id armazenado), decidido no DoR.
- **R5.** O reenvio alcançar treinos já sincronizados do mesmo plano (S1). Mitigação: A11/N8 — a
  seleção filtra pelo estado pendente e pela janela antes de chamar o envio.

## Rollback

Reverter o PR. Backend; sem migration se a Q1 reusar `NAO_SINCRONIZADO`, migration aditiva se criar
estado novo.
