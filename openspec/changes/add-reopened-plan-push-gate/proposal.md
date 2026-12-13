# Proposal: add-reopened-plan-push-gate

**Tamanho:** S · **Trilha:** Fast (só backend, sem schema, sem contrato de API; risco concentrado na
concorrência do push, coberto por `design.md`)
**Iniciativa:** INI-04
**Gaps:** GAP-141
**Decisões:** P-01 opção B (fundador, 2026-12-11); envio em voo resolvido na marcação (fundador, 2026-12-13); divisão em três changes (fundador, 2026-12-13)
**Origem:** add-reopened-plan-workout-freeze

## Status

- Nascida da divisão de `add-reopened-plan-workout-freeze` (2026-12-13), com `D6` e `D6b` já decididos
  lá. Aguardando DoR em `/menthoros-workflow:implement init`.
- **Depende de `add-reopened-plan-workout-freeze` mergeada em `develop`**: o gate lê o marcador
  `revisao_pendente` que aquela cria.
- **Restrição de promoção:** o PR `develop → main` só sai com as três changes da divisão mergeadas
  (`add-reopened-plan-workout-freeze`, esta e `add-reopened-plan-derived-views`).
- **`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.** Implementação, PR e deploy exigem autorização
  separada do fundador. Nenhum gap é fechado por esta spec nem pelo merge.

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
3. **Marcação resiliente a conflito** (`D6c`): conflito otimista na marcação é refeito uma vez com
   releitura, em vez de deixar o treino preso em `SINCRONIZANDO`.
4. **Revisão que torna o treino não exportável** (`D6d`): o retry que encontra treino não exportável
   com vínculo externo remove o evento antigo do dispositivo.

## Non-goals

- Lock durante a chamada HTTP (descartado em `D6b`).
- Alerta ou limite para crescimento de `AGUARDANDO_RETRY` por falso positivo de versão (registrado
  como risco).
- O caso pré-existente de `atualizarTreinoVinculado` em plano `APROVADO` não reenviar ao relógio
  (`D8` da mãe; a caminho do Hermes).

## Critérios de aceite

| # | Critério | Verificação |
|---|---|---|
| `N7g` | **Given** treino em revisão com retry pendente, **When** o scheduler roda, **Then** nada é enviado, o estado de sincronização não muda e a versão aprovada no dispositivo não é apagada; na re-aprovação o conteúdo novo é enviado | teste de service |
| `N7k` | **Given** envio em andamento com o conteúdo aprovado anterior, **When** o treinador edita e aprova antes do fim e o envio termina com sucesso, **Then** o treino fica em `AGUARDANDO_RETRY` com o vínculo preservado, e o retry seguinte envia a versão nova no mesmo evento | teste de service |
| `N7n` | **Given** o cenário de `N7k`, **When** o envio antigo falha na última tentativa, **Then** o treino não vai a `ERRO_PERMANENTE`: volta a `AGUARDANDO_RETRY` com tentativas zeradas | teste de service |
| `N7o` | **Given** conflito de versão durante a marcação, **Then** a marcação é refeita e o treino não fica em `SINCRONIZANDO` | teste de service |
| `N7p` | **Given** revisão aprovada que transforma o treino em `DESCANSO` enquanto um envio estava no ar, **When** o retry processa o treino, **Then** o evento antigo é removido do dispositivo | teste de service |
| — | Suíte verde | `./mvnw clean verify` |

## Métrica de sucesso

Zero envio de treino em revisão ao dispositivo, e zero revisão aprovada que não chega ao dispositivo,
medidos pelos testes `N7g`, `N7k`, `N7n`–`N7p`.

## Impact

- **Repositório:** `menthoros-backend`. Sem migration, sem contrato de API.
- **Specs:** `athlete-plan-visibility` ganha o requisito "Treino em revisão não vai ao dispositivo".

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Falso positivo de versão (escrita de execução durante o HTTP) gera reenvio | Upsert idempotente no mesmo evento; custo aceito em `D6b` |
| `AGUARDANDO_RETRY` cresce sem alerta | Fora do escopo; acompanhar no V1 |
| Remoção do evento antigo apaga evento errado | `removerOrfaos` já filtra pelo prefixo do canal e recebe o conjunto dos treinos atuais da data (`D6d`) |

## Open Questions & Assumptions

1. `D6c` e `D6d` vêm da segunda rodada do Codex sobre a mãe (2026-12-13) e não passaram pelo DoR.
   Confirmar no DoR desta change.
