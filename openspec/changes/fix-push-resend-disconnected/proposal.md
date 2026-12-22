# Proposal: fix-push-resend-disconnected

**Tamanho:** M · **Trilha:** Full (backend; evento novo publicado nos dois pontos de ativação do
canal, listener que reenvia o plano inteiro por plano selecionado, query de seleção nova, update
pontual da conexão no fim do lote (R12, também no caminho da aprovação) e invariante do scheduler
preservada; sem migration: a Q1 reusa `NAO_SINCRONIZADO`. Subiu de S para M no DoR de 2026-12-22,
pelo R12 e pelos dois pontos de publicação)
**Decisões:** HND-decisoes-onda-atleta-20261221 (Q1 a Q6); DoR 2026-12-22 (pacote do push, fundador:
S1/R6, R10/Q5, S2, R7, R8/R9, R11, R12, tamanho); **DoR 2026-12-22, fechamento: passada do Codex
dispensada pelo fundador em 2026-12-22 (Codex no limite de uso)**; spec-reviewer x2 READY sobre
`42a953ec`, gaps comuns corrigidos (R13, banco real nos testes, 0.4 → 5.0)
**Iniciativa:** INI-17
**Gaps:** GAP-147
**Evidências:** EV-20261205-273, EV-20261205-287, EV-20261205-340,
HND-push-sem-canal-20261220 (adendo do CPO de 2026-12-20,
`menthoros-brain/10-Product/Engineering Handoffs/INI-17/HND-push-sem-canal-20261220.md`),
HND-decisoes-onda-atleta-20261221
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
- **2026-12-21: Open Questions de fundador decididas** (fundador, HND-decisoes-onda-atleta-20261221,
  seção 9): Q1 reusar `NAO_SINCRONIZADO`; Q2 evento de conexão do canal; Q3 o atleta não vê o
  estado; Q4 derivada D6 candidata a Gate 3; Q5 reenvio só de plano vigente/futuro; Q6 ordem e
  prioridade desta change decididas junto com a D6. S1 e S2 seguem SUPOSIÇÃO a verificar no DoR. A
  change aguarda o DoR (`/menthoros-workflow:implement init`); `IMPLEMENTATION_AUTHORIZATION`
  continua `NOT_GRANTED`.
- 2026-12-21: **pre-mortem completo** (Codex, trilha Full), achados conferidos em backend
  `4596100` e incorporados em Riscos e mitigações (R6 a R12). S1 tem evidência a favor no código; S2,
  na forma original, tem evidência contra (o Garmin atualiza pelo id armazenado) e fica restrita à
  resposta perdida. As duas seguem SUPOSIÇÃO a fechar no DoR, como decidido.
- **Ordem e prioridade atreladas à D6 (Q6):** a posição desta change na onda (7º) e a prioridade
  ficam para ser decididas junto com a derivada D6 (convite para conectar o canal na aprovação),
  que é só candidata a Gate 3, sem change aberta. Essa decisão conjunta ainda não foi tomada.
- **Alcance baixo, declarado:** com a Q5 = só vigente/futuro, o reenvio **não** alcança nenhum dos
  17 treinos `NAO_SINCRONIZADO` da baseline (todos `PERDIDO`, de semanas passadas): nem os 5 do
  atleta com canal nem os 12 de 3 atletas sem canal. O efeito só aparece em treinos aprovados depois
  do deploy. A leitura anterior ("resolve 5 dos 17") valia só para a janela "todos". Os atletas sem
  canal dependem da D6 (fora desta change). Ver Q5 e Q6.
- **2026-12-22: DoR, pacote do push decidido** (fundador; fecha as tasks 0.5 e 0.6; linhas
  reconferidas em backend `develop` `621e6fd`). (1) S1/R6: o evento de conexão chama
  `reprocessarPlano` (`IntervalsIcuPushListener.java:87`) sem alteração, com o plano inteiro, para
  cada plano selecionado; R6 eliminado. (2) R10/Q5: seleção por tenant + atleta +
  `reviewStatus = APROVADO` + ao menos um treino `NAO_SINCRONIZADO` + `semanaFim >= hoje`. (3) S2
  confirmado. (4) R7: publicação dentro das transações de ativação. (5) R8/R9 e (6) R11: limites
  declarados. (7) R12 corrigido nesta change por update pontual da conexão. (8) Tamanho S → M.
  A11/N8 reescritos (o `SINCRONIZADO` do plano é reenviado como update, não fica de fora). A 0.4
  (recorte 17/40) segue aberta. **Achado do DoR decidido no mesmo dia (task 0.7):** o `EXISTS` da
  seleção conta só treino exportável (`tipoTreino <> DESCANSO`); N7 inalterado. Ver R10.
- **2026-12-22: DoR READY** (spec-reviewer x2 sobre `42a953ec`, só Minor; passada do Codex
  dispensada pelo fundador, Codex no limite de uso). Gaps apontados pelos dois revisores corrigidos:
  (a) troca de canal com id gravado pelo outro canal, conferida em `621e6fd` — risco novo **R13**,
  mitigado nas tasks 1.13/2.7, com resíduo de produto reportado ao fundador; (b) testes 1.8, 1.11 e
  1.12 em PostgreSQL real (`AbstractIntegrationTest`, Testcontainers); (c) a 0.4 virou a 5.0,
  pré-condição da leitura pós-deploy. Minors com destino no `tasks.md` (linha de DoR). O "hoje" da
  seleção é o do fuso do atleta (`AtletaHojeResolver`), não o do servidor.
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
treinos hoje** (recorte não declarado; pode ser a tabela inteira, sem janela). *Alinhado com a
medição de 2026-12-21* (HND-decisoes-onda-atleta-20261221, seções 9 e 13): no banco, **47
planejados, 24 `NAO_SINCRONIZADO` e 17 nos últimos 90 dias** — os dois números não se contradizem:
24 é o total, 17 é o recorte de 90 dias. A baseline da leitura pós-deploy segue **17 de 40 (90
dias)**; a primeira leitura do DoR confere o recorte 17/40 contra 47/24/17 (se o 40 de 90 dias e o
47 total batem no mesmo critério de recorte) — task 0.4.

Consequência (E5): o plano aparece aprovado no app e não chega ao relógio, sem recuperação posterior
nem quando o atleta conecta o dispositivo. Com a Q5 (só vigente/futuro), o reenvio ao conectar
resolve treinos aprovados a partir do deploy; os 17 da baseline (5 do atleta com canal, 12 de atletas
sem integração) são de semanas passadas e ficam fora.

## Escopo

- Treino descartado por ausência de canal fica em estado persistido de não sincronizado,
  distinguível de erro de envio: **`NAO_SINCRONIZADO`, reusado** (Q1, decidida). Sem valor novo no
  enum e sem migration.
- Ao conectar o canal (Garmin ou intervals.icu), os treinos `NAO_SINCRONIZADO` de plano aprovado
  **vigente ou futuro** (Q5) são reenviados uma única vez pelo caminho de push existente. O
  disparador é o **evento de conexão do canal** (Q2, decidida); a varredura do scheduler segue
  proibida pela invariante do repositório. *DoR 2026-12-22:* o reenvio é por **plano**: para cada
  plano selecionado (R10), `reprocessarPlano` roda sem alteração sobre o plano inteiro; os treinos
  já sincronizados do plano saem como update pelo id armazenado, o mesmo caminho de toda
  reaprovação (S1, R6).
- *DoR 2026-12-22 (R12):* o fim do lote de `reprocessarPlano` deixa de salvar a entidade da conexão
  inteira e passa a gravar só `ultima_sincronizacao`/`last_sync_error`, condicionado à conexão
  ainda ativa. Vale para o reenvio e para o caminho da aprovação.

## Fora de escopo

- Não altera o fluxo de push bem-sucedido nem o retry existente dos três estados atuais, exceto a
  gravação da conexão no fim do lote (R12, decidida no DoR de 2026-12-22).
- Não cria canal novo nem muda a integração com os provedores Garmin/intervals.icu (o ponto de
  ativação da conexão pode só publicar o disparador da Q2). *Exceção do DoR de 2026-12-22 (R13):* o
  id armazenado recusado com 403 (ou workout Garmin que não é do Menthoros) passa a seguir para a
  criação, como o 404 já segue (task 2.7).
- Não mexe no app do treinador: o chip existente já distingue "Não conectado" e "Envio pendente".
- Não expõe o estado ao atleta (Q3, decidida: o atleta não vê nesta change).
- Sem backfill dos treinos nunca enviados; treino de plano passado não é reenviado (Q5).
- Convite para conectar o canal na aprovação do plano (handoff, seção 8): derivada **D6, candidata a
  Gate 3 (T2), sem change aberta** (Q4, decidida).

## Critérios de aceite

- **A1.** Aprovação sem canal conectado deixa o treino em `NAO_SINCRONIZADO` persistido, em vez de só
  log. Com a Q1 decidida (reuso), A1 (e A6) já vale hoje pelo default (`TreinoPlanejado.java:162` e
  `:204`): A1/A6 é **proteção contra regressão** (o descarte não pode passar a mudar o estado),
  **não entrega**. A entrega desta change é o reenvio (A2/A7, A11, A12).
- **A2.** Ao conectar o canal, os treinos `NAO_SINCRONIZADO` de plano aprovado vigente ou futuro são
  reenviados, disparados pelo evento de conexão.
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
  tela); o atleta não vê nesta change (Q3, decidida). Verifica-se conferindo que nenhum
  DTO do atleta passa a expor `statusSincronizacao` e que o teste do chip continua cobrindo
  `NAO_SINCRONIZADO`.
- **A10** (HND A5). A leitura pós-deploy fica registrada: treinos `NAO_SINCRONIZADO` que viraram
  `SINCRONIZADO` ao conectar, e treinos aprovados sem canal no momento da aprovação, comparados com 17
  de 40 e 12 de 17 (2026-12-20). Com a Q5 = só vigente/futuro, a comparação do reenvio com 17/40 é
  só de contexto: a baseline dentro da janela é zero e o reenvio conta só treino aprovado depois do
  deploy. A leitura e as consultas ficam na `## Validação pós-deploy` do `tasks.md`.

Critérios acrescentados na revisão de 2026-12-21 (achados 5 e 6 do pre-mortem, ver S1 e S2):

- **A11.** *Reescrito no DoR de 2026-12-22 (S1/R6, decisão do fundador).* A seleção do reenvio é
  **por plano**: entra o plano do atleta (tenant + atleta) com `reviewStatus = APROVADO`,
  `semanaFim >= hoje` (Q5) e ao menos um treino `NAO_SINCRONIZADO` exportável (`tipoTreino <>
  DESCANSO`, task 0.7); plano sem treino pendente, só com DESCANSO pendente, fora da janela ou não
  aprovado não é reenviado. O plano selecionado vai inteiro para `reprocessarPlano`:
  o treino `NAO_SINCRONIZADO` é criado no provedor; o `SINCRONIZADO` do mesmo plano é reenviado como
  **update pelo id armazenado** (sem segunda criação) e **não é removido** pela reconciliação de
  órfãos. Verifica-se com o cenário de plano misto (N8): um `SINCRONIZADO` com id gravado e um
  `NAO_SINCRONIZADO`, conexão do canal, uma criação (o pendente), um update (o sincronizado) e
  nenhuma remoção do sincronizado.
- **A12.** Idempotência verificada **por canal**, *no recorte decidido no DoR de 2026-12-22
  (R8/R9)*: o segundo envio de um treino **com id gravado** não cria segundo item no provedor. No
  intervals.icu, com `eventId` gravado, atualiza por ele (mesmo `externalId` determinístico,
  `IntervalsIcuPushListener.java:58-60`); no Garmin, atualiza pelo workout id armazenado
  (`GarminTrainingAdapter.java:121-130`). Verifica-se com um cenário por canal: dois envios do mesmo
  treino, uma única criação no provedor (mock do adapter). A duplicata por resposta perdida (id não
  gravado) fica fora do A12, como limite declarado (R8, R9): já existe hoje no envio da aprovação.
- **A13.** *Acrescentado no DoR de 2026-12-22 (R12).* Conexão revogada durante o lote continua
  revogada: o fim do lote de `reprocessarPlano` não reativa nem regrava credenciais da conexão; só
  atualiza `ultima_sincronizacao`/`last_sync_error` se ela ainda estiver ativa. Vale no reenvio e na
  aprovação. Verifica-se com o cenário N5 ampliado.

## Cenários negativos

- **N1.** Sem canal e sem conectar depois: o treino não é marcado como sincronizado.
- **N2.** Canal conectado, mas push falha: o estado vai para retry existente, não para o novo estado.
- **N3.** Vários treinos pendentes ao conectar: cada um é reenviado uma única vez.
- **N4.** Plano não aprovado: não é enviado nem marcado (predicado de aprovação preservado).
- **N5.** Desconexão no meio do lote: nenhum treino fica marcado como enviado sem sucesso. *Ampliado
  no DoR de 2026-12-22 (R12, A13):* e a conexão revogada durante o lote continua revogada depois
  dele (`ativo = false`, credenciais zeradas).
- **N6.** Conexão chega enquanto o listener processa o mesmo plano: nenhum treino é empurrado duas
  vezes e nenhum fica preso em `SINCRONIZANDO` (A8).
- **N7.** Reconectar de novo (segundo evento de conexão) não reenvia treino já `SINCRONIZADO`.
  *DoR 2026-12-22:* vale quando o plano não tem mais treino `NAO_SINCRONIZADO` (não é selecionado);
  se o plano ainda tiver um pendente, os `SINCRONIZADO` saem como update pelo id (A11). *Task 0.7
  (2026-12-22):* DESCANSO em `NAO_SINCRONIZADO` não conta como pendente; o plano só com ele não é
  selecionado. Ver R10.
- **N8.** Plano com treinos mistos (um `SINCRONIZADO`, um `NAO_SINCRONIZADO` exportável): ao conectar, o
  pendente é criado, o sincronizado é atualizado pelo id armazenado e nenhum dos dois é removido pela
  reconciliação de órfãos (A11, R6). *Reescrito no DoR de 2026-12-22.*
- **N9.** Treino `NAO_SINCRONIZADO` de plano passado (fora da janela vigente/futuro da Q5): não é
  reenviado ao conectar.

## Métrica de sucesso

Do handoff (seção 3), medida depois do deploy, **dentro da janela da Q5 (só plano vigente/futuro)**:

- treinos `NAO_SINCRONIZADO` de plano aprovado vigente ou futuro que viram `SINCRONIZADO` depois da
  conexão do canal. **Baseline dentro da janela: zero** (os 17 `NAO_SINCRONIZADO` de 40 planejados,
  90 dias até 2026-12-20, são todos `PERDIDO`, de semanas passadas, e ficam fora da janela); a
  métrica conta só treinos aprovados depois do deploy. Não há limiar numérico declarado: o efeito é
  "> 0 reenvios bem-sucedidos" se algum atleta conectar o canal com plano vigente/futuro pendente, e
  pode ficar sem ocorrência na janela de 30 dias se nenhum atleta conectar (o evento depende da D6
  para ganhar volume);
- treinos aprovados sem canal no momento da aprovação (baseline: 12 dos 17 são de atletas sem
  integração ativa). Este número não cai com esta change — só com a proposta derivada (seção 8); é
  acompanhado para separar o que o reenvio alcança do que não alcança.

Alcance esperado: o reenvio só alcança treinos de plano vigente/futuro de atleta que conecta o canal.
Na baseline isso é zero (Q5); os 5 do atleta com canal e os 12 dos atletas sem canal são de semanas
passadas. O volume futuro depende de atletas conectarem, o que é o objeto da D6 (Q6).

O gap não fecha no merge: fecha com a leitura pós-deploy (5.1).

## Open Questions & Assumptions

Do handoff, seção 7. Nenhuma vira critério de aceite: cada resposta muda o texto dos critérios
acima, não os substitui. Todas decididas em 2026-12-21 (HND-decisoes-onda-atleta-20261221, seção 9),
iguais à recomendação do CPO.

- **Q1. Reusar `NAO_SINCRONIZADO` ou criar estado novo?** (fundador) Recomendação do CPO: reusar;
  estado novo só se a leitura precisar separar "nunca tentado" de "tentado sem canal", o que hoje
  ninguém pede. Substitui a antiga decisão 0.2. Se reusar: sem migration e A1/A6 se cumprem pelo
  default (`TreinoPlanejado.java:162`), restando garantir que o descarte não mude o estado (A1/A6
  vira proteção contra regressão, não entrega); se criar: migration aditiva e o chip precisa do
  valor novo.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** reusar
  `NAO_SINCRONIZADO`. Sem migration; A1/A6 é proteção contra regressão.
- **Q2. Quem dispara o reenvio:** evento de conexão do canal ou varredura do scheduler? (DoR
  (engenharia), com ciência do fundador; re-rotulada na revisão de 2026-12-21: é pergunta de desenho)
  Recomendação do CPO: **evento de conexão**; a varredura de `NAO_SINCRONIZADO` é proibida pela
  invariante do repositório e teria de ser reaberta com critério.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** disparo pelo evento de
  conexão do canal; a varredura do scheduler é proibida pela invariante do repositório (conferida em
  backend `4596100`: `TreinoPlanejadoRepository.java:223-230`, `IntervalsIcuRetrySchedulerImpl.java:32-37`).
- **Q3. O atleta passa a ver o estado** ("ainda não enviado ao relógio")? (fundador) Recomendação do
  CPO: não nesta change; o treinador já vê. Aviso ao atleta é a proposta derivada.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** o atleta não vê o estado
  nesta change.
- **Q4. Fora do DoR.** A proposta derivada (handoff, seção 8: convite para conectar o canal na
  aprovação) vira candidata a Gate 3? Decisão de roadmap; não entra nesta change em nenhum caso e o
  DoR não espera por ela.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** derivada **D6** (convite
  para conectar o canal na aprovação), candidata a Gate 3 (T2), sem change aberta.
- **Q5. Janela do reenvio: só treinos de plano vigente/futuro, ou todos os pendentes?** (fundador;
  acrescentada na revisão de 2026-12-21, promovida do R3/task 0.2) Consequência de cada resposta:
  "só vigente/futuro" deixa a métrica de reenvio com baseline zero (os 17 atuais são `PERDIDO`) e o
  efeito só aparece em treinos aprovados depois do deploy; "todos" manda ao relógio treinos de
  semanas passadas. A Métrica de sucesso e a 5.1 medem dentro da janela escolhida.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221, F3):** reenvio só de plano
  vigente/futuro. Consequência aceita: baseline de reenvio zero (os 17 atuais são `PERDIDO`).
  *Pendente para o DoR (não decidido pelo fundador):* o predicado exato de "vigente" — pela semana do
  plano (`PlanoSemanal.semanaFim >= hoje`) ou pelo dia do treino (`data_treino >= hoje`), isto é, se
  treino de dia já passado da semana vigente é reenviado ao relógio.
  **Predicado fixado no DoR de 2026-12-22 (fundador, pacote do push; task 0.5):** pela semana do
  plano, `PlanoSemanal.semanaFim >= hoje`, avaliado por plano. Consequência: treino de dia já passado
  da semana vigente vai junto, porque o reenvio é do plano inteiro (S1). Seleção completa em R10;
  o treino pendente que seleciona o plano precisa ser exportável (task 0.7, 2026-12-22).
- **Q6. Olhar esta change junto com a proposta derivada?** (fundador; acrescentada na revisão de
  2026-12-21) Esta change resolveria 5 dos 17 treinos perdidos na janela "todos" (zero com a Q5
  decidida); os 12 de atletas sem canal só se
  resolvem com o convite a conectar (handoff seção 8, Q4). Sugestão: o fundador decide prioridade e
  ordem das duas juntas, para não ler o alcance baixo desta como falha dela.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221, F4):** decidir a ordem e a
  prioridade desta change junto com a derivada D6. Não é critério de aceite: é decisão de
  priorização. A decisão conjunta em si ainda não foi tomada (ver Status).

Premissas:

- **P1.** O reenvio reusa `reprocessarPlano` e o claim do processor (transição condicional +
  `@Version`, `IntervalsIcuPushProcessor.java:27`, `:164-174`) com o `externalId` determinístico
  (`IntervalsIcuPushListener.java:58-60`); a idempotência (A4) vem daí no intervals.icu. No Garmin,
  ver S2. A confirmar no DoR (A12). *Correção do pre-mortem de 2026-12-21:* a idempotência é do
  adapter, não do provedor: a API do intervals.icu não deduplica por `external_id`
  (`IntervalsIcuAdapter.java:163-166`); sem `eventId` gravado, o adapter consulta ±7 dias e depois
  cria (`:74-78`), não é operação atômica (R9).
- **S1. SUPOSIÇÃO a verificar no DoR** (pre-mortem Codex parcial, 2026-12-21; mantida como suposição
  pelo fundador, HND-decisoes-onda-atleta-20261221): o claim do processor
  impede envios simultâneos do mesmo treino, mas não impede reenviar um treino já sincronizado se o
  reenvio reutilizar o envio do plano inteiro (`reprocessarPlano` itera todos os treinos do plano).
  O reenvio ao conectar poderia alcançar treinos além dos pendentes. Coberto por A11/N8.
  *Pre-mortem completo (Codex, 2026-12-21), conferido em `4596100`:* evidência **a favor** —
  `reprocessarPlano` carrega todos os treinos do plano (`IntervalsIcuPushListener.java:102`) e o claim
  só recusa `SINCRONIZANDO` em andamento, não `SINCRONIZADO` (`IntervalsIcuPushProcessor.java:217-222`).
  Filtrar a lista antes do envio, por sua vez, quebra a reconciliação de órfãos (R6). Fecha no DoR.
  **Fechada no DoR de 2026-12-22 (fundador, pacote do push):** confirmada e aceita como desenho. O
  evento de conexão chama `reprocessarPlano` (`IntervalsIcuPushListener.java:87`, backend `621e6fd`)
  **sem alteração**, com o plano inteiro, para cada plano selecionado (R10); nada de variante só com
  pendentes. Os treinos já sincronizados saem como update pelo id armazenado, o mesmo caminho de toda
  reaprovação. A11/N8 reescritos de acordo.
- **S2. SUPOSIÇÃO a verificar no DoR** (pre-mortem Codex parcial, 2026-12-21; mantida como suposição
  pelo fundador, HND-decisoes-onda-atleta-20261221): o Garmin não usaria
  o `externalId` como chave de deduplicação (só o intervals.icu, `IntervalsIcuPushListener.java:58-60`);
  reenviar pelo Garmin poderia criar workout duplicado no dispositivo. Coberto por A12 e R4.
  *Pre-mortem completo (Codex, 2026-12-21), conferido em `4596100`:* evidência **contra** na forma
  original — o processor lê o `externalId` do treino como id numérico (`IntervalsIcuPushProcessor.java:245-246`)
  e o Garmin atualiza o workout por esse id (`GarminTrainingAdapter.java:121-130`); só cria quando não
  há id armazenado (`:122-123`, `:155`). A duplicata resta no caso de resposta perdida ou falha
  parcial (R8). Fecha no DoR.
  **Fechada no DoR de 2026-12-22 (fundador, pacote do push), como confirmada:** o Garmin
  atualiza pelo id armazenado (`GarminTrainingAdapter.java:121-130`, reconferido em `621e6fd`) e o
  intervals.icu deduplica no adapter (`IntervalsIcuAdapter.java:160-166`). A duplicata por resposta
  perdida fica como limite declarado (R8, R9).
- **P2.** Medição de 2026-12-21: 47 planejados, 24 `NAO_SINCRONIZADO` (total) e 17 nos últimos 90
  dias. A conferência do recorte 17/40 contra 47/24/17 (antiga task 0.4) foi movida no DoR de
  2026-12-22 para a 5.0, pré-condição da leitura pós-deploy; não muda a baseline 17/40.

## Riscos e mitigações

- **R1.** O reenvio pode duplicar o push. Mitigação: A4, N3, N6 e N7, com o claim e o `externalId`
  determinístico já existentes no processor (P1); o disparador não varre estado que o listener
  ainda não tocou (A8).
- **R2.** O evento de conexão roda junto com a aprovação do plano (atleta conecta logo depois de
  aprovar). Mitigação: N6 e o teste de concorrência da 1.8.
- **R3.** Reenviar plano antigo: treinos de semanas passadas em `NAO_SINCRONIZADO` (todos `PERDIDO`
  hoje) chegariam ao relógio. Mitigado pela Q5 (decidida: só vigente/futuro); N9 cobre o corte.
- **R4.** Duplicata no Garmin se ele não deduplicar por `externalId` (S2). Mitigação: A12 com cenário
  próprio do Garmin; se o DoR confirmar S2, o reenvio só chama o Garmin para treino sem id de workout
  armazenado (ou atualiza pelo id armazenado), decidido no DoR.
  *DoR 2026-12-22:* S2 confirmada; com id armazenado o Garmin atualiza. Resta a resposta perdida (R8).
- **R5.** O reenvio alcançar treinos já sincronizados do mesmo plano (S1). Mitigação: A11/N8 — a
  seleção filtra pelo estado pendente e pela janela antes de chamar o envio. Ver R6: filtrar a lista
  de entrada sozinho não basta; e a condição `NAO_SINCRONIZADO` precisa ser revalidada no claim, pois
  outro worker pode concluir entre a seleção e o claim (`IntervalsIcuPushProcessor.java:217-222`).
  *DoR 2026-12-22 (fundador):* aceito como comportamento, não mitigado. O plano selecionado vai
  inteiro e os sincronizados saem como update pelo id, igual à reaprovação; a seleção é por plano
  (R10), não por treino. O claim segue impedindo envio simultâneo do mesmo treino (N6).

Achados do pre-mortem completo (fonte: pre-mortem Codex 2026-12-21; cada um conferido em backend
`origin/develop` `4596100`):

- **R6. Envio parcial apaga workouts válidos na reconciliação.** Os conjuntos de ids preservados são
  montados só com os treinos processados no lote (`IntervalsIcuPushListener.java:108-121`) e, sem
  falha nem claim perdido, o listener remove do canal o que estiver fora deles na semana inteira
  (`:140-146`); Garmin (`GarminTrainingAdapter.java:104-109`) e intervals.icu
  (`IntervalsIcuAdapter.java:105-114`) apagam os ausentes. Se o reenvio passar só os pendentes, os
  `SINCRONIZADO` do plano viram órfãos e somem do relógio. Mitigação (DoR): separar candidatos a envio
  do conjunto de preservação, ou não reconciliar no reenvio parcial; cenário no 1.9.
  **Eliminado no DoR de 2026-12-22 (fundador):** o reenvio passa o plano inteiro a
  `reprocessarPlano`, sem alteração; os conjuntos de preservação ficam completos e a reconciliação
  não apaga treino `SINCRONIZADO`. Cenário de regressão na 1.9 (plano parcialmente sincronizado,
  nenhum `SINCRONIZADO` removido).
- **R7. Evento publicado fora de transação no Garmin.** `GarminOAuthServiceImpl` não abre transação
  (`:42-46`); quem abre é `GarminConnectionServiceImpl.ativar` (`:42-43`). Um listener
  `AFTER_COMMIT` (`IntervalsIcuPushListener.java:70-71`) não dispara para evento publicado depois que
  `ativar` retornou. Mitigação: publicar dentro de `ativar`; no intervals.icu,
  `exchangeCodeForToken` já é `@Transactional` (`IntervalsIcuOAuthServiceImpl.java:118-120`).
  **Decidido no DoR de 2026-12-22 (fundador):** o evento do Garmin é publicado dentro de
  `GarminConnectionServiceImpl.ativar` (`@Transactional`, `:42-44`; `setAtivo(true)` em `:61`); o do
  intervals.icu, dentro de `exchangeCodeForToken` (`@Transactional`, `:118-120`; `setAtivo(true)` em
  `:174`). Rollback da ativação não dispara o reenvio (listener `AFTER_COMMIT`).
- **R8. Duplicata no Garmin por resposta perdida.** Com id armazenado o Garmin atualiza; sem id
  (workout criado no provedor e id não persistido), cria de novo (`GarminTrainingAdapter.java:122-123`,
  `:155-160`), e a compensação de falha do schedule pode falhar (`:210-215`). Mitigação: A12 cobre
  também resposta perdida e falha parcial, não só dois envios com id gravado.
  **Limite declarado no DoR de 2026-12-22 (fundador):** o A12 testa só o segundo envio com id
  gravado. A duplicata por resposta perdida ou falha parcial não é tratada nesta change; já existe
  hoje no envio da aprovação, e o reenvio não a agrava em natureza.
- **R9. Idempotência do intervals.icu é do adapter, não do provedor.** Sem `eventId` gravado,
  consulta seguida de criação, busca de `external_id` limitada a ±7 dias e API que não deduplica
  (`IntervalsIcuAdapter.java:71-79`, `:160-166`). Mitigação: corrigida a P1; A12 verifica a
  recuperação de resposta perdida, não só a igualdade de `externalId`.
  **Limite declarado no DoR de 2026-12-22 (fundador):** como no R8, a resposta perdida fica fora do
  A12; a busca ±7 dias do adapter segue como está.
- **R10. Seleção pelo caminho reaproveitado não garante aprovação, atleta e janela.** O listener só
  confere a existência do plano (`IntervalsIcuPushListener.java:97-101`); o processor confere
  `revisaoPendente` (`IntervalsIcuPushProcessor.java:225-228`), que não é "plano aprovado"; a query
  existente de plano vigente (`semanaFim >= dataReferencia`) é por tenant, sem atleta
  (`PlanoSemanalRepository.java:267-275`). Mitigação: seleção explícita por tenant + atleta +
  aprovação + `NAO_SINCRONIZADO` + janela da Q5 (predicado na task 0.5).
  **Decidido no DoR de 2026-12-22 (fundador; task 0.5):** query nova de planos, predicado por plano:
  tenant + atleta + `reviewStatus = PlanoReviewStatus.APROVADO` + `semanaFim >= hoje` + existe treino
  do plano em `NAO_SINCRONIZADO`. Forma inspirada em `PlanoSemanalRepository.java:267-275`
  (`reviewStatus` + `semanaFim >= :dataReferencia`, por tenant), acrescentando atleta e o `EXISTS` do
  treino. Conferido em `621e6fd`: "plano aprovado" é `PlanoSemanal.reviewStatus` (`PlanoSemanal.java:99`)
  igual a `APROVADO` (`PlanoReviewStatus.java:10`), o valor que `aprovarTransicao` grava
  (`PlanoReviewServiceImpl.java:117`); plano reaberto volta a `AGUARDANDO_REVISAO`
  (`PlanoSemanal.java:141-143`) e fica fora.
  **Achado do DoR, não decidido (reportado ao fundador em 2026-12-22):** treino não exportável (ex.:
  DESCANSO) nunca sincronizado fica em `NAO_SINCRONIZADO` para sempre — o processor sai sem mutar
  (`IntervalsIcuPushProcessor.java:231-242`) e o default é `NAO_SINCRONIZADO`. Com o predicado
  "ao menos um treino `NAO_SINCRONIZADO`", quase todo plano vigente com dia de descanso é selecionado
  em toda conexão, e os `SINCRONIZADO` dele saem como update. O efeito é idempotente (update pelo id,
  conjuntos completos), mas contradiz o N7 quando o plano só tem descanso pendente. Opções a decidir:
  aceitar e reescrever o N7, ou restringir o `EXISTS` a treino exportável.
  **Decidido em 2026-12-22 (fundador, task 0.7):** restringir o `EXISTS` a treino exportável; N7
  fica como está. Critério do código: `IntervalsIcuWorkoutConverter.converter` (`IntervalsIcuWorkoutConverter.java:84-101`, chamado em `IntervalsIcuPushProcessor.java:230`)
  devolve vazio para `TipoTreino.DESCANSO` (`:88-90`) e quando não sobra step prescritivo
  (`:99-101`). A query replica o primeiro (`tipoTreino <> DESCANSO`); o segundo depende de
  etapas/duração/distância e não cabe no JPQL. Limite declarado: treino não DESCANSO sem conteúdo
  prescritivo ainda seleciona o plano (efeito idempotente, update pelo id).
  **Limite declarado no DoR de 2026-12-22 (Minor de revisor):** treino `NAO_SINCRONIZADO`
  exportável que já é `PERDIDO` ou `REALIZADO` (dia passado da semana vigente) ou que está em
  `revisaoPendente` também seleciona o plano. O primeiro vai ao relógio junto com o plano inteiro
  (consequência já aceita na Q5); o segundo é pulado pelo processor (`EM_REVISAO`,
  `IntervalsIcuPushProcessor.java:225-228`) e o plano volta a ser selecionado na conexão seguinte.
  Efeito idempotente (update pelo id, conjuntos completos); sem filtro novo na query.
  **Fuso do "hoje" (DoR de 2026-12-22):** `semanaFim >= hoje` usa o dia no fuso do atleta,
  `AtletaHojeResolver.hojeDe` (`AtletaHojeResolver.java:34-36`; padrão `America/Sao_Paulo`, sobre o
  `Clock` injetado). O `Clock` do contexto é `systemDefaultZone` (`ClockConfig.java:12-14`) e a JVM
  roda em UTC no Railway: com `LocalDate.now(clock)`, o plano da semana sairia da seleção no domingo
  depois das 21h de Brasília. Task 2.3.
- **R11. "Depois do commit" não é entrega durável.** O executor do push tem fila em memória
  (`IntervalsIcuPushAsyncConfig.java:17-27`); queda entre a ativação e o processamento deixa o treino
  em `NAO_SINCRONIZADO` sem novo gatilho, e dois conflitos seguidos deixam `SINCRONIZANDO`
  (`IntervalsIcuPushProcessor.java:195-198`); nenhum dos dois entra no retry
  (`TreinoPlanejadoRepository.java:236-238`). Mitigação (DoR): aceitar e declarar o limite (nova
  conexão ou nova aprovação reenvia) ou definir recuperação sem ampliar a varredura proibida.
  **Limite declarado no DoR de 2026-12-22 (fundador):** queda entre a conexão e o envio deixa o
  treino pendente até a próxima conexão ou aprovação, que reenviam. Sem varredura no scheduler.
  *DoR 2026-12-22 (Minor):* o `intervalsIcuPushExecutor` não define `RejectedExecutionHandler`
  (`IntervalsIcuPushAsyncConfig.java:18-27`), então fila cheia (4 threads, 100 na fila) rejeita a
  tarefa com o `AbortPolicy` padrão. O reenvio rejeitado cai neste mesmo limite; a task 2.8 confere
  que a rejeição não derruba o callback de conexão.
- **R12. Desconexão durante o lote desfeita pelo save final da conexão.** O listener guarda a
  conexão lida no início e a salva inteira ao fim (`IntervalsIcuPushListener.java:123-134`);
  `IntegracaoExterna` não tem `@Version` nem `@DynamicUpdate` (`IntegracaoExterna.java:76-80`), e a
  revogação zera credenciais e `ativo` (`:118-124`). Um save da instância velha pode reativar a
  conexão revogada. Risco já presente no caminho da aprovação; o reenvio aumenta a exposição.
  Mitigação: N5 também verifica que a desconexão permanece efetiva; atualização pontual dos
  metadados decidida no DoR.
  **Corrigido nesta change (DoR 2026-12-22, fundador):** o `integracaoExternaRepository.save(conexao)`
  do fim do lote (`IntervalsIcuPushListener.java:123-134`, `621e6fd`) vira update pontual de
  `ultima_sincronizacao`/`last_sync_error` com `ativo = true` na condição (`@Modifying`, no padrão de
  `IntegracaoExternaRepository.atualizarStatusSync`, `:151-169`). Query nova: a
  `atualizarUltimaSincronizacao` existente (`:171-185`) serve à fila de pings do Garmin e não ganha a
  condição. Conserta também o caminho da aprovação. Critério A13 e N5 ampliado.

- **R13. Troca de canal: treino `SINCRONIZADO` com id gravado pelo outro canal.** *Achado do DoR de
  2026-12-22 (dois revisores), conferido em backend `621e6fd`.* O canal é exclusivo por atleta:
  conectar o Garmin revoga o intervals.icu (`GarminConnectionServiceImpl.java:65-72`) e o inverso
  (`IntervalsIcuOAuthServiceImpl.java:188-189`). O treino guarda um único `externalId`, sem a
  plataforma dona do id: o processor o lê como número (`IntervalsIcuPushProcessor.java:245-246`) e o
  entrega ao adapter do canal ativo (`WorkoutChannelPorPlataforma.java:43-52`); `exportadoPara`
  acumula as plataformas e não diz de qual é o id (`TreinoPlanejado.java:293-298`). Como o reenvio
  manda o plano inteiro (S1), os `SINCRONIZADO` do plano selecionado saem como update com o id do
  canal anterior. Comportamento real hoje:
  - **intervals.icu → Garmin** (id do evento do intervals.icu no Garmin): `GarminTrainingAdapter.enviar`
    (`:121-133`) faz `GET workout/{id}` (`corpoDeAtualizacao`, `:143-152`) e `PUT`. **404** → cria
    workout novo (seguro). **401** → renova o token e repete, mesmo desfecho. **403/412** → relança;
    vira `ERRO_AUTENTICACAO` com "Autorize o envio de treinos" (`:228`, `:240`), fora do retry
    automático (`TreinoPlanejadoRepository.java:236-238`), e o lote grava "Falha de autenticação" na
    conexão nova (`IntervalsIcuPushListener.java:128-131`) — falso. **400** → `ERRO_VALIDACAO`.
    **5xx/sem status** → `ERRO_TEMPORARIO`, o retry repete o mesmo id até `ERRO_PERMANENTE`. Se o id
    existir na conta do próprio atleta como workout que não é do Menthoros, o `PUT` o sobrescreve
    (improvável: espaços de id distintos).
  - **Garmin → intervals.icu** (workout id do Garmin no intervals.icu): `IntervalsIcuAdapter.push`
    vai direto a `atualizarOuRecriar` (`:71-72`, `:148-158`), `PUT /athlete/{id}/events/{id}`.
    **404** → cria evento (seguro). **401/403** → `ERRO_AUTENTICACAO` (`:193-195`), mesmo efeito do
    caso acima. **422** → `ERRO_VALIDACAO`. **Outros** → `ERRO_TEMPORARIO`. Evento do próprio atleta
    com o mesmo número seria sobrescrito (improvável).
  Qual status o provedor devolve para id alheio não é verificável no código. Não é seguro como está:
  403 deixa treino em erro sem retry e marca a conexão nova com erro falso. Risco já presente em toda
  reaprovação depois de trocar de canal; o reenvio ao conectar o expõe exatamente no momento da troca.
  **Mitigação de engenharia (tasks 1.13 e 2.7):** 403 no update pelo id armazenado, nos dois
  adapters, segue para a criação como o 404 já segue; no Garmin, workout cujo `workoutProvider` não é
  Menthoros não recebe `PUT` e também segue para a criação. Credencial de fato inválida falha de novo
  na criação e continua `ERRO_AUTENTICACAO`. Sem coluna nova.
  **Resíduo, depende de decisão de produto (reportado ao fundador em 2026-12-22):** as cópias
  criadas pelo canal anterior continuam lá — a revogação não apaga workouts nem eventos e as
  credenciais antigas são zeradas na mesma transação —: workouts agendados no Garmin Connect, ou
  eventos no intervals.icu, que os leva ao relógio pela integração dele com o Garmin. Depois
  da troca, o treino reenviado pelo canal novo pode aparecer duas vezes no dispositivo. Já acontece
  hoje na primeira reaprovação depois da troca; esta change não trata.
  **Decidido pelo fundador em 2026-12-22:** limite declarado; a limpeza das cópias no canal antigo
  na troca de canal fica como candidata a change derivada (sem change aberta). Escopo segue M.

## Rollback

Reverter o PR. Backend; sem migration (Q1 reusa `NAO_SINCRONIZADO`).
