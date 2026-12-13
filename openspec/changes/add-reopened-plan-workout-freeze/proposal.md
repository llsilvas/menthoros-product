# Proposal: add-reopened-plan-workout-freeze

**Tamanho:** M · **Trilha:** Full (schema — coluna nova por migration aditiva; contrato de API do plano
do atleta; dois repositórios; risco de autorização; incerteza de design sobre o que o atleta vê no
treino em revisão)
**Iniciativa:** INI-04
**Gaps:** GAP-141
**Decisões:** P-01 opção B com marcador novo (fundador, 2026-12-11), Q1 selo sem conteúdo, Q2 recusar exclusão, Q3 destaque na fila, Q5 antes do pilot (fundador, 2026-12-12), R86-D08, G7-D04 alternativa B
**Evidências:** HND-INI-04-20261210, EV-20261205-277, EV-20261205-278, EV-20261205-279, EV-20261205-280, EV-20261205-281

## Status

- Proposta inicial (2026-12-11) — aguardando DoR em `/menthoros-workflow:implement init`.
- **Dividida em 2026-12-13 (fundador), depois da segunda rodada do DoR.** Esta change fica com o
  marcador e o gate de leitura. Saíram:
  - `add-reopened-plan-push-gate` — push ao dispositivo respeita o marcador (`D6`, `D6b`);
  - `add-reopened-plan-derived-views` — origem de treino movido, volume aprovado e análise do
    realizado (`D5` origem, `D5b`, `D8b`).

  As duas dependem desta e podem correr em paralelo depois dela. **Restrição de promoção:** o PR
  `develop → main` só sai com as três mergeadas em `develop`. Sozinha, esta change deixa a edição em
  revisão vazar pelo retry de push, pelo volume semanal, pela análise e pelo dia de origem de treino
  movido. Em `develop` (testes) cada uma entra sozinha.
- **Depende de `fix-athlete-visibility-predicate`** — **satisfeita**: mergeada em `develop` no PR #286
  (`c7dce3d`, 2026-12-12); conferido na task 0.1. Esta change acrescenta uma cláusula à consulta e ao
  predicado único que aquela criou.
- **`IMPLEMENTATION_AUTHORIZATION = GRANTED`** (fundador, 2026-12-13, no `/implement init` depois do DoR
  READY da rodada 3). Deploy em produção e fechamento de gap continuam exigindo decisão separada. Nenhum gap é fechado por esta spec nem pelo merge.
- `GAP-141` é `CANDIDATE`: o ramo de reabertura nunca foi exercitado em produção (0 de 10 planos com
  `motivo_reabertura`). O mecanismo está provado por código; a consequência funcional não foi
  observada. Nenhum incidente é declarado.

## Decisão do fundador (2026-12-11)

**`P-01` = opção `B`, com marcador novo por treino.** Plano reaberto por prova continua visível ao
atleta, marcado como em revisão; treino alterado durante a reabertura não é entregue ao atleta até a
re-aprovação. A alteração é registrada em estado novo (migration aditiva). Sem entidade de versão da
semana.

A decisão foi tomada conhecendo o achado abaixo, que corrige a premissa do handoff.

**Questão aberta 5 (2026-12-12): entra antes do pilot.** O fundador decidiu não esperar o primeiro uso
real de reabertura por prova, mesmo com 0 de 10 planos reabertos em produção. Isso não autoriza a
implementação: as questões 1, 2, 3 e 6 continuam abertas, e o DoR só roda depois delas.

**Questões abertas 1, 2 e 3 (2026-12-12)**: o fundador aceitou as três recomendações da revisão de
produto.

1. **O que o atleta vê:** o dia aparece com selo e sem conteúdo. Fica a premissa atual.
2. **Exclusão durante a reabertura:** recusada pela API, com mensagem pedindo que o treinador edite.
   Sai dos Non-goals e vira requisito.
3. **Reabertura esquecida:** a fila de atenção destaca plano reaberto com treino em revisão para hoje
   ou amanhã. Nunca publica sozinho por prazo. Entra no escopo; se o custo tirar a change do tamanho
   `M`, vira change própria (decisão na revisão do desenho, questão 6).

## Why

Quando uma prova entra ou sai de uma semana já aprovada, o plano volta para `AGUARDANDO_REVISAO` na
mesma linha e continua visível ao atleta — decisão deliberada (`prova-no-plano-semanal`, D4), para ele
não perder a semana. O efeito colateral: tudo que o treinador editar enquanto revisa chega ao atleta na
hora, sem aprovação e sem aviso. O atleta pode executar um rascunho.

Para o treinador, isso tira a liberdade de revisar: ou ele edita sabendo que cada salvamento já é
publicação, ou evita mexer. O botão "aprovar" de uma semana reaberta não controla nada.

## Verificação no HEAD atual

`develop` do `menthoros-backend` em `d4ae47d3f6a931458ec98e7f1b90db68274b1fb5` (2026-12-11). Leitura
estática.

| # | Mecanismo | Local | Parecer |
|---|---|---|---|
| `M5` | Predicado admite plano reaberto | `PlanoSemanalRepository:196-206` | `APPLICABLE` |
| `M6` | Reabertura muta a mesma linha, sem versão | `PlanoReviewServiceImpl.reabrirRevisao` | `APPLICABLE` |
| `M7` | Edição aceita em `AGUARDANDO_REVISAO` | `TreinoPlanejadoServiceImpl:316-322` | `APPLICABLE` |

**Achado que corrige o handoff §5.5.** O handoff sustenta que a opção `B` não exige estado novo porque
"a tabela append-only de edição pós-aprovação já tem `planned_workout_id`". Não vale para a janela de
reabertura. Em `TreinoPlanejadoServiceImpl:136-166`, o registro em
`tb_planned_workout_post_approval_edit` e a marca `edited_after_approval_at` só acontecem quando
`reviewStatus == APROVADO`. Com o plano reaberto (`AGUARDANDO_REVISAO`), a edição cai no ramo `else`:
liga `editadoPeloCoach` e não deixa rastro de quando nem do que mudou. **Hoje é impossível distinguir,
por dado, um treino editado durante a reabertura de um treino intocado.** Daí o marcador novo.

Consequência secundária do mesmo ramo: edição durante a reabertura não dispara push ao dispositivo; o
reenvio acontece na re-aprovação (`PlanoAprovadoEvent`). Isso é consistente com a opção `B` e não muda.

## What Changes

1. **Marcador por treino** em `tb_treino_planejado`: `revisao_pendente boolean not null default false`
   (migration aditiva).
2. **Marcação:** toda escrita do treinador em treino de plano reaberto (editar, mover de data, criar)
   liga o marcador.
3. **Limpeza:** aprovar o plano desliga o marcador de todos os treinos dele, na mesma transação.
4. **Predicado por treino:** a consulta de treinos visíveis ao atleta (criada em
   `fix-athlete-visibility-predicate`) passa a excluir treino com marcador ligado. Vale de uma vez
   para treino do dia, pular hoje e home.
5. **Plano do atleta:** a resposta com papel `ATLETA` informa que o plano está em revisão e quais dias
   têm treino em revisão; o conteúdo desses treinos não é entregue.
6. **Front do atleta:** selo "em revisão pelo treinador" no plano e no dia afetado.
7. **Exclusão recusada:** excluir treino de plano reaberto responde erro de domínio pedindo que o
   treinador edite (questão 2).
8. ~~**Fila de atenção**~~: **saiu para `add-reopened-plan-attention-highlight`** (fundador, 2026-12-12;
   `design.md` `D10`).
9. ~~**Push respeita o marcador**~~: **saiu para `add-reopened-plan-push-gate`** (divisão, 2026-12-13).
10. **Edição, aprovação e reabertura serializadas** por lock do plano (`D7`, `PM-4`).
11. ~~**Origem de treino movido, volume aprovado e análise do realizado**~~: **saíram para
    `add-reopened-plan-derived-views`** (divisão, 2026-12-13).

## Non-goals

- Entidade de versão da semana e prova histórica de "como a semana estava quando foi aprovada"
  (opção `C`). `GAP-141` fica **parcialmente** coberto: a exposição de rascunho é contida; a prova
  histórica não existe. Não declarar o gap coberto por inteiro.
- Mostrar ao atleta o conteúdo anterior do treino editado. O treino em revisão fica oculto, não
  congelado no valor antigo (ver questão aberta 1).
- Alterar a decisão D4 de `prova-no-plano-semanal`: o treino `PROVA` inserido pela reabertura continua
  visível.
- Edição em plano `APROVADO` (`coach-editar-treino-aprovado`): continua publicando na hora — ali a
  edição é o ato de autoridade do treinador.
- Destaque na fila de atenção (questão 3): change própria `add-reopened-plan-attention-highlight`.
- Push ao dispositivo (`add-reopened-plan-push-gate`) e agregados/derivados do plano e do realizado
  (`add-reopened-plan-derived-views`).
- `GAP-111`, `GAP-131`, `GAP-148`, `GAP-149`, `GAP-153`, `GAP-159`.

## Critérios de aceite

| # | Critério | Verificação |
|---|---|---|
| `A5` | Comportamento de plano reaberto segue a opção `B`, com asserção própria | cenários `N6`, `N7`, `N7a`–`N7f`, `N7h`–`N7j` |
| `N6` | **Given** plano reaberto sem treino alterado, **Then** todos os treinos visíveis ao atleta e o plano marcado como em revisão | teste com fixture |
| `N7` | **Given** plano reaberto e treino de hoje editado pelo treinador depois da reabertura, **Then** o treino do dia não é esse treino (dia sem treino, ou outro treino visível da data), home não o traz, e o plano do atleta lista o dia como em revisão sem o conteúdo | teste com fixture |
| `N7a` | **Given** o treino de `N7`, **When** o atleta tenta pular, **Then** erro de domínio se não há outro treino visível na data (senão o pulo vale para o visível), e a linha em revisão inalterada | teste com fixture |
| `N7b` | **Given** o treino de `N7`, **When** o treinador aprova o plano, **Then** o treino editado volta a ser visível e o marcador está desligado em todos os treinos do plano | teste com fixture |
| `N7c` | **Given** treino criado ou movido de data durante a reabertura, **Then** tratado como `N7` | teste com fixture |
| `N7d` | **Given** plano `APROVADO` (não reaberto) e treino editado pelo treinador, **Then** o marcador não liga e o treino continua visível (não regressão de `coach-editar-treino-aprovado`) | teste de não regressão |
| `N7e` | **Given** plano reaberto, aprovado e reaberto de novo sem nova edição, **Then** nenhum treino está em revisão | teste com fixture |
| `N7f` | **Given** plano reaberto, **When** o treinador exclui um treino, **Then** erro de domínio pedindo edição e treino inalterado; em plano nunca aprovado a exclusão continua | teste com fixture |
| `N7h` | **Given** edição de treino e aprovação do mesmo plano concorrentes, em qualquer ordem, **Then** nenhum treino termina em revisão com o plano `APROVADO` | teste concorrente com banco real |
| `N7i` | **Given** plano reaberto, **When** a prova vinculada é editada (atleta ou treinador), **Then** o treino `PROVA` é atualizado e continua visível | teste com fixture |
| `N7i'` | **Given** plano reaberto, **When** o treinador edita o treino vinculado à prova e depois a prova é editada, **Then** o treino não entra em revisão e continua visível | teste com fixture |
| `N7i''` | **Given** plano reaberto, **When** o treinador converte treino comum em `PROVA`, cria `PROVA` sem vínculo, ou converte o vinculado em outro tipo, **Then** o treino entra em revisão | teste com fixture |
| `N7h'` | Fluxo com mais de um plano (troca de data da prova) trava as semanas no início, em ordem crescente de `semanaInicio` (`D7`) | teste da ordem dos locks (task 2.8) |
| `N7j` | **Given** treino em revisão, **When** o atleta usa escrita por ID ou registro manual, **Then** mesmo 404 de ID inexistente, com o mesmo corpo, e nenhum vínculo | IT de comportamento (task 3.5) |
| — | Suíte dos dois repositórios verde; isolamento por tenant preservado | `./mvnw clean verify`; `npm run lint && npm run build && npm run test:run` |

## Métrica de sucesso

**Zero treinos alterados durante a reabertura entregues ao atleta antes da re-aprovação**, medido
pelos testes `N7`–`N7c`. Para a rotina do treinador: ele edita a semana reaberta quantas vezes
precisar e o atleta só recebe o resultado quando ele aprova — um ato de publicação por revisão, em vez
de um por salvamento.

Em produção, acompanhar depois do deploy pelo contador `plano_treino_revisao_marcado_total`
(transições de treino para revisão; `V2`). Hoje a base é zero (ramo nunca exercitado).

## Impact

- **Repositórios:** `menthoros-backend` (principal) e `menthoros-front` (selo no plano do atleta).
- **Schema:** migration aditiva `V123`, sem `DROP`: `revisao_pendente` (default `false`) em
  `tb_treino_planejado` (design `D1`).
- **Contrato de API (aditivo):** `PlanoSemanalOutputDto` ganha `emRevisao` (boolean) e
  `diasEmRevisao` (lista de datas), preenchidos só para `ATLETA` (`D5`). Cliente OpenAPI do front
  regenerado.
- **Specs:** `athlete-plan-visibility` ganha o requisito de treino em revisão.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Caminho de escrita do treinador que não liga o marcador (edição em lote, regeneração, drag-and-drop de data) | Task 0 lista todos os pontos de escrita em treino planejado; teste por caminho. Caminho não coberto = rascunho vazando, que é o defeito original |
| Treinador reabre, edita e esquece de aprovar: atleta fica com buraco no dia indefinidamente | O selo informa o atleta; o destaque na fila de atenção vem em `add-reopened-plan-attention-highlight` (`D10`). Nunca publica sozinho por prazo |
| Marcador não limpo na aprovação deixa treino aprovado oculto | Limpeza na mesma transação da aprovação, no caminho de aprovação (`:116`; `:275` é rejeição e não precisa limpar); `N7b` e `N7e` |
| O que a própria reabertura escreve além do treino `PROVA` (ex.: ajuste automático de treinos vizinhos) não foi medido | Task 0 mede. Se o sistema altera outros treinos ao reabrir, decidir se ligam o marcador antes de implementar |
| Atleta executa o treino antigo que já está no relógio enquanto o novo está em revisão | Comportamento atual do canal (o push só acontece na re-aprovação); fora do escopo, registrado |
| Resposta do plano compartilhada com o treinador (`montarOutputDto`) omitir treino para o papel errado | Omissão condicionada a `apenasAprovados`; teste com papel `TECNICO` conferindo que o treinador vê tudo |

## Pre-mortem (2026-12-11, Codex `adversarial-review`)

Veredito `needs-attention`: **o desenho não está pronto para implementação.** Revisão estática contra
`d4ae47d`, sem execução. Achados que tocam esta change, nenhum relido por mim além do indicado:

| # | Achado | Efeito no desenho |
|---|---|---|
| `PM-3` | **O retry de push envia o rascunho ao relógio.** Aprovação com push falho deixa o treino em `AGUARDANDO_RETRY`/`ERRO_TEMPORARIO`; reaberto o plano e editado o treino, `IntervalsIcuRetrySchedulerImpl` reprocessa e `IntervalsIcuPushProcessor` converte o conteúdo atual sem olhar revisão | Contradiz a frase "edição durante a reabertura não dispara push" da verificação acima — vale para evento novo, não para retry pendente. Conferido nesta sessão: o scheduler não tem filtro de `reviewStatus`. O gate precisa entrar no processador (`M8`), que estava em Non-goals |
| `PM-4` | **Corrida entre edição e aprovação.** Uma edição lê o plano reaberto, a aprovação limpa os marcadores em lote, a edição grava `revisao_pendente = true` depois. O `update` em lote não incrementa `@Version` do treino e a edição só de descrição não toca o plano. Resultado: plano `APROVADO` com treino oculto para sempre | `D3` precisa de coordenação (lock do plano antes de ler o estado, ou limpeza que respeite versionamento) e de teste concorrente |
| `PM-5` | **Edição de prova reescreve a prescrição por outro caminho.** `PUT` de prova (`ATLETA`/`TECNICO`/`ADMIN`) chama `ProvaNoPlanoService.atualizarTreinoVinculado`, que sobrescreve descrição, ritmo, duração e distância do treino `PROVA` | `D2` não alcança esse caminho; e a premissa 3 ("o atleta não edita treino") é falsa por via indireta |
| `PM-6` | **Escrita por ID e análise do realizado** (`PM-1`, `PM-2` da change irmã) valem aqui também: treino com `revisao_pendente` continua alterável por ID e visível na análise | escrita por ID: `D4`/`N7j`; análise: decidido 2026-12-13 (comparação omitida), movida para `add-reopened-plan-derived-views` |
| — | `PlanoReviewServiceImpl:275` é **rejeição**, não um segundo caminho de aprovação | Erro meu, corrigido em `D3` e na tabela de riscos. Conferido |

`PM-3` e `PM-4` são defeitos de desenho, não lacunas de teste. **Revisão do desenho em 2026-12-12**:
`PM-3` → `D6` (gate em `claimNaTx` e no filtro do retry; desde 2026-12-13 em `add-reopened-plan-push-gate`), `PM-4` → `D7` (lock pessimista do plano em
edição, aprovação e reabertura; limpeza por entidade, sem `update` em lote), `PM-5` → `D8` (treino
`PROVA` editado pela prova não liga o marcador), `PM-6` → `D4` (constante de treino também na escrita
por ID e no registro manual). O DoR com nova passada do Codex ainda não rodou.

## Product review (2026-12-11, `product-reviewer`)

**Veredito: Refine.** O valor para o treinador é real — hoje cada salvamento numa semana reaberta é
uma publicação, e a change troca isso por um ato de publicação por revisão. Fica em Refine até o
fundador responder as questões abertas 1, 2 e 3. Recomendações do revisor, **não decisões**:

| Questão | Recomendação | Efeito na spec se aceita |
|---|---|---|
| 1 — o que o atleta vê | Manter "sem conteúdo, com selo". Mostrar o conteúdo antigo pode mandar o atleta executar um treino que o treinador já descartou | nenhum — é a premissa atual |
| 2 — exclusão na reabertura | Recusar exclusão em plano reaberto, com mensagem clara pedindo edição. Sumiço silencioso é pior que o selo | acrescenta um requisito e uma task no bloco 2; muda o fluxo do treinador |
| 3 — reabertura esquecida | Destacar na fila de atenção os planos reabertos com treino em revisão para hoje ou amanhã. Nunca publicar sozinho por prazo — tiraria o treinador do circuito | acrescenta escopo na fila de atenção; pode virar change própria |

Premissas que o revisor apontou como não declaradas, agora registradas:

- Se a reabertura por prova alterar treinos vizinhos automaticamente, eles não ligam o marcador e
  vazam. A task 0.3 mede e manda parar; a premissa 4 abaixo declara.
- O atleta com o treino antigo no relógio continua executando-o enquanto o novo está em revisão. O
  selo no app não alcança o relógio. Continua fora do escopo, e é uma limitação real da opção `B`.
- Sem sinal de produção: 0 de 10 planos reabertos. A change pode esperar o primeiro uso real de
  reabertura por prova — decisão de prioridade do fundador (questão aberta 5).

## Open Questions & Assumptions

**Premissas**

1. `fix-athlete-visibility-predicate` está mergeada e a consulta `findVisiveisParaAtletaNoPeriodo`
   existe.
2. "Plano reaberto" = `AGUARDANDO_REVISAO` com `motivo_reabertura` preenchido — a mesma definição do
   predicado atual.
3. Edição durante a reabertura é sempre do treinador (`TECNICO`/`ADMIN`); o atleta não edita treino.
   **Corrigida (2026-12-12, `D8`)**: o atleta altera o treino `PROVA` ao editar a prova, e essa
   escrita fica visível de propósito — o conteúdo vem da prova, não da prescrição.
4. A reabertura por prova só escreve o treino `PROVA`; não altera treinos vizinhos. **Verificada
   (2026-12-12, task 0.3)**: remove os `PENDENTE` da data da prova e insere o `PROVA`; nenhum vizinho.

**Em aberto**

1. ~~**O que o atleta vê no dia em revisão.**~~ **Respondida (2026-12-12): selo sem conteúdo.** Assumido: o dia aparece com o selo e sem conteúdo.
   Alternativa: mostrar o treino como estava antes da edição — exige guardar o snapshot anterior
   também na reabertura (estender o caminho de `PostApprovalEditRecorder`) e renderizar a partir dele.
   Mais fiel ao "congelar", bem mais código. Decisão de produto; a spec segue a premissa.
2. ~~**Exclusão durante a reabertura.**~~ **Respondida (2026-12-12): recusar.** Assumido antes: fora do escopo, com a limitação declarada. Alternativa
   barata: recusar exclusão em plano reaberto e pedir que o treinador edite. Muda o fluxo do treinador.
3. ~~**Reabertura sem re-aprovação.**~~ **Respondida (2026-12-12): destaque na fila de atenção, sem publicação automática.** Vale um lembrete ao treinador além da fila de atenção atual?
4. ~~**Texto do selo** para o atleta e da mensagem de recusa de `D9`.~~ **Respondida (fundador, 2026-12-13,
   via `ux-copy`):** topo do plano "Seu coach está ajustando este plano. Os dias marcados voltam assim que
   ele aprovar."; dia "Treino em ajuste / Seu coach está mudando este treino. Ele aparece aqui quando for
   aprovado."; recusa "Não dá para excluir treinos enquanto o plano está em revisão. Edite o treino (para
   tirar a carga, troque por descanso); o atleta vê a mudança quando você aprovar."
6. ~~**Revisão do desenho por `PM-3`, `PM-4` e `PM-5`.**~~ **Revisado (2026-12-12)**: `D6`, `D7`, `D8`
   no `design.md`. Destaque na fila saiu para change própria (fundador, 2026-12-12); tamanho
   continua `M`. A opção `B` segue mais barata que a `C`. Falta o DoR.
   Texto original: Gate no processador de push, coordenação entre
   edição e aprovação, e tratamento da edição de prova. Os três aumentam o esforço; `PM-3` tira `M8`
   dos Non-goals. Vale reavaliar se o tamanho continua `M` e se a opção `B` segue sendo a mais barata
   frente à `C`.
5. ~~**Prioridade:** entra antes do pilot ou espera o primeiro uso real de reabertura por prova?~~
   **Respondida (fundador, 2026-12-12): entra antes do pilot.**
