# Design: add-reopened-plan-push-gate

Referências de linha medidas em `develop` do backend em `8135f3d` (2026-12-13). `D6` e `D6b` vêm de
`add-reopened-plan-workout-freeze`, onde foram decididos; `D6c` e `D6d` vêm da segunda rodada do Codex
sobre aquela spec. Pressupõe o marcador `revisao_pendente` da mãe.

## D6 — Gate no processador de push (`PM-3`)

Os três gatilhos de push (`IntervalsIcuPushListener.onPlanoAprovado`, `WorkoutEditedPushListener` e
`IntervalsIcuRetrySchedulerImpl`, a cada 15 min) terminam em `IntervalsIcuPushProcessor.claimNaTx`,
que relê o treino por ID antes de converter. O Garmin usa o mesmo caminho. É o ponto único.

- Logo depois do reload e antes do claim: treino com `revisaoPendente` sai com um resultado novo,
  `ProcessamentoResultado.EM_REVISAO`, **sem mutar** o estado de sincronização (o gate fica antes de
  `registrarTentativaSincronizacao`, então não consome tentativa).
- `EM_REVISAO` **não** entra na lista de saída antecipada de `IntervalsIcuPushListener.processarTreino`
  (hoje `NAO_EXPORTAVEL` e `NAO_ENCONTRADO`). Se entrasse, o `externalId` atual sairia do conjunto e
  `removerOrfaos` apagaria do relógio a versão aprovada que o atleta tem.
- `findAllAguardandoRetryIntervalsIcu` ganha `and t.revisaoPendente = false`. Sem isso o scheduler
  pega o mesmo treino a cada ciclo até a aprovação.
- Na re-aprovação o marcador é limpo (`D3` da mãe) antes do commit, e o `PlanoAprovadoEvent`
  (AFTER_COMMIT) reenvia a semana com o conteúdo novo — o listener processa todos os treinos do plano,
  em qualquer status.

O atleta continua com a versão aprovada anterior no relógio até a re-aprovação.

## D6b — Envio em voo: versão conferida na marcação (decidido 2026-12-13)

O push roda em três tempos (`processar`): claim na TX-A, HTTP fora de transação, marcação na TX-B
(`marcarNaTx`). Se o treinador edita e aprova enquanto o HTTP está no ar, o push da aprovação encontra
o treino em `SINCRONIZANDO` dentro da janela e sai com `CLAIM_PERDIDO`; o push antigo termina e a TX-B
grava `SINCRONIZADO` com o conteúdo anterior. O conteúdo no ar é a versão aprovada anterior (o claim
converteu antes da edição); o defeito é só a marcação.

- A TX-A guarda a `@Version` do treino depois do `saveAndFlush` do claim, no `ClaimResultado`.
- A TX-B compara com a versão relida. **Diferente, houve escrita durante o envio**, e o resultado do
  envio antigo não descreve o conteúdo atual:
  - sucesso: grava o `externalId` devolvido (o próximo envio atualiza o evento, sem duplicar);
  - em qualquer desfecho, sucesso ou erro: `reiniciarSincronizacao(agora)` — `AGUARDANDO_RETRY`,
    tentativas zeradas, erro limpo. Isso evita que a falha do envio antigo na quinta tentativa grave
    `ERRO_PERMANENTE` e deixe a revisão nova sem envio (achado do Codex, `N7n`).
- O scheduler varre `AGUARDANDO_RETRY` e o claim só recusa `SINCRONIZANDO` na janela, então o reenvio
  passa. Treino ainda em revisão é barrado pelo `D6` até a aprovação; aprovado, sai no ciclo seguinte
  do scheduler, em até 15 min.
- Lock pessimista durante o envio está descartado: prenderia conexão de banco durante a rede.

Custo aceito: qualquer escrita no treino durante os segundos do HTTP (ex.: status de execução) muda a
versão sem mudar o conteúdo e gera um reenvio a mais — um upsert idempotente no mesmo evento.

## D6c — Conflito otimista na marcação (achado do Codex, 2026-12-13)

A TX-B relê o treino e salva. Uma edição que comite entre a releitura e o flush faz o save lançar
`OptimisticLockingFailureException`, que hoje escapa de `txPropria.execute` em `processar` sem
tratamento: o treino fica em `SINCRONIZANDO`, que `findAllAguardandoRetryIntervalsIcu` não varre. Só
um novo evento de aprovação, depois da janela de 10 min, o destrava.

Decisão: `processar` captura o conflito da TX-B e executa a marcação **uma vez mais**, em nova
`REQUIRES_NEW` com releitura. A releitura vê a versão nova, cai no ramo de divergência do `D6b` e
deixa o treino em `AGUARDANDO_RETRY`. Um segundo conflito seguido é registrado em log e o treino fica
para a janela de `SINCRONIZANDO` preso, como hoje — limite aceito, a probabilidade de duas escritas em
milissegundos sobre o mesmo treino é desprezível.

## D6d — Revisão que torna o treino não exportável (achado do Codex, 2026-12-13)

Se a revisão aprovada transforma o treino em `DESCANSO` e o push da aprovação perdeu o claim para um
envio em voo, quem processa depois é o retry. `claimNaTx` reseta o vínculo local
(`NAO_EXPORTAVEL`), mas o scheduler (`IntervalsIcuRetrySchedulerImpl.processarTreino`) não reconcilia
órfãos, e o evento antigo fica no relógio. No listener isso não acontece porque ele chama
`removerOrfaos` ao fim do lote.

Decisão: quando o retry recebe `NAO_EXPORTAVEL` de um treino que **tinha** `externalId` antes do claim,
chama `workoutChannel.removerOrfaos(conexao, data, data, externalIdsAtuais, idsArmazenadosAtuais)`
para a data do treino, com os conjuntos montados dos demais treinos exportáveis do mesmo plano naquela
data (mesma regra 7 do listener). O canal já filtra pelo prefixo do Menthoros e nunca toca evento do
atleta. Sem método novo no `WorkoutChannel`.

## Plano de teste

| Nível | Cobre |
|---|---|
| Service (`IntervalsIcuPushProcessorTest`) | `EM_REVISAO` sem mutação e sem tentativa (`D6`, `N7g`) |
| Service (`IntervalsIcuPushListenerTest`) | `externalId` do treino em revisão mantido no conjunto, sem órfão (`D6`) |
| Repositório | retry não seleciona treino marcado (`D6`) |
| Service (`IntervalsIcuPushProcessorTest`) | versão divergente: sucesso → `AGUARDANDO_RETRY` com `externalId`; erro na quinta tentativa → `AGUARDANDO_RETRY`, não `ERRO_PERMANENTE`; versão igual → comportamento atual (`D6b`, `N7k`, `N7n`) |
| Service (`IntervalsIcuPushProcessorTest`) | conflito otimista na TX-B refeito uma vez (`D6c`, `N7o`) |
| Service (`IntervalsIcuRetrySchedulerImplTest`) | `NAO_EXPORTAVEL` com vínculo anterior chama `removerOrfaos` da data (`D6d`, `N7p`) |

## Rollback

Reverter o merge. Sem schema. O comportamento volta ao da mãe sozinha (retry pode enviar rascunho).
