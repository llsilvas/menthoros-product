**Tamanho:** S · **Trilha:** Fast

# add-injury-clearance-coach — desmarcar a lesão abre a volta aos treinos

**Design:** https://claude.ai/artifact/5Y2fzou7t87vH7V9YQAyc5#play-fad9a36280da (versão 7,
`1795863599-622a`). Esta change não tem tela; ela é a regra que o painel "Sua decisão" descreve ("a
lesão fica no histórico com a data de hoje como fim", "volta aos treinos por 30 dias"). As telas são
da `add-injury-clearance-flow`.

## Why

Hoje só o coach desmarca a lesão, pelo `AtletaDialog` (`PUT /api/v1/atletas/{id}`, `TECNICO`/`ADMIN`).
O `AtletaInputDto` não tem `dataUltimaLesao`, então desmarcar grava só `temLesao = false`. O
`InjuryPolicyResolver` decide a fase assim:

1. `temLesao = true` → `RECOVERY` + revisão (`INJURY_ACTIVE`).
2. `dataUltimaLesao` nos últimos 30 dias (`planner-engine.injury.recent-window-days`) →
   `RETURN_TO_TRAINING` (`INJURY_RECENT`).
3. `descricaoLesao` preenchida → sem fase forçada, mas revisão obrigatória
   (`INJURY_DESCRIPTION_UNSTRUCTURED`).
4. Fluxo normal.

Com `dataUltimaLesao` vazia, desmarcar pula o passo 2: o planner sai da recuperação direto para a meta
da temporada. A descrição fica preenchida e o passo 3 pede revisão em toda semana dali em diante.

Caso real (homelab, 27/11): atleta com lombalgia, realizado de 16,2 → 6,8 → 1,5 km nas últimas
semanas, plano da semana 30/11 em `RECOVERY` com 8,95 km. A semana 2 da temporada pede 20 km e longão
de 8 km. Desmarcar a lesão hoje levaria a geração seguinte a mirar 20 km sem fase de retorno.

## What Changes

- `AtletaServiceImpl.updateAtleta`: na **transição** `temLesao` `true → false`, aplicar a liberação:
  - `dataUltimaLesao = hoje` (pelo `Clock` já injetado), o que ativa `RETURN_TO_TRAINING` pela janela
    configurada;
  - acrescentar a `historicoLesoes` uma linha `AAAA-MM-DD — <descricaoLesao anterior>` (ou
    `AAAA-MM-DD — lesão encerrada` quando a descrição estava vazia), preservando o histórico;
  - limpar `descricaoLesao`, para não cair em `INJURY_DESCRIPTION_UNSTRUCTURED` depois da janela.
- **Atleta sem lesão nunca guarda descrição.** Com `temLesao = false` no resultado,
  `descricaoLesao` fica vazia, seja qual for o payload. Se havia descrição gravada, ela vai para
  `historicoLesoes` antes de ser limpa:
  - na liberação (`true → false`), com a linha `AAAA-MM-DD — <descrição>` descrita acima;
  - em atleta já sem lesão com descrição legada (`false → false`), com a linha
    `AAAA-MM-DD — <descrição> (descrição sem lesão ativa)`, sem tocar em `dataUltimaLesao`.
  Motivo: o `AtletaDialog` manda `descricaoLesao` mesmo com o checkbox desmarcado
  (`AtletaDialog.tsx:85`), e o MapStruct copia (`AtletaMapper.java:25`). Sem a regra, o segundo
  `PUT` idêntico devolveria a descrição. Depois da janela, o atleta voltaria à revisão por
  `INJURY_DESCRIPTION_UNSTRUCTURED`, e o atleta legado ficaria nela para sempre. Com a regra, dois
  `PUT` iguais dão o mesmo estado, e o `PUT` continua idempotente.
- `dataUltimaLesao` só muda na transição `true → false`. `temLesao` anterior `null` conta como
  `false` (`Boolean.TRUE.equals`). Em `true → true` e `false → true`, nada muda além do que o
  payload já muda hoje.
- Os valores anteriores (`temLesao`, `descricaoLesao`) são lidos **antes** do
  `atletaMapper.updateEntity`.
- **`AtletaInputDto.temLesao` passa de `boolean` para `@NotNull Boolean`.** Com o primitivo, um
  payload sem o campo vira `false` e, com esta regra, liberaria a lesão sem ninguém pedir. O JSON
  aceito não muda: o campo já era `REQUIRED` no OpenAPI. Payload sem o campo passa a dar `400`.

Fora de escopo: endpoint novo; campo novo no contrato; mudança no front (o `AtletaDialog` já manda
`temLesao` sempre, `AtletaDialog.tsx:84`; o texto de ajuda vai na `add-injury-clearance-flow`); sinal
do atleta; reancorar a temporada; controle de concorrência entre dois `PUT` do mesmo atleta
(`Atleta` não tem `@Version`; o caso perigoso, coach × atleta, é tratado na
`add-injury-clearance-flow` D7).

## Impact

- Backend: `services/impl/AtletaServiceImpl.updateAtleta` + teste. Sem migration, sem contrato novo:
  `historicoLesoes` e `dataUltimaLesao` não estão no `AtletaInputDto` (o MapStruct não os toca) nem no
  `AtletaOutputDto`.
- Front: nenhum.
- Efeitos indiretos de preencher `historicoLesoes` (comportamento que já existe para quem tem
  histórico, e passa a valer para todo atleta liberado):
  - `AlertasPromptFormatter.formatarRestricoesLesoes` (`:304`) manda o histórico ao prompt da LLM
    como "HISTÓRICO DE LESÕES" e acrescenta alertas por palavra-chave (canelite, fascite,
    tendinite). O texto já ia ao prompt como "LESÃO ATIVA"; não é dado novo saindo.
  - `DisponibilidadePromptFormatter.calcularMaxDiasConsecutivos` (`:187`, fator 6 em `:248`) reduz
    em 1 o máximo de dias de treino **consecutivos** (piso 3) para qualquer atleta com histórico,
    **sem prazo**. Não reduz a frequência semanal: o efeito é intercalar descanso mais cedo, e é
    leve. Ver Open Questions.
- Lacuna conhecida, fora desta change: o atleta pode salvar outro rascunho de onboarding e concluir
  de novo (`OnboardingServiceImpl.salvarRascunho` não bloqueia depois de `COMPLETO`). A conclusão
  copia `temLesao`, data e histórico do rascunho (`:295-298`) e não passa por esta regra. **A garantia
  desta change vale só para o `PUT /api/v1/atletas/{id}`.** O onboarding é tratado na
  `add-injury-clearance-flow` (D8).
- Cache: o `updateAtleta` já faz `@CacheEvict` de `atletas`, `atletas-list` e `metadados-atleta`;
  a regra roda dentro dele e não muda isso.
- Rollback: reverter o commit; as linhas já gravadas ficam coerentes (data e histórico preenchidos).
  Liberação por engano não tem desfazer pela API: o coach remarca a lesão (o planner volta a
  `RECOVERY` na hora), e a linha extra no histórico e a data se corrigem por SQL manual no
  `tb_atleta`, se necessário.

## Critérios de aceite

- **CA1** — **Dado** atleta com `temLesao = true`, `descricaoLesao = "lombalgia"` e
  `historicoLesoes` vazio, **quando** o coach salva com `temLesao = false` em 28/11/2026, **então**
  `dataUltimaLesao = 2026-11-28`, `historicoLesoes = "2026-11-28 — lombalgia"` e `descricaoLesao`
  vazia.
- **CA2** — **Dado** `historicoLesoes` já preenchido, **quando** a liberação acontece, **então** a
  linha nova é acrescentada em nova linha e o texto anterior fica intacto.
- **CA3** — **Dado** `descricaoLesao` vazia, **quando** a liberação acontece, **então** a linha é
  `AAAA-MM-DD — lesão encerrada`.
- **CA4** — **Dado** atleta com `temLesao = false` e `descricaoLesao` vazia, **quando** o coach salva
  com `temLesao = false` e `descricaoLesao = "joelho"` no payload, **então** `descricaoLesao` continua
  vazia e `dataUltimaLesao` e `historicoLesoes` não mudam.
- **CA4b** — **Dado** atleta legado com `temLesao = false`, `descricaoLesao = "dor antiga"` e
  `dataUltimaLesao = 2026-01-10`, **quando** o coach salva com `temLesao = false` em 28/11/2026,
  **então** `historicoLesoes` ganha `2026-11-28 — dor antiga (descrição sem lesão ativa)`,
  `descricaoLesao` fica vazia e `dataUltimaLesao` continua `2026-01-10`.
- **CA8** — **Dado** atleta com `temLesao = null`, **quando** o coach salva com `temLesao = false`,
  **então** não há liberação: `dataUltimaLesao` não muda, e `descricaoLesao` segue a regra de
  `false → false` (vazia; a gravada, se houver, vai ao histórico como no CA4b).
- **CA9** — **Dado** um `PUT` sem o campo `temLesao`, **quando** ele chega à API, **então** a resposta
  é `400` e nada é gravado.
- **CA5** — **Dado** atleta com `temLesao = false`, **quando** o coach salva com `temLesao = true` e
  descrição, **então** nada é gravado em `dataUltimaLesao` nem em `historicoLesoes`.
- **CA7** — **Dado** o atleta liberado em CA1, **quando** o coach repete o mesmo `PUT` (com
  `temLesao = false` e `descricaoLesao = "lombalgia"` no payload), **então** `descricaoLesao` continua
  vazia, `dataUltimaLesao` continua `2026-11-28` e `historicoLesoes` não ganha linha nova.
- **CA6** — **Dado** o atleta liberado em CA1 e janela de 30 dias, **quando** o `InjuryPolicyResolver`
  resolve com a data de referência que o planner usa (o início da semana gerada:
  `PlannerShadowService` passa `semanaInicio`), **então** a fase é `RETURN_TO_TRAINING` /
  `INJURY_RECENT` para as semanas que começam em 23/11 (liberação depois da referência), 30/11 e
  28/12 (D+30, inclusivo), e não é mais para a semana de 04/01/2027.

## Métrica de sucesso

Dos atletas liberados pelo `PUT` depois do merge, 100% das semanas geradas **depois** da liberação com início
até D+30 dela saem em `RETURN_TO_TRAINING` (`tb_plano_semanal.planner_phase`), e nenhuma delas sai com
`coachReviewReason = INJURY_DESCRIPTION_UNSTRUCTURED`. Atleta liberado sem geração nesse intervalo
fica fora da conta, e semanas depois de uma recaída (`temLesao` de novo `true`, que dá `RECOVERY`) também. Quem mede: consulta manual em `tb_plano_semanal` × `tb_atleta.data_ultima_lesao`
na validação da task 2.1. Com N pequeno no piloto, isso é aceite, não
sinal de produto (revisão de produto). O sinal de produto é se o coach edita o plano
`RETURN_TO_TRAINING` gerado depois da liberação: pouca edição indica que a fase de retorno acerta a
carga.

## Open Questions & Assumptions

- **Premissa:** "hoje" é a data do `Clock` do servidor, não do fuso do tenant. Mesmo critério das
  outras datas de `AtletaServiceImpl` (`LocalDate.now(clock)`).
- **Premissa:** `historicoLesoes` é texto livre sem formato; uma linha por evento basta. Conferido:
  ninguém faz parse estruturado; o único uso além do prompt é a busca por palavra-chave do
  `AlertasPromptFormatter`, que continua funcionando com a linha datada.
- **Premissa aceita na DoR (03/12; o founder pode reverter):** o `-1` permanente no máximo de dias
  **consecutivos** para todo atleta liberado fica. Motivo: o efeito é leve (não corta frequência semanal), é o
  comportamento atual para quem declarou histórico no onboarding, e mudar a regra de disponibilidade
  fica fora de escopo.
- **Aberto:** a liberação deveria registrar quem liberou? Fica para a `add-injury-clearance-flow`,
  que cria a trilha de eventos.
- **Limitação aceita:** `dataUltimaLesao` passa a significar "fim da última lesão". Numa recaída
  (`false → true`) ela fica, e o prompt mostra "Dias desde lesão" contando a partir da liberação
  anterior (`AlertasPromptFormatter.java:298`). O texto é impreciso, mas a fase é `RECOVERY` de
  qualquer jeito. Corrigir só se o coach reclamar.
- **Dependência:** `add-injury-clearance-flow` reusa esta regra para a confirmação do coach.
- **DoR (03/12):** `spec-reviewer` e Codex deram NOT READY. A contradição do CA4 foi apontada pelos
  dois. As correções entraram nesta revisão: descrição sempre vazia sem lesão (resolve CA4 e o
  legado), `null` como `false`, `@NotNull Boolean` no DTO, CA6 com a referência real do planner,
  teste com o mapper real.
