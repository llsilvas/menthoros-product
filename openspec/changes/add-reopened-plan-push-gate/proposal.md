# Proposal: add-reopened-plan-push-gate

**Tamanho:** S · **Trilha:** Fast (só backend, sem schema, sem contrato de API; risco concentrado na
concorrência do push, coberto por `design.md`)
**Iniciativa:** INI-04
**Gaps:** GAP-141
**Decisões:** P-01 opção B (fundador, 2026-12-11); envio em voo resolvido na marcação (fundador, 2026-12-13); divisão em três changes (fundador, 2026-12-13)
**Origem:** add-reopened-plan-workout-freeze

## Status

- Nascida da divisão de `add-reopened-plan-workout-freeze` (2026-12-13), com `D6` e `D6b` já decididos
  lá.
- **DoR rodada 1 (2026-12-13):** spec-reviewer READY condicionado; Codex NOT READY (2 críticos, 4
  importantes, todos conferidos no código). Revisão: `D6d` refeito (reprocessa o plano pelo
  listener), `D6e` novo (claim perdido suspende a reconciliação), `D6c` estendido ao claim e com o
  limite do segundo conflito declarado, prazo de entrega corrigido para 5–20 min.
- **DoR rodada 2 (2026-12-13):** spec-reviewer READY condicionado (plano sem `JOIN FETCH` na query do
  retry); Codex NOT READY (1 crítico: treino em revisão com envio no ar escapava do `D6e`; 1
  importante: `D6d` decidia pelo candidato velho; 1 menor: estado residual do segundo conflito no
  claim). Os três procedem no código. Revisão: gate depois da checagem de envio em andamento,
  `vinculoRemovido` vindo do claim, `JOIN FETCH t.planoSemanal`, estados residuais do `N7o`
  separados.
- **DoR rodada 3 (2026-12-13):** Codex NOT READY (1 crítico: envio concluído entre a carga do lote e
  o claim deixava o id velho decidir a remoção no Garmin); rodadas 2 e 3 confirmaram resolvidos os
  demais. Revisão: `externalIdRelido` no resultado, usado pelo listener; `N7s` novo.
- **DoR rodada 4 (2026-12-13): READY.** Codex READY, sem achado novo; spec-reviewer READY
  condicionado na rodada 2, com os itens dele incorporados. Branch `feat/add-reopened-plan-push-gate`.
- Dependência satisfeita: `add-reopened-plan-workout-freeze` mergeada em `develop` em 2026-12-13
  (backend #290, `18a7ea65`).
- **Restrição de promoção:** o PR `develop → main` só sai com as três changes da divisão mergeadas
  (`add-reopened-plan-workout-freeze`, esta e `add-reopened-plan-derived-views`).
- **Implementação autorizada pelo fundador (2026-12-13).** PR e deploy seguem o fluxo normal; nenhum
  gap é fechado por esta spec nem pelo merge.

## Why

Com o marcador da change-mãe, o app do atleta deixa de mostrar o treino em revisão. O relógio não:
todos os gatilhos de push (aprovação, edição, retry a cada 15 min) terminam em
`IntervalsIcuPushProcessor.claimNaTx`, que converte o conteúdo atual sem olhar revisão (`PM-3` do
pre-mortem da mãe). Um treino com retry pendente leva o rascunho ao relógio.

E o caminho inverso também falha: um envio já no ar quando o treinador edita e aprova termina
marcando `SINCRONIZADO` com o conteúdo anterior, e a revisão aprovada nunca chega ao relógio.

## What Changes

1. **Gate no processador** (`D6`): treino em revisão sai do claim com `EM_REVISAO`, sem mutar o estado
   de sincronização e sem consumir tentativa; o retry não o seleciona; o evento aprovado anterior não
   vira órfão.
2. **Envio em voo** (`D6b`): a marcação confere a versão do treino guardada no claim; se mudou, o treino
   volta a `AGUARDANDO_RETRY` com tentativas zeradas, em vez de `SINCRONIZADO` ou `ERRO_PERMANENTE`.
3. **Claim e marcação resilientes a conflito** (`D6c`): conflito otimista no claim ou na marcação é
   refeito uma vez com releitura, em vez de perder o envio ou deixar o treino preso em
   `SINCRONIZANDO`.
4. **Revisão que torna o treino não exportável** (`D6d`): o retry que encontra treino não exportável
   com vínculo externo reprocessa o plano pelo caminho do listener, que remove o evento antigo e
   preserva os treinos em revisão.
5. **Claim perdido suspende a reconciliação** (`D6e`): um lote com claim perdido não remove órfãos,
   para não apagar do Garmin um treino que o envio em voo acabou de criar.

## Non-goals

- Lock durante a chamada HTTP (descartado em `D6b`).
- Alerta ou limite para crescimento de `AGUARDANDO_RETRY` por falso positivo de versão (registrado
  como risco).
- O caso pré-existente de `atualizarTreinoVinculado` em plano `APROVADO` não reenviar ao relógio
  (`D8` da mãe; a caminho do Hermes).
- Recuperação automática de claim expirado em `SINCRONIZANDO` (follow-up; mexe na invariante do
  retry). Limite declarado no `N7o`.
- Remoção pendente persistida para quando `removerOrfaos` falha (exigiria schema; limite em `D6d`).
- Coordenação entre envio em voo e reconciliação além de suspendê-la (`D6e`).

## Critérios de aceite

| # | Critério | Verificação |
|---|---|---|
| `N7g` | **Given** treino em revisão com retry pendente, **When** o scheduler roda, **Then** nada é enviado, o estado de sincronização não muda e a versão aprovada no dispositivo não é apagada; na re-aprovação o conteúdo novo é enviado | teste de service |
| `N7k` | **Given** envio em andamento com o conteúdo aprovado anterior, **When** o treinador edita e aprova antes do fim e o envio termina com sucesso, **Then** o treino fica em `AGUARDANDO_RETRY` com o vínculo preservado, e um retry seguinte (5 a 20 min) envia a versão nova no mesmo evento | teste de service |
| `N7n` | **Given** o cenário de `N7k`, **When** o envio antigo falha na última tentativa, **Then** o treino não vai a `ERRO_PERMANENTE`: volta a `AGUARDANDO_RETRY` com tentativas zeradas | teste de service |
| `N7o` | **Given** um conflito de versão no claim ou na marcação, **Then** a operação é refeita uma vez com releitura e o treino não fica em `SINCRONIZANDO`. Dois conflitos seguidos não relançam (limite declarado): no claim, o treino fica no estado da escrita concorrente; na marcação, em `SINCRONIZANDO`; nos dois casos até o próximo evento | teste de service |
| `N7p` | **Given** revisão aprovada que transforma o treino em `DESCANSO` enquanto um envio estava no ar, **When** o retry processa o treino, **Then** o plano é reprocessado e o evento antigo é removido do dispositivo | teste de service |
| `N7q` | **Given** dois treinos do plano no dispositivo, um em revisão já transformado em `DESCANSO`, **When** o plano é reprocessado, **Then** o evento aprovado do treino em revisão não é removido | teste de service |
| `N7r` | **Given** um lote em que algum treino sai com claim perdido, **When** o lote termina, **Then** nenhum órfão é removido naquele lote | teste de service |
| `N7s` | **Given** um treino em revisão carregado no lote sem vínculo, cujo envio concorrente grava o vínculo antes do claim, **When** o lote reconcilia, **Then** o treino recém-enviado não é removido | teste de service |
| — | Suíte verde | `./mvnw clean verify` |

## Métrica de sucesso

Zero envio de treino em revisão ao dispositivo, e zero revisão aprovada que não chega ao dispositivo,
medidos pelos testes `N7g`, `N7k`, `N7n`–`N7s`.

## Impact

- **Repositório:** `menthoros-backend`. Sem migration, sem contrato de API.
- **Specs:** `athlete-plan-visibility` ganha o requisito "Treino em revisão não vai ao dispositivo".

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Falso positivo de versão (escrita de execução durante o HTTP) gera reenvio | Upsert idempotente no mesmo evento; custo aceito em `D6b` |
| `AGUARDANDO_RETRY` cresce sem alerta | Fora do escopo; acompanhar no V1 |
| Remoção do evento antigo apaga evento errado | Reconciliação só pelo caminho do listener, com treino em revisão no conjunto (`D6d`, `N7q`); lote com claim perdido não reconcilia (`D6e`, `N7r`) |
| Órfão fica no dispositivo (remoção falhou, ou lote com claim perdido) | Limite aceito; sai na próxima reconciliação do plano (`D6d`, `D6e`) |
| Reprocessar o plano no retry reenvia os demais treinos | Upsert idempotente; só no caso `D6d` |

## Open Questions & Assumptions

1. ~~`D6c` e `D6d` não passaram pelo DoR.~~ Passaram na rodada 1 (2026-12-13): mecanismos
   confirmados no código; `D6d` refeito e `D6c` estendido.
2. **Escolha do agente, reversível pelo fundador:** `D6e` suspende a reconciliação num lote com claim
   perdido, em vez de coordenar o envio em voo com a limpeza. O DoR perguntou ao fundador e a resposta
   foi "siga". Preferi o erro que deixa um órfão por mais tempo ao que apaga um treino válido.
