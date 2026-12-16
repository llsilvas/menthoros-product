**Tamanho:** L · **Trilha:** Full

> Foi a M na revisão ponytail de 03/12 e voltou a L em 15/12, quando três telas do design voltaram
> ao escopo (ver "Revisão de 15/12", no fim). Pré-requisito: `add-injury-clearance-coach`.
> Entra **depois** de `add-pain-attention-signal`.

# add-injury-clearance-flow — atleta sinaliza a lesão, coach decide a liberação

**Design:** https://claude.ai/artifact/5Y2fzou7t87vH7V9YQAyc5 (canvas "Liberação de lesão — sinal
do atleta, aprovação do coach", versão `1797378618-ad97`, conferido em 15/12; até então este
proposal fixava a versão 7, `1795863599-622a`): check-in do atleta com sinal, atleta aguardando,
inbox do coach, decisão de liberação e, na segunda fileira, lesão nova, resultado da decisão e
dor reportada com "Ciente". O que a spec corta ou muda do design está em "Divergências
do design".

## Why

Lesão hoje é dado só do coach depois do onboarding: o atleta informa no passo de saúde e, concluído o
onboarding, não tem como dizer "me machuquei" nem "estou sem dor". O coach descobre a lesão nova por
mensagem fora do app (ou não descobre), e o fim da lesão depende de ele lembrar de abrir o cadastro.

A regra certa é **assimétrica**:

- **Piorar vale na hora.** O atleta reporta lesão nova e a próxima geração já sai em `RECOVERY`, sem
  esperar o coach. Atraso aqui custa lesão.
- **Melhorar é decisão do coach.** O atleta sinaliza "sem dor" ou "liberado pelo médico"; só a
  confirmação do coach destrava a carga. Atleta em retorno é o perfil mais ansioso para voltar, e
  desmarcar a lesão sobe a carga do plano — decisão de carga é do coach (coach-in-the-loop).

Estrela-guia: o coach deixa de caçar a informação. Lesão nova e pedido de liberação chegam à fila de
atenção com o que ele precisa para decidir em um clique.

Para a assessoria (quem paga): atleta que se lesiona de novo por um retorno mal conduzido some do
plano. Isso é churn. Lesão vista no dia, e retorno decidido com dados, é retenção.

## What Changes

**Atleta (`ATLETA`, resolve o atleta do token, sem id na URL):**

1. **Reportar dor ou lesão nova** — `POST /api/v1/atletas/me/lesao` com `descricao` (até 500). Um
   endpoint só para os botões vermelhos do design ("Senti dor ou lesão nova" no check-in, "A dor
   voltou" na tela de espera):
   - **sem lesão ativa:** `descricao` obrigatória; `temLesao = true`, `descricaoLesao = descricao`;
   - **com lesão ativa:** `descricao` opcional; a lesão não muda, o pedido pendente (se houver) vira
     `CANCELLED`, e `LESAO_REPORTADA` volta à fila. É o "cancela o pedido na hora e mantém o modo
     seguro" do design, sem endpoint de cancelamento à parte.

   A semana já gerada ou aprovada **não** é reaberta (decisão de 28/11): quem mexe nela é o coach.
2. **Sinalizar melhora** — `POST /api/v1/atletas/me/lesao/sinal-liberacao` com
   `tipo ∈ {SEM_DOR, LIBERADO_MEDICO}`, sem texto (o design não tem campo; menos dado sensível).
   **Não** muda `temLesao`. Sem lesão ativa → `409 SEM_LESAO_ATIVA`; com pedido pendente → `409
   PEDIDO_JA_PENDENTE` (revisão de produto: sem estado `SUPERSEDED`; o atleta espera a decisão do
   coach).
3. **Atleta, no check-in de prontidão** (design: "Atleta · check-in com sinal"): com lesão ativa,
   o bloco "Lesão em acompanhamento" (descrição e selo de modo seguro), a dor do dia, os dois
   sinais e o botão vermelho.
   - **Dor do dia em 4 níveis** (volta em 15/12): Sem dor / Leve / Moderada / Forte. Com lesão
     ativa, os 4 botões ocupam o lugar do controle 0–10 e gravam no mesmo `doresMusculares`
     (0 / 2 / 5 / 8). Sem campo nem escala nova no backend; sem lesão, o check-in fica como hoje.
     Cada botão tem um rosto desenhado só em contorno (traço fino, sem preenchimento) e uma cor,
     do verde ao vermelho (decisão de 15/12): Sem dor verde, Leve amarelo, Moderada âmbar, Forte
     vermelho. O rótulo em texto fica: cor e rosto não são o único sinal.
   - **Pedido pendente → tela de espera em 3 passos** (volta em 15/12; design: "Atleta ·
     aguardando o coach"): o que o atleta avisou (tipo e data do sinal), a revisão do histórico de
     dor (aguardando) e a liberação da volta aos treinos. Abaixo, o plano da semana em modo seguro
     com "Nada muda no seu plano até o treinador confirmar" e o botão vermelho "A dor voltou"
     (item 1). O estado vem do item 12.
   - Depois da decisão, o atleta vê o resultado e a observação do coach no bloco do check-in (não
     desenhado). Sem lesão, só o botão vermelho. Texto neutro, sem conselho clínico.

**Coach (`TECNICO`/`ADMIN`, `@RequireTenant`):**

4. **Fila de atenção:** dois motivos novos em `MotivoAtencao`:
   - `LESAO_REPORTADA` (peso 60, severidade `CRITICA`): lesão reportada pelo atleta ainda não vista
     pelo coach. Evidência: data e descrição.
   - `LIBERACAO_SOLICITADA` (peso 15, severidade `MEDIA`): pedido pendente. Evidência (a do design):
     tipo e data do sinal, lesão registrada e desde quando, dias seguidos sem dor, treinos feitos
     sem dor desde a última dor e última dor relatada (data e nível).
   - **Fonte da dor:** o `doresMusculares` do check-in e o `Sensacao.DOR` do feedback pós-treino, que
     já existem. "Com dor" = `doresMusculares ≥ 1` ou `DOR` no realizado.
5. **Confirmar liberação** — `POST /api/v1/atletas/{id}/lesao/liberacao`: aplica a regra da
   `add-injury-clearance-coach` (`dataUltimaLesao = hoje`, descrição para o histórico, `temLesao =
   false`), resolve o pedido pendente como `CONFIRMED` e grava quem liberou. Funciona com ou sem
   pedido do atleta. Aceita `observacao` opcional (até 500), mostrada ao atleta. Sem lesão ativa →
   `409 SEM_LESAO_ATIVA`.
6. **Recusar pedido** ("Manter restrição" no design) —
   `POST /api/v1/atletas/{id}/lesao/sinal-liberacao/recusa` com a mesma `observacao` opcional:
   pedido vira `DECLINED`; o atleta vê "o treinador manteve a recuperação" e a observação.
7. **Ciência da lesão reportada** — `POST /api/v1/atletas/{id}/lesao/ciencia`: tira
   `LESAO_REPORTADA` da fila. Não muda a lesão. Mantido apesar da sugestão de corte da revisão de
   produto: sem ciência explícita, um item `CRITICA` só sairia da fila se o coach editasse o plano ou
   liberasse. O caso comum ("vi, a recuperação gerada está certa, não preciso mexer") ficaria preso
   no topo da fila. Idempotente: sem `LESAO_REPORTADA` em aberto, responde `204` sem gravar evento.
8. **Front do coach, a partir do Inbox:**
   - Rótulos "Liberação de lesão" e "Dor reportada" (`REASON_LABEL`, `MOTIVO_TEXTO`). A evidência do
     item 4 aparece no card como a dos outros motivos.
   - "Ciente" no item `LESAO_REPORTADA`.
   - "Revisar liberação" no item `LIBERACAO_SOLICITADA` abre a **tela "Liberação de lesão"**
     (volta em 15/12; design: "Coach · decisão de liberação"), com retorno para o Inbox. Três
     blocos:
     - **Sinal do atleta:** tipo e data do sinal, lesão registrada e desde quando.
     - **Histórico de dor · últimas 4 semanas:** os três números da evidência e a tabela por
       semana (check-ins, check-ins com dor, maior dor), lidos do item 11.
     - **Sua decisão:** o efeito de liberar em texto fixo ("volta aos treinos por 30 dias, até
       <data>; a lesão fica no histórico com a data de hoje como fim; a carga volta de forma
       gradual"), link "Ajustar temporada" para o ajuste que já existe, observação opcional e os
       botões "Manter restrição" e "Liberar…". "Liberar…" pede a confirmação num segundo passo
       ("Confirmar liberação" / "Voltar"), como no design; só a confirmação chama a API. Sem
       campos de volume ou longão e sem reancorar (seguem cortados).
   - Texto de ajuda no `AtletaDialog`: "Desmarcar libera o retorno: 30 dias em volta aos treinos."

**Persistência:** tabela `tb_injury_event` (append-only) com os eventos `REPORTED`,
`CLEARANCE_REQUESTED`, `CLEARED`, `CLEARANCE_DECLINED`, `ACKNOWLEDGED`, autor (`ATHLETE`/`COACH`,
`user_id`), tipo do sinal, texto e `status` do pedido. O estado da lesão continua em `tb_atleta`; a
tabela é trilha e fonte da fila.

**Fechar os outros escritores da lesão** (pre-mortem Codex, conferido no código):

9. **Onboarding concluído não mexe mais na lesão.** Hoje `salvarRascunho` não bloqueia depois de
   `COMPLETO` e `concluirOnboarding` pode rodar de novo, copiando `temLesao`, data e histórico do
   rascunho (`services/onboarding/impl/OnboardingServiceImpl.java:225-228, 295-298`). O atleta
   consegue se liberar sozinho.
   Depois de `COMPLETO`, os campos de lesão do rascunho são ignorados na conclusão (o restante segue
   como hoje).
10. **Liberar exige ter visto o reporte.** O diálogo aberto antes de um reporte mandaria o `false`
    antigo e liberaria uma lesão que o coach nunca avaliou (`Atleta` não tem `@Version`). Regra:
    enquanto houver `LESAO_REPORTADA` em aberto (reporte do atleta sem ciência nem decisão do
    coach), a transição `true → false` do `PUT` e o `POST /{id}/lesao/liberacao` respondem
    `409 LESAO_REPORTADA_NAO_VISTA` e nada é gravado. O coach dá "Ciente" e libera. Sem campo novo
    nos DTOs.

**Leituras novas** (15/12, pedidas pelas telas que voltaram ao escopo):

11. **Revisão da liberação (coach)** — `GET /api/v1/atletas/{id}/lesao/liberacao`
    (`TECNICO`/`ADMIN`, `@RequireTenant`): pedido pendente (tipo e data, ou nulo), lesão registrada
    e desde quando, os três números da evidência (item 4) e `semanas`: as 4 semanas de segunda a
    domingo que terminam na semana atual, cada uma com início, número de check-ins, número de
    check-ins com dor e maior dor (`SEM_DOR`/`LEVE`/`MODERADA`/`FORTE`; nulo sem check-in). Sem
    lesão ativa → `409 SEM_LESAO_ATIVA`. Só leitura.
12. **Estado da lesão (atleta)** — `GET /api/v1/atletas/me/lesao` (`ATLETA`): `temLesao`,
    `descricaoLesao` e o último pedido de liberação (tipo, `status`, data do pedido, data e
    observação da decisão). É o que a tela de espera e o resultado da decisão leem. Antes de
    criar, conferir se o front do atleta já recebe `temLesao` por outro endpoint; se sim, este
    devolve só o pedido.

Fora de escopo: reabrir a semana atual; reancorar a temporada; ler o texto do atleta com LLM; inferir
região ou gravidade; notificação push; o sinal de dor recorrente do pós-treino
(`add-pain-attention-signal`).

## Divergências do design

Conferido em 15/12 contra o canvas (versão `1797378618-ad97`), depois de o canvas ser alinhado à
spec no mesmo dia.

**Voltou ao escopo em 15/12** (a spec passou a seguir o canvas): a tela "Liberação de lesão" com o
histórico de dor por semana, a escala de dor de 4 níveis no check-in e a tela de espera em 3
passos.

**Ajustado no canvas em 15/12** (o canvas passou a seguir a spec):

- Volume e longão editáveis saíram: o painel "Sua decisão" é só leitura (fase e carga gradual),
  com o link "Ajustar temporada". Não há mecanismo para digitar a carga, e ele seria novo: a carga
  do próximo plano vem da fase de volta aos treinos (`RETURN_TO_TRAINING`).
- O checkbox "Reancorar a temporada a partir desta semana" saiu (decisão do founder de 28/11:
  liberar não mexe na temporada; o recálculo que já existe, `add-season-recalculate-from-week`,
  cobre o caso pelo link).
- "A carga sobe de 9 km para 20 km" virou "entra em volta aos treinos: carga gradual por 30 dias",
  no "Por que importa" do Inbox e no passo de confirmação.
- "O atleta é avisado da decisão" virou "O atleta vê a decisão no próximo check-in" (sem push
  nesta change).
- Os textos que o atleta lê usam "treinador", não "coach".

**Desenhado em 15/12** (estados que a spec pedia e o canvas não tinha; segunda fileira do canvas):

- "Atleta · lesão nova (sem lesão ativa)": a descrição obrigatória do item 1.
- "Atleta · aguardando (liberado pelo médico)": o passo 1 com o outro tipo de sinal.
- "Atleta · treinador manteve a recuperação" e "Atleta · treinador liberou": o resultado e a
  observação no check-in (item 3; CA9).
- "Coach · dor reportada com Ciente": o detalhe do item `LESAO_REPORTADA` com a ação do item 7.

**Ainda diverge** (o front segue a spec):

- **Botão "Ajustar plano" no cabeçalho do Inbox.** Esta change não cria nem muda esse botão: se o
  Inbox já o tem, fica como está.
- **"Atleta · treinador liberou" não desenha o check-in sem lesão.** Ele volta ao formato de hoje
  (dor de 0 a 10); o artboard só indica o lugar.

## Capabilities

### New Capabilities

- `athlete-injury-clearance`: reporte de lesão pelo atleta, pedido de liberação, confirmação ou recusa
  pelo coach, e a trilha de eventos.
- `coach-injury-attention`: motivos `LESAO_REPORTADA` e `LIBERACAO_SOLICITADA` na fila de atenção,
  evidência de dor e regra de episódio. (Era `Modified Capabilities` → `coach-attention-queue`, que
  não existe em `openspec/specs/`; mesmo caminho do irmão `add-pain-attention-signal`, que criou
  `coach-pain-attention`.)

## Impact

**Backend:** enum `MotivoAtencao` (+2), `CoachAttentionQueueServiceImpl.montarItem` (+2 sinais),
`CoachAttentionSignalEvaluator` (funções puras), entidade + repositório `InjuryEvent`, serviço
`InjuryClearanceService` (reusa a regra de liberação da change anterior, extraída para um método
compartilhado), controller novo `InjuryClearanceController` (`/me/lesao/*` e `/{id}/lesao/*`, com
as duas leituras dos itens 11 e 12), função pura do histórico de dor por semana,
migration **V125** (próxima livre em `develop` em 16/12; `V124` é
`add_derived_review_fields`; revalidar no PR), exceção `409` com `code` + handler (criada aqui;
a fatia 2 da dor reusa).

**Frontend:** check-in do atleta (bloco de lesão, dor em 4 níveis, tela de espera),
`coachInboxHelpers.ts`, `types/Coach.ts`, tela nova "Liberação de lesão" do coach (rota nova, aberta
pelo Inbox), `AtletaDialog` (ajuda e `409`), `src/api` curado à mão (sem `generate:api`).

**Contrato:** endpoints novos; `primaryReason`/`motivo` ganham dois valores. `switch` exaustivo no
front quebra o build se faltar rótulo — é o aviso desejado.

**Dependências:**
- **`add-injury-clearance-coach`** precisa estar mergeada: a confirmação reusa a regra dela.
- **`add-pain-attention-signal`** (S, pronta) **entra antes** (decisão de 03/12). Ela adiciona
  `DOR_RECORRENTE` (peso 55) nos mesmos pontos (`MotivoAtencao`, `MOTIVOS_IGNORADOS`,
  `REASON_LABEL`/`MOTIVO_TEXTO`); esta faz o rebase e reusa a query de realizados com
  `sensacoes` que ela cria. Lá, `temLesao` ficou fora de escopo
  como "decisão do coach via cadastro"; esta change muda isso só para o lado seguro (reportar).
- `add-attention-reason-sem-sincronizacao`, `add-aviso-mensalidade`, `add-retention-radar-lite`:
  mesmos pontos de rebase.
- `rag-injury-aware-prescription` lê `descricaoLesao`; a descrição escrita pelo atleta passa a ser uma
  das fontes.

## Critérios de aceite

- **CA1** — **Dado** atleta sem lesão, **quando** ele chama `POST /me/lesao` com "dor no joelho",
  **então** `temLesao = true`, `descricaoLesao = "dor no joelho"`, existe evento `REPORTED` de autor
  `ATHLETE`, e o `InjuryPolicyResolver` devolve `RECOVERY` / `INJURY_ACTIVE`.
- **CA2** — **Dado** CA1, **quando** a fila do coach roda, **então** o atleta aparece com
  `primaryReason = LESAO_REPORTADA`, severidade `CRITICA` e a descrição na evidência.
- **CA3** — **Dado** CA2, **quando** o coach chama `POST /{id}/lesao/ciencia`, **então** o motivo sai
  da fila e a lesão continua ativa.
- **CA4** — **Dado** CA1 e um plano semanal já aprovado, **quando** o atleta reporta, **então** o plano
  não muda (status, treinos e `review_status` iguais).
- **CA5** — **Dado** lesão ativa e pedido `PENDING`, **quando** o atleta chama `POST /me/lesao` ("a dor
  voltou"), **então** o pedido vira `CANCELLED`, `temLesao` e `descricaoLesao` não mudam, existe
  evento `REPORTED`, e a fila mostra `LESAO_REPORTADA`.
- **CA6** — **Dado** lesão ativa, check-ins com `doresMusculares` 3 em 19/11 e 0 de 20/11 a 28/11, e 4
  realizados com sensações informadas e sem `DOR` depois de 19/11 (realizado sem feedback não
  conta), **quando** o atleta sinaliza `SEM_DOR` em 28/11, **então**
  `temLesao` segue `true`, existe pedido `PENDING`, e a fila mostra `LIBERACAO_SOLICITADA` com
  "9 dias seguidos sem dor", "4 treinos sem dor" e "última dor 19/11 · leve".
- **CA7** — **Dado** pedido pendente, **quando** o atleta sinaliza `LIBERADO_MEDICO`, **então** `409
  PEDIDO_JA_PENDENTE` e o pedido pendente continua o mesmo.
- **CA8** — **Dado** pedido pendente, **quando** o coach confirma em 28/11, **então** a regra da
  `add-injury-clearance-coach` é aplicada, o pedido vira `CONFIRMED`, o evento `CLEARED` tem o
  `user_id` do coach, e o motivo sai da fila.
- **CA9** — **Dado** pedido pendente, **quando** o coach recusa com a observação "mais uma semana",
  **então** o pedido vira `DECLINED`, a lesão continua ativa e o check-in do atleta mostra "o
  treinador manteve a recuperação" e "mais uma semana".
- **CA10** — **Dado** atleta sem lesão, **quando** sinaliza melhora, **então** `409 SEM_LESAO_ATIVA`.
- **CA11** — **Dado** coach de outro tenant, **quando** chama qualquer `/{id}/lesao/*`, **então**
  `404`, sem efeito.
- **CA12** — **Dado** atleta autenticado, **quando** chama os endpoints `/me`, **então** só o próprio
  atleta é afetado (não existe parâmetro de id).
- **CA13** — **Dado** a observação do coach numa decisão, **quando** um plano é gerado, **então** o
  texto não entra no prompt (só `descricaoLesao` e `historicoLesoes`, como hoje).
- **CA14** — **Dado** onboarding `COMPLETO` e lesão ativa, **quando** o atleta salva um rascunho com
  `temLesao = false` e conclui de novo, **então** `temLesao`, `descricaoLesao`, `dataUltimaLesao` e
  `historicoLesoes` não mudam. (O teste salva o rascunho depois do reporte: o guard de
  `concluirOnboarding` dá `409` quando `atleta.updatedAt` é posterior ao rascunho, e esse `409` não
  pode ser o que faz o CA passar.)
- **CA15** — **Dado** um reporte do atleta sem ciência do coach (o `AtletaDialog` pode estar aberto
  desde antes), **quando** o coach salva com `temLesao = false` ou chama `POST /{id}/lesao/liberacao`,
  **então** `409 LESAO_REPORTADA_NAO_VISTA` e a lesão continua ativa. Depois da ciência, a mesma
  chamada libera.
- **CA16** — **Dado** o coach desmarcando a lesão pelo `AtletaDialog` sem pedido pendente, **quando**
  salva, **então** existe evento `CLEARED` com o `user_id` do coach.
- **CA17** — **Dado** um pedido `PENDING` criado há 120 dias, **quando** a fila roda, **então**
  `LIBERACAO_SOLICITADA` aparece.
- **CA18** — **Dado** o cenário do CA6 mais 3 check-ins na semana de 02/11, todos com dor (maior
  `doresMusculares` 5), e 3 na de 09/11, 2 com dor (maior 3), **quando** o coach chama
  `GET /{id}/lesao/liberacao` em 28/11, **então** `semanas` traz 4 linhas (02/11, 09/11, 16/11,
  23/11) com `checkins` 3, 3, 4, 6, `comDor` 3, 2, 1, 0 e `maiorDor` `MODERADA`, `LEVE`, `LEVE`,
  `SEM_DOR`, e os três números são os mesmos da evidência da fila.
- **CA19** — **Dado** atleta com lesão ativa, **quando** ele marca "Moderada" no check-in,
  **então** o check-in é salvo com `doresMusculares = 5` (Sem dor 0, Leve 2, Forte 8) e nenhum
  campo novo é enviado. **Dado** atleta sem lesão, o check-in mostra o controle 0–10 de hoje.
- **CA20** — **Dado** pedido `PENDING` de tipo `LIBERADO_MEDICO`, **quando** o atleta chama
  `GET /me/lesao`, **então** recebe `temLesao = true` e o pedido com tipo, `PENDING` e data, e o
  front mostra a tela de espera com "liberado pelo médico" no passo 1 e "aguardando" no passo 2.
  Depois do CA9, a mesma chamada devolve `DECLINED` e "mais uma semana".
- **CA21** — **Dado** atleta sem lesão ativa, **quando** o coach chama
  `GET /{id}/lesao/liberacao`, **então** `409 SEM_LESAO_ATIVA`.
- **CA22** — **Dado** a tela "Liberação de lesão" aberta, **quando** o coach clica "Liberar…",
  **então** nenhuma chamada é feita e aparece o passo de confirmação; "Voltar" desfaz, e só
  "Confirmar liberação" chama `POST /{id}/lesao/liberacao`.

## Métrica de sucesso

Medidas pelos eventos de `tb_injury_event`. Com N pequeno no piloto, reportar os casos um a um, não
só a mediana.

- Tempo entre o atleta reportar a lesão e a primeira ação do coach (ciência, edição do plano ou
  liberação): < 24 h. Baseline: hoje não existe reporte, a lesão chega por fora do app.
- Tempo entre o pedido de liberação e a decisão do coach: < 48 h.
- Valor: atletas liberados sem novo `REPORTED` em 30 dias. É o sinal de que o retorno foi bem
  conduzido.
- Para o moat: a decisão do coach (confirmou, recusou, editou a carga do plano `RETURN_TO_TRAINING`
  depois) fica registrada e pode alimentar as sugestões semanais. O consumo fica fora desta change.

## Open Questions & Assumptions

- **Decidido (28/11):** reportar não reabre a semana atual; liberar não mexe na temporada. Com isso,
  depois de um reporte o coach age a partir do item `CRITICA` na fila (editar a semana, ou dar
  ciência).
- **Decidido (15/12, revê 03/12):** com lesão ativa, a dor do dia é pedida em 4 níveis e gravada
  no `doresMusculares` do check-in; continua sem campo novo. Limite: mistura dor muscular com dor
  da lesão. Campo `injuryPain` só se o piloto mostrar confusão.
- **Decidido (15/12):** voltam a tela "Liberação de lesão" com histórico semanal e a tela de
  espera em 3 passos; volume/longão editáveis e reancorar seguem cortados.
- **Premissa:** os 4 níveis gravam 0 / 2 / 5 / 8 (um valor dentro de cada faixa de leitura: 0,
  1–3, 4–6, 7–10). Trocar os valores não muda contrato.
- **Premissa:** "desde quando" é a data do primeiro `REPORTED` do episódio. Lesão que veio do
  cadastro ou do onboarding não tem essa data, e a tela mostra "—".
- **Decidido (03/12):** `add-pain-attention-signal` entra antes; esta faz o rebase.
- **Premissa:** lesão reportada pelo atleta é sempre segura de aplicar sem o coach, porque só reduz
  carga. Abuso (reportar para treinar menos) é problema de relação, não de segurança.
- **LGPD (desbloqueado em 03/12):** o texto do atleta é dado de saúde (dado sensível). O texto do
  reporte vira `descricaoLesao` e vai ao prompt da LLM, como a descrição de hoje. Arquivar no
  histórico estende essa ida a todas as gerações futuras.
  - **Decidido pelo founder (03/12):** o consentimento de dados sensíveis cobre o uso, desde que a
    Política informe. Isso é feito por `update-privacy-policy-injury-report`, que precisa estar em
    `production` antes do deploy que habilita o relato (task 0.2);
  - definir retenção: `deleteAtleta` é soft delete, então o `ON DELETE CASCADE` de
    `tb_injury_event` nunca dispara. Os textos de `tb_injury_event` são anonimizados no
    `deleteAtleta`, no mesmo padrão do ledger de LLM (`add-plan-generation-ledger`, D7), gravando
    `text = null` (o ledger faz `set responseJson = null`).
- **Aberto:** lesão ativa sem nenhum sinal por muitas semanas deveria gerar lembrete ao coach? Fora
  desta change; anotado para a fila.
- **Decidido (15/12):** os textos que o atleta lê usam "treinador" (como o CA9); o canvas foi
  ajustado.
- **Aberto:** por quanto tempo o resultado da decisão fica visível no check-in do atleta.
- **Decidido (16/12):** o atleta não edita a descrição depois de reportar; não há endpoint nem campo
  de edição, e um novo `POST /me/lesao` com lesão ativa registra outro `REPORTED` sem trocar
  `descricaoLesao`.

**Decisões da revisão de 16/12** (specs do delta, contra o código de `develop`):

- **Capabilities:** duas novas, `athlete-injury-clearance` e `coach-injury-attention` (ver
  "Capabilities").
- **`LESAO_JA_ATIVA` sai:** nenhum fluxo o produz (reportar com lesão ativa é permitido), então não
  está na lista de `code` do D6.
- **`PEDIDO_JA_PENDENTE`:** `code` do `409` do sinal de melhora com pedido pendente.
- **Sem lesão ativa:** `POST /{id}/lesao/liberacao` responde `409 SEM_LESAO_ATIVA`;
  `POST /{id}/lesao/ciencia` é idempotente (`204`, sem gravar evento) quando não há
  `LESAO_REPORTADA` em aberto.
- **Dias seguidos sem dor:** só conta o dia com evidência explícita (`doresMusculares = 0` ou
  realizado com sensações informadas e sem `DOR`); dia sem check-in nem realizado quebra a
  sequência.
- **Última dor vinda de `Sensacao.DOR`:** não tem nível 0–10; a evidência mostra "última dor 23/11 ·
  treino" (check-in mantém leve/moderada/forte).
- **`SugestaoCoachGeneratorJob`:** `LESAO_REPORTADA` e `LIBERACAO_SOLICITADA` entram em
  `MOTIVOS_IGNORADOS`.
- **Migration:** `V125` (V124 já é `add_derived_review_fields` em `develop`).

## Revisão ponytail (03/12)

Cortes aprovados pelo usuário em 03/12 (L → M):

- **Ordem invertida:** `add-pain-attention-signal` (S, pronta) entra antes. Esta segue bloqueada pela
  LGPD (task 0.1), e a outra não deve esperar só para evitar um rebase em 4 pontos.
- **D7 simplificada:** `lesaoVistaEm` (campo em dois DTOs, trava de linha, round-trip no front) virou
  a regra "não libera com reporte sem ciência". Ela usa o estado que a fila já calcula.
- **Telas:** sem tela própria de liberação (diálogo no Inbox), sem histórico semanal, sem escala de
  dor nova, sem tela de espera em 3 passos. Isso tira o endpoint/campo de perfil da antiga task 3.4
  e a task de ajuste do design. (Revisto em 15/12: três dessas telas voltaram; ver abaixo.)

## Revisão de 15/12

Conferência da spec contra o canvas, com decisão do founder (M → L):

- **Voltam ao escopo:** tela própria "Liberação de lesão" com o histórico de dor por semana; escala
  de dor de 4 níveis no check-in; tela de espera em 3 passos.
- **Seguem cortados:** volume e longão editáveis; reancorar a temporada.
- **Custo:** duas leituras novas (itens 11 e 12; tasks 2.4 e 3.5) e os blocos 4.2 e 4.3 maiores.
  Persistência, escritas, fila, D7 e a ordem com `add-pain-attention-signal` não mudam.
