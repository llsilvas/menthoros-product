# Proposal: fix-athlete-visibility-predicate

**Tamanho:** S · **Trilha:** Full (risco de autorização: o que o atleta lê e escreve sem aprovação do
treinador. Backend-only, sem migration, sem mudança de contrato de API. O portfólio estimou `M` para a
fatia inteira do handoff; esta change é a metade sem decisão pendente — ver "Decomposição")
**Iniciativa:** INI-04
**Gaps:** GAP-142
**Decisões:** R86-D08, G7-D04 alternativa B, P-01 (isolada em ponto único; resolvida na change irmã)
**Evidências:** HND-INI-04-20261210, EV-20261205-320, EV-20261205-321, EV-20261205-322, EV-20261205-323, EV-20261205-324, EV-20261205-285, EV-20261205-277

## Status

- Proposta inicial (2026-12-11) — DoR em andamento, ver "Definition of Ready"; iniciado em `/menthoros-workflow:implement init`.
- Origem: Engineering Handoff `HND-INI-04-20261210`
  (`menthoros-brain/10-Product/Engineering Handoffs/INI-04/HND-INI-04-20261210.md`).
- **`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.** O handoff autoriza verificar o código e elaborar a
  spec. Implementação, PR e deploy exigem autorização separada do fundador. Nenhum gap é fechado por
  esta spec nem pelo merge.
- Nenhum incidente é declarado: mecanismo confirmado em código, acesso de atleta nunca observado
  (handoff §4.5).

## Decomposição (decisão do fundador, 2026-12-11)

O handoff cobre `GAP-142` e `GAP-141`. Foi dividido em duas changes, no ponto onde o acoplamento é
mínimo e a incerteza se isola:

| Ordem | Change | Gap | Critérios e cenários do handoff | Depende de |
|---|---|---|---|---|
| 1 | `fix-athlete-visibility-predicate` (esta) | `GAP-142` | `A1`–`A4`, `A6`–`A9`; `N1`–`N5`, `N8`–`N10`; `N6` como não regressão | — |
| 2 | `add-reopened-plan-workout-freeze` | `GAP-141` | `A5`; `N6`, `N7` | change 1 mergeada |

Motivo: `GAP-142` é `P1` `CONFIRMED`, não tem decisão pendente e não exige schema. `GAP-141` é
`CANDIDATE`, depende de `P-01` e — achado desta verificação — de um estado que hoje não existe no
banco. Juntas, a metade pronta ficaria presa à metade incerta.

## Why

O produto promete que o treinador tem autoridade sobre o que o atleta executa: a IA propõe, o treinador
aprova, o atleta vê. Hoje três superfícies do atleta contornam essa regra em silêncio, porque a regra
não é um predicado único — mora dentro de uma `@Query` da superfície de plano e foi esquecida nas
outras.

Consequência para o treinador: um plano que ele ainda não revisou (ou que rejeitou) pode aparecer
como "treino de hoje", como "próximo treino" na home até 14 dias à frente, e pode receber escrita do
atleta (`PERDIDO` + motivo de pulo). Ele perde a autoridade sem saber.

## Verificação no HEAD atual (handoff §5.1 e §7.4)

`develop` do `menthoros-backend` em 2026-12-11: **`d4ae47d3f6a931458ec98e7f1b90db68274b1fb5`**. O
HEAD **avançou** em relação à evidência (`ba4cd4c4`): cinco commits, todos do PR #285
(`fix-log-secret-exposure`). `git diff --stat ba4cd4c4 d4ae47d` lista 15 arquivos, nenhum deles dos
mecanismos abaixo. Leitura estática; nada foi executado.

| # | Mecanismo | Local em `d4ae47d` | Parecer |
|---|---|---|---|
| `M1` | Consulta sem predicado de aprovação | `TreinoPlanejadoRepository.findByAtletaIdAndDataBetween`, `:45-53` | `APPLICABLE` |
| `M2` | Treino do dia usa `M1` | `AtletaTreinoHojeServiceImpl:85-88` | `APPLICABLE` |
| `M3` | Pular hoje usa `M1` e grava `PERDIDO` | `AtletaTreinoHojeServiceImpl:59-83` | `APPLICABLE` |
| `M4` | Home, próximo treino, janela de 14 dias | `AtletaProgressServiceImpl:221-225` | `APPLICABLE` |
| `M5` | Predicado existe só na superfície de plano | `PlanoSemanalRepository:196-206`, único chamador `PlanoServiceImpl:359` | `APPLICABLE` |
| `M6` | Reabertura muta a mesma linha | `PlanoReviewServiceImpl.reabrirRevisao` | `APPLICABLE` — tratado na change 2 |
| `M7` | Edição aceita em `APROVADO` e `AGUARDANDO_REVISAO` | `TreinoPlanejadoServiceImpl:316-322` | `APPLICABLE` — tratado na change 2 |
| `M8` | Push orientado a evento, sem predicado no processador | `PlanoReviewServiceImpl:126, 218`; `IntervalsIcuPushProcessor` sem ocorrência de `reviewStatus` | `APPLICABLE` como descrição — fora desta fatia (ver Non-goals) |

Leituras refutadas do handoff §4.4, preservadas: o predicado **existe** (`M5`), o defeito é a
inconsistência entre superfícies; o javadoc de `findVisiveisParaAtletaOrderBySemanaInicioDesc` é
verdadeiro para aquela superfície e falso para o produto; o `enum PlanoReviewStatus` descreve
intenção, não política aplicada.

**Achados desta verificação, fora da evidência original:**

1. `findByAtletaIdAndDataBetween` tem outros quatro chamadores em `src/main`, nenhum de superfície de
   leitura direta do atleta: `MetricasAdesaoService:107, 194`, `CandidateSelector:48`,
   `CoachAttentionQueueServiceImpl:235`, `ReconciliacaoPendentesServiceImpl:83`. Continuam usando a
   consulta sem predicado — são do treinador ou do sistema.
2. Dois caminhos **indiretos** podem levar dado de treino não aprovado ao atleta e não foram medidos:
   o agregado de `GET /me/aderencia` (contagem de planejados) e o "planejado" da análise de um
   realizado (`AtletaWorkoutAnalysisServiceImpl`), que chega por conciliação — e a conciliação usa
   `M1`. Verificação na task 0; se confirmados, **não ampliam esta change**: evidência registrada e
   encaminhada ao Hermes para qualificação.

## Resultado da task 0 (2026-12-11, worktree em `d4ae47d`)

| Task | Resultado |
|---|---|
| 0.1 | `develop` = `d4ae47d3`, sem commit novo desde a verificação. `M1`–`M5` seguem `APPLICABLE` |
| 0.2 | Premissa 1 **confirmada no ambiente local**: nos bancos locais migrados (`menthoros` e `menthoros_homelab`, Flyway `V98`), `plano_semanal_id` é `NOT NULL` e não há linha nula. O ambiente remoto fica para o V2 |
| 0.3 | Os dois caminhos indiretos **existem**, por leitura do código. **Aderência** (`GET /me/aderencia` → `AdherenceCalculator` → `findComRealizadoByAtletaAndPeriodoAteData`): conta treino de plano não aprovado ou rejeitado; expõe contagem e percentual, não conteúdo. **Análise do realizado**: `CandidateSelector` e `ReconciliationDecisionExecutor` vinculam sem olhar aprovação, e `AtletaWorkoutAnalysisServiceImpl` devolve duração, distância e esforço planejados (exige a flag de análise, esforço informado e realizado dentro de `maxIdadeDias`). Fora do escopo; vão ao Hermes |
| 0.4 | Seis classes chamam `findByAtletaIdAndDataBetween`: duas do atleta (`AtletaTreinoHojeServiceImpl:86`, `AtletaProgressServiceImpl:222`) e quatro do treinador ou do sistema (`MetricasAdesaoService:107,194`, `CandidateSelector:48`, `CoachAttentionQueueServiceImpl:235`, `ReconciliacaoPendentesServiceImpl:83`). Premissa 2 mantida |
| 0.5 | Varridas todas as rotas de treino e plano. Fora de `TECNICO`/`ADMIN`, só `marcar-realizado` e `marcar-perdido` alcançam `TreinoPlanejado` por ID, os dois já no escopo. `GET /api/v1/planos/{id}` recebe ID de atleta e já usa `M5`; as rotas `/me/realizados/{id}` recebem ID de realizado (a análise é o caminho da 0.3). Nenhuma entrada nova |

## Resultado da implementação — achados fora do escopo

- **Duplicata em `marcar-realizado` responde `500` (pré-existente).** Quando `addTreino` devolve um
  realizado já registrado (mesmo `externalId` e atleta), o `TreinoRealizadoController` o converte fora
  da sessão e falha com `LazyInitializationException` em `TreinoRealizado.etapasRealizadas`. Visto no
  vermelho de `TreinoPorIdNaoVisivelIT` (casos `N3g` e `N3i`, antes do gate). Depois desta change, o
  atleta e quem está fora do tenant recebem `404` antes de chegar lá; o treinador que repete um
  registro continua recebendo `500`. Não corrigido aqui (GAP-142 não cobre); vai ao Hermes como item
  próprio. O `D6` do `design.md` afirmava `201` e foi corrigido.

## What Changes

1. **Um predicado nomeado** de "plano visível ao atleta", em um único ponto, consumido pela consulta
   de plano (`M5`) e por uma consulta nova de treinos visíveis. Semântica inalterada em relação a
   `M5`: `APROVADO`, ou `AGUARDANDO_REVISAO` com `motivoReabertura` preenchido.
2. **Treino do dia, pular hoje e home** passam a ler pela consulta com o predicado.
3. **Marcar realizado e marcar perdido por ID** (`/api/v1/treinos/{id}/marcar-realizado` e
   `/marcar-perdido`): para quem **não** é `TECNICO` nem `ADMIN`, o treino precisa ser de plano visível;
   se não for, a resposta é a de treino inexistente e nada é gravado. Em `marcar-realizado`, posse e
   visibilidade passam a ser checadas **antes** da busca por duplicidade. Para o treinador, nada muda.
4. **Registro manual do atleta** (`POST /me/treinos`): a busca do planejado correspondente só considera
   treino de plano visível. O treino realizado é gravado do mesmo jeito; o que deixa de acontecer é o
   vínculo com o planejado não visível.
5. **Pular hoje** sobre treino não visível falha com a mesma exceção de domínio de "não há treino
   planejado para hoje" e não grava nada.
6. **Javadoc corrigido** onde afirma a garantia que não vale para o produto
   (`PlanoSemanalRepository`, `PlanoService.buscarPlanoPorAtleta`).
7. Javadoc de aviso na consulta sem predicado: não usar em superfície do atleta.

## Non-goals

- `GAP-141`: comportamento de treino editado durante a reabertura (`A5`, `N7`) — change 2.
- `GAP-131`, `GAP-148`, `GAP-149`, `GAP-153`, `GAP-159` (handoff §5.4). Em particular, **não**
  "corrigir" `GAP-149` de passagem ao tocar o pulo (handoff §5.6): o lote nunca escreve `motivo_pulo`.
- Predicado no processador de push (`M8`). A elegibilidade continua implícita pelo evento.
- Alterar `PlanoReviewStatus`, `application-cloud.yml`, nível de log ou `.gitignore`.
- Entidade de versão da semana.
- "Filtrar tudo por papel". A fatia é o predicado de aprovação nas superfícies do atleta.
- Escrita por `VISUALIZADOR` (ou token sem papel reconhecido) em treino de plano **visível**: os dois
  endpoints exigem só `isAuthenticated()`. Brecha anterior a esta change; achado a encaminhar ao Hermes.
- Encerramento de semana (`EncerramentoSemanaServiceImpl`) marcar `PERDIDO` treino de plano não aprovado:
  é do sistema, não superfície do atleta.
- Frontend: o servidor é o único gate; `src/features/athlete` não filtra e não precisa mudar.
- Os dois caminhos indiretos do achado 2, mesmo se confirmados.

## Critérios de aceite

Numeração do handoff §7.2. Cenários `N*` detalhados em `specs/athlete-plan-visibility/spec.md`.

| # | Critério | Verificação |
|---|---|---|
| `A1` | **Given** plano `AGUARDANDO_REVISAO` sem `motivo_reabertura` com treino hoje, **When** `GET /me/treinos/hoje`, **Then** resposta de "dia sem treino" | teste com fixture (`N1`, `N5`) |
| `A2` | **Given** o mesmo plano com treino em qualquer dia de `hoje` a `hoje+14`, **When** `GET /me/home`, **Then** `proximoTreino` não é esse treino | teste com fixture varrendo os 15 dias (`N2`, `N10`) |
| `A3` | **Given** treino de hoje não visível, **When** `POST /me/treinos/hoje/pular`, **Then** exceção de domínio e `status_treino`, `motivo_pulo`, `pulado_em` inalterados, contador de pulo não incrementado | teste com fixture (`N3`) |
| `A3b` | **Given** treino de plano não visível e token de atleta dono do treino, **When** `POST .../marcar-realizado` ou `PATCH .../marcar-perdido` com o ID, **Then** `404` de treino não encontrado, `status_treino` inalterado e nenhum realizado criado. **And** o mesmo vale para `VISUALIZADOR` e quando o `externalId` enviado já existe. **And** com token de treinador, as duas operações continuam funcionando | teste com fixture (`N3b`, `N3c`, `N3f`–`N3i`) |
| `A3c` | **Given** treino `PENDENTE` ou `PERDIDO` de plano não visível, **When** o atleta envia `POST /me/treinos` com a mesma data e o mesmo tipo, **Then** o realizado é gravado sem planejado vinculado, e `status_treino`, `motivo_pulo` e `pulado_em` do planejado ficam inalterados. **And** com plano visível, o vínculo acontece como hoje | teste com fixture (`N3d`, `N3e`) |
| `A4` | **Given** plano `APROVADO` com treino hoje, **Then** visível em treino do dia, home e plano | não regressão (`N4`) |
| `A6` | Um único ponto implementa o predicado; nenhum service do atleta checa `reviewStatus` | teste estrutural + revisão |
| `A7` | Treino do dia e home continuam `readOnly` | inspeção: nenhuma escrita nova |
| `A8` | Isolamento por tenant preservado | `N9` + suíte verde, incluindo os testes de `SEC-06` |
| `A9` | Suíte existente verde | `./mvnw clean verify` |

`A5` pertence à change 2. Aqui, `N6` (plano reaberto, sem edição, continua visível) é coberto como
não regressão do comportamento atual.

## Métrica de sucesso

**Zero treinos de plano não visível devolvidos ou alterados pelas superfícies do atleta desta change**,
medido pelos testes de `A1`, `A2`, `A3`, `A3b` e `A3c`, cada um com asserção própria (a iniciativa exige
no mínimo três testes de não exposição verdes). Para a rotina do treinador: a aprovação volta a ser a única porta entre a proposta da
IA e o atleta, sem que ele precise conferir tela por tela.

Não há métrica de produção: a base atual não tem treino planejado futuro (handoff §4.5.2), então o
defeito não é reproduzível lá hoje.

## Impact

- **Repositório:** `menthoros-backend` apenas.
- **Código:** `PlanoSemanalRepository`, `TreinoPlanejadoRepository`, `AtletaTreinoHojeServiceImpl`,
  `AtletaProgressServiceImpl`, `AuthenticatedAtletaResolver`, `TreinoServiceImpl` (gate por ID e ordem em `addTreino`; o registro manual muda só na consulta
  `findFirstForManualMatch`), javadoc de `PlanoService`.
- **Testes:** stubs de `findByAtletaIdAndDataBetween` em `AtletaTreinoHojeServiceImplTest` e
  `AtletaProgressServiceImplTest` passam ao método novo; testes novos de repositório e de integração.
- **Schema / contrato de API:** nenhum.
- **Specs:** capability nova `athlete-plan-visibility`.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Atleta de assessoria que hoje usa o app com plano nunca aprovado passa a ver "dia sem treino" | É o comportamento correto e o que a superfície de plano já faz. Validação pós-deploy confere; comunicar ao treinador é decisão de produto (questão aberta 2) |
| Predicado "único" virar dois (constante JPQL + checagem em memória em algum service) | `A6` com teste estrutural; design `D1` proíbe o gêmeo em memória |
| Fragmento JPQL compartilhado acopla o alias das duas consultas | Alias fixo documentado na constante; teste de repositório exercita as duas consultas |
| Mensagem de erro do pulo revelar que existe treino oculto | Mesma exceção e mesma mensagem do caso "sem treino hoje" (`D3`) |
| Acesso por ID contorna o predicado (`PM-1`) | Incluído (`A3b`, `D6`). O inventário da task 0.5 procura outras entradas por ID |
| O gate por ID quebrar o fluxo do treinador no `PlanosDialog` | `TECNICO` e `ADMIN` ficam fora do gate; `N3c` testa as duas operações com token de treinador em plano não aprovado |
| Registro manual do atleta (`POST /me/treinos`) casa com planejado por data e tipo (`findFirstForManualMatch`), sem olhar aprovação, e marca `REALIZADO` um treino não visível | **Incluído** por decisão do fundador (2026-12-11): critério `A3c`, design `D7`. Confirmado por leitura em `TreinoServiceImpl:596-653` |
| Realizado registrado antes da aprovação não se vincula sozinho quando o plano é aprovado: o registro manual não grava `status_sincronizacao` nem `reconciliation_status`, então o job diário não o pega e a lista padrão de pendentes do treinador não o mostra | Limite aceito nesta change; já vale hoje para todo registro manual sem planejado correspondente. O treinador ainda pode vincular por `linkManually`. Ver questão aberta 6 |
| Dado legado com `plano_semanal_id` nulo: `optional = false` na entidade, mas o `join` excluiria a linha | Task 0 confere a constraint no schema; se houver linha órfã, parar e apresentar |

## Pre-mortem (2026-12-11, Codex `adversarial-review`)

Veredito `needs-attention`. Revisão estática das specs contra `d4ae47d`, sem execução. Dois achados
tocam esta change:

| # | Achado | Situação |
|---|---|---|
| `PM-1` | **Escrita por ID fora do gate.** `POST /api/v1/treinos/{treinoPlanejadoId}/marcar-realizado` e `PATCH .../marcar-perdido` (`TreinoRealizadoController`) exigem só `isAuthenticated()`. Segundo o Codex, `TreinoServiceImpl` valida tenant e posse, não aprovação: um atleta com o ID do treino grava `REALIZADO`/`PERDIDO` em treino de plano não visível, mesmo com `pularHoje` bloqueado | Anotação `isAuthenticated()` **confirmada** nesta sessão; a ausência de checagem de aprovação no service não foi relida por mim. É a mesma classe de defeito de `GAP-142` (escrita) e não está nos critérios `A1`–`A9` do handoff. **Incluído** por decisão do fundador: critério `A3b`, design `D6`. Ausência de checagem de aprovação confirmada por leitura do service |
| `PM-2` | **Análise do realizado devolve a prescrição oculta.** A conciliação (`CandidateSelector` → `ReconciliationDecisionExecutor`) vincula realizado a planejado sem olhar aprovação, e `GET /me/realizados/{id}/analise` devolve duração, distância e esforço do planejado | Era o achado 2 da verificação, "não medido"; o Codex o dá como demonstrável por leitura. Continua na task 0.3 e fora do escopo até qualificação — questão aberta 1 |

**Decisão do fundador (2026-12-11): `PM-1` entra nesta change.** Antes de incluir, foi verificado se
os dois endpoints estavam descontinuados. **Não estão**, e quem os usa é o treinador:

- Front (`origin/develop`): `TreinoService.marcarComoRealizado` é chamado por
  `TreinoRealizadoDialog.tsx:278` e `useTreinoRealizado.ts:49`; `marcarComoPerdido` por
  `planosDialog.tsx:332`. O `PlanosDialog` é montado em `CoachAthletesPage`, `AtletasList` e
  `AtletaStatusRow` — telas do treinador. `src/features/athlete` não chama nenhum dos dois.
- Backend: `TreinoServiceImpl.marcarTreinoPerdido` busca por ID e tenant, chama
  `exigirPosseDoAtleta` (SEC-06a) e grava `PERDIDO`, sem olhar o plano. `addTreino` resolve o planejado
  por ID e tenant, confere o atleta e grava `REALIZADO` (`finalizarTreinoPlanejadoSeAplicavel`), também
  sem olhar o plano. Os dois métodos só são chamados por esses endpoints.
- Nenhum outro cliente nos repositórios do workspace (Hermes, docs, workflow); só o `openapi.json`.

Conclusão: o fluxo vivo é do treinador e **deve continuar funcionando**, inclusive em plano não
aprovado. O app do atleta não usa esses endpoints, mas a API os aceita de um token de atleta — a posse
já é tratada para esse caso. O gate vale para todos, menos `TECNICO` e `ADMIN` (design `D6`).

Consequência para o desenho: a constante de `D1` centraliza a **expressão** da regra, não o **acesso**.
Toda entrada que chega ao treino por ID, e não pela consulta de `D2`, fica fora do gate. `A6` como
está escrito (dois services sem `PlanoReviewStatus`) passaria mesmo com `PM-1` aberto.

## Definition of Ready (2026-12-11)

`spec-reviewer`: READY. Codex: **NOT READY**, três achados Major, todos confirmados no código em
`d4ae47d` e incorporados com autorização do fundador:

| # | Achado | Correção |
|---|---|---|
| `DR-1` | `TreinoPosseAtletaAccessIT` usa plano `AGUARDANDO_REVISAO` e espera que o atleta dono consiga escrever: exatamente o que `A3b` proíbe | Fixture passa a `APROVADO`; as asserções de posse não mudam (task 3.6) |
| `DR-2` | `atuaComoAtleta()` é falso para `VISUALIZADOR` e para token sem papel: o gate os deixaria passar | Gate pela exceção: só `TECNICO`/`ADMIN` escapam (`D6`, `N3f`) |
| `DR-3` | `addTreino` devolve a duplicata por `externalId` antes de qualquer gate: `201` em vez de `404` | Posse e visibilidade antes da duplicidade (`D6`, `N3g`) |

Segunda rodada: `spec-reviewer` READY; Codex NOT READY, um Major confirmado. `DR-4`: em
`resolveTreinoPlanejado`, "não pertence ao atleta" respondia antes do gate e revelava treino oculto de
outro atleta. Corrigido em `D6` e `N3h`.

Terceira rodada: Codex NOT READY, um Major confirmado (`DR-5`): em `marcarTreinoPerdido`, a posse
respondia `404` com mensagem diferente da de ID inexistente, antes do gate. Corrigido em `D6`; `N3h` passa a
comparar status e corpo nos dois endpoints. Por decisão do fundador (2026-12-11), sem quarta rodada: o
teste de `N3h` e o `/qa` verificam no código. Init liberado.

**Achado de segurança, além de `GAP-142`:** a mesma busca por duplicidade roda antes de conferir tenant e
posse. Por leitura (não testado), um usuário autenticado que conheça o `externalId` e o `atletaId` de
outro atleta recebe o treino realizado dele, inclusive de outra assessoria. `DR-3` fecha o caminho como
consequência; a qualificação do achado é do Hermes.

## Product review (2026-12-11, `product-reviewer`)

**Veredito: Go.** Fecha a brecha em que o atleta vê e executa plano que o treinador nunca aprovou;
protege a autoridade do treinador sem tirá-lo do circuito e sem criar trabalho novo para ele.

Ressalvas incorporadas:

- "Dia sem treino" não é estado neutro: para plano nunca aprovado, o atleta lê ausência de prescrição
  e pode acionar o treinador ("cadê meu treino?"). A questão aberta 2 pede decisão explícita do
  fundador — aviso mínimo na fila de atenção ou não avisar.
- Não há sinal de produção (base sem treino futuro): o único sinal de sucesso é teste com fixture. É
  hardening sem demanda observada; prioridade frente ao pilot é decisão do fundador (questão aberta 4).

## Open Questions & Assumptions

**Premissas**

1. `tb_treino_planejado.plano_semanal_id` é `NOT NULL` no banco (a entidade declara `optional = false`).
   Verificar na task 0. A `V1:149` cria `NOT NULL`; a `V45:406` só adicionaria a coluna (sem `NOT NULL`)
   num banco onde ela faltasse. Se houver linha órfã, o `join` a **esconde** do atleta: não expõe nada.
2. Os quatro outros chamadores de `M1` são superfícies do treinador ou do sistema e devem continuar
   enxergando treino de plano não aprovado (o treinador revisa exatamente isso).
3. `P-01`: esta change mantém a semântica atual de `M5` para plano reaberto. Trocar para a opção `A`
   é editar o predicado em um ponto; a opção `B` (ratificada em 2026-12-11) acrescenta uma cláusula
   por treino na change 2. Nenhum critério daqui muda em qualquer das opções, exceto `N6` na opção `A`.

**Em aberto**

1. Os dois caminhos indiretos (aderência e planejado da análise) expõem dado de plano não aprovado?
   Task 0 mede; qualificação é do Hermes.
2. O treinador deve ser avisado de que atletas com plano pendente passam a ver "dia sem treino"? Hoje
   a fila de atenção já lista plano aguardando revisão; nenhum aviso novo está no escopo.
3. Papel `ADMIN` nos endpoints `/me/*`: o predicado vale para qualquer chamador dessas rotas, não só
   `ATLETA`. Assumido como desejado — são rotas "do atleta".
5. ~~`PM-1` entra nesta change?~~ **Resolvida (fundador, 2026-12-11): entra.** Ver `A3b` e `D6`.
6. Registro manual feito antes da aprovação fica sem vínculo depois dela (ver Riscos). Vincular na
   aprovação ou mostrar ao treinador como pendente seria escopo novo; não está nesta change.
4. Prioridade: a change entra antes do pilot ou espera? Decisão do fundador, junto da autorização de
   implementação.
