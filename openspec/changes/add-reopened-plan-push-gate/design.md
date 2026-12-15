# Design: add-reopened-plan-push-gate

Referências de linha medidas em `develop` do backend em `18a7ea6` (2026-12-13, com a mãe mergeada).
`D6` e `D6b` vêm de `add-reopened-plan-workout-freeze`, onde foram decididos; `D6c` e `D6d` vêm da
segunda rodada do Codex sobre aquela spec; `D6e` e a revisão de `D6c`/`D6d` vêm do DoR desta change
(spec-reviewer READY condicionado; Codex NOT READY, 2026-12-13). Pressupõe o marcador
`revisao_pendente` da mãe.

## D6 — Gate no processador de push (`PM-3`)

Os três gatilhos de push (`IntervalsIcuPushListener.onPlanoAprovado`, `WorkoutEditedPushListener` e
`IntervalsIcuRetrySchedulerImpl`, a cada 15 min) terminam em `IntervalsIcuPushProcessor.claimNaTx`,
que relê o treino por ID antes de converter. O Garmin usa o mesmo caminho. É o ponto único.

- Depois do reload e da checagem de envio em andamento (`IntervalsIcuPushProcessor.java:174-178`),
  antes da conversão e do claim: treino com `revisaoPendente` sai com um resultado novo,
  `ProcessamentoResultado.EM_REVISAO`, **sem mutar** o estado de sincronização (o gate fica antes de
  `registrarTentativaSincronizacao`, então não consome tentativa).
  - **Antes da conversão:** um treino em revisão que virou `DESCANSO` não pode cair no ramo
    `NAO_EXPORTAVEL`, que reseta o vínculo e o tira do conjunto da reconciliação.
  - **Depois da checagem de envio em andamento** (achado crítico do Codex, DoR rodada 2): um treino
    em revisão com envio no ar sai `CLAIM_PERDIDO`, não `EM_REVISAO`, e com isso o lote suspende a
    reconciliação (`D6e`). Se saísse `EM_REVISAO`, o lote reconciliaria com o id anterior ao envio
    (nulo numa criação), e o Garmin apagaria o treino recém-criado. A checagem só olha
    `SINCRONIZANDO` dentro da janela de 10 min, então não captura treino em `AGUARDANDO_RETRY`.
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

- A TX-A guarda a versão do treino (`getVersao()`, `TreinoPlanejado.java:32`), lida depois do
  `saveAndFlush` do claim (:197), quando já está incrementada, no `ClaimResultado.reclamado`. Os
  desfechos `encerrado` não têm versão.
- A TX-B compara com a versão relida. **Diferente, houve escrita durante o envio**, e o resultado do
  envio antigo não descreve o conteúdo atual:
  - sucesso: grava o `externalId` devolvido (o próximo envio atualiza o evento, sem duplicar);
  - em qualquer desfecho, sucesso ou erro: `reiniciarSincronizacao(agora)` — `AGUARDANDO_RETRY`,
    tentativas zeradas, erro limpo. Isso evita que a falha do envio antigo na quinta tentativa grave
    `ERRO_PERMANENTE` e deixe a revisão nova sem envio (achado do Codex, `N7n`).
- O scheduler varre `AGUARDANDO_RETRY` e o claim só recusa `SINCRONIZANDO` na janela, então o reenvio
  passa. Treino ainda em revisão é barrado pelo `D6` até a aprovação. Aprovado, sai num ciclo
  seguinte do scheduler: `reiniciarSincronizacao(agora)` grava a tentativa, e
  `podeRetentarSincronizacao` espera 5 min, então a entrega leva **de 5 a 20 min** depois da marcação.
- O `ProcessamentoResultado` devolvido continua o do HTTP (`PROCESSADO_SUCESSO`, `PROCESSADO_ERRO`,
  `PROCESSADO_ERRO_AUTENTICACAO`): descreve a chamada que aconteceu, e é o que alimenta
  `ultimaSincronizacao` da conexão e o aviso de falha de autenticação. Só o estado do treino muda.
  Aceito: a conexão fica com `ultimaSincronizacao` de um envio que vai ser refeito.
- No ramo de versão igual, o comportamento atual não muda.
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
deixa o treino em `AGUARDANDO_RETRY`.

Mesma regra no claim (TX-A, achado 6 do Codex no DoR): hoje qualquer conflito otimista ali vira
`CLAIM_PERDIDO` (`IntervalsIcuPushProcessor.java:124`), presumindo que outro worker assumiu. Uma
escrita concorrente que não é push (status de execução) também conflita, e então ninguém envia: o
push da re-aprovação se perde. O claim também é refeito **uma vez** com releitura; a releitura acha
`SINCRONIZANDO` na janela se outro worker de fato assumiu (sai `CLAIM_PERDIDO` pelo caminho normal),
ou reclama se foi outra escrita.

Segundo conflito seguido, em qualquer das duas TXs: log `warn` e retorno sem relançar. O estado
residual difere, e os dois são **limites aceitos, declarados no `N7o`**:

- **TX-A:** retorna `CLAIM_PERDIDO`. As duas tentativas foram revertidas, então o treino fica no
  estado que a escrita concorrente gravou. Se esse estado não é varrido pelo retry (ex.:
  `SINCRONIZADO`), o conteúdo aprovado novo espera o próximo evento de aprovação ou edição.
- **TX-B:** retorna o resultado do HTTP e o treino fica em `SINCRONIZANDO`. O scheduler não varre esse
  estado (`TreinoPlanejadoRepository.java:235`), então o treino espera o próximo evento depois da
  janela de 10 min. É o mesmo destino de um claim preso por queda do processo durante o HTTP, que já
  existe hoje.

Os dois exigem dois conflitos otimistas seguidos no mesmo treino, em milissegundos. Recuperação
automática fica como follow-up fora desta change, por mexer na invariante do retry
(`spec 3.3 + 8.2` do hardening).

## D6d — Revisão que torna o treino não exportável (achado do Codex, 2026-12-13; revisto no DoR)

Se a revisão aprovada transforma o treino em `DESCANSO` e o push da aprovação perdeu o claim para um
envio em voo, quem processa depois é o retry. `claimNaTx` reseta o vínculo local
(`NAO_EXPORTAVEL`), mas o scheduler (`IntervalsIcuRetrySchedulerImpl.processarRetry`) não reconcilia
órfãos, e o evento antigo fica no relógio. No listener isso não acontece porque ele chama
`removerOrfaos` ao fim do lote.

A primeira versão desta decisão montava os conjuntos no scheduler, só com os treinos exportáveis da
data. O DoR derrubou isso por dois motivos: um par em revisão que virou `DESCANSO` não é exportável e
teria a versão aprovada apagada (Codex + spec-reviewer); e se a revisão também mudou a data, o evento
antigo está em outro dia, fora da janela `data..data` (Codex + spec-reviewer).

Decisão: o retry **reprocessa o plano inteiro** pelo mesmo caminho do listener, em vez de montar
conjuntos próprios.

- O corpo de `IntervalsIcuPushListener.onPlanoAprovado` vira um método público síncrono,
  `reprocessarPlano(planoId, atletaId, tenantId)`. `onPlanoAprovado` (assíncrono, AFTER_COMMIT)
  passa a só delegar.
- O sinal vem do próprio claim, não do candidato (achado do Codex, DoR rodada 2): a lista do
  scheduler é carregada no início do ciclo e pode estar velha, porque outro worker pode ter gravado
  um vínculo depois. `ResultadoPush` ganha `vinculoRemovido`, verdadeiro só quando `claimNaTx`
  executa `resetarSincronizacao` no ramo não exportável (:185-191), sobre o treino relido.
- Quando `processarRetry` recebe `NAO_EXPORTAVEL` com `vinculoRemovido`, chama `reprocessarPlano`
  com o plano do treino. Para ler o id do plano fora de sessão,
  `findAllAguardandoRetryIntervalsIcu` passa a fazer `JOIN FETCH t.planoSemanal`
  (`planoSemanal` é `LAZY`, `TreinoPlanejado.java:54-56`).
- Os candidatos seguintes do mesmo plano são pulados no ciclo: o lote já passou por eles e o
  snapshot da lista está velho.
- A conexão recebe `ultimaSincronizacao` pelo listener e pelo scheduler. O scheduler atualiza **só
  essa coluna** (`/qa`, 2026-12-14): salvar a entidade, carregada antes do reprocessamento, apagava o
  `lastSyncError` gravado pelo listener.
- A regra 7 do listener vale como está: todo treino que não sai `NAO_EXPORTAVEL`/`NAO_ENCONTRADO`
  entra no conjunto, e `EM_REVISAO` não sai antes (`D6`). O par em revisão mantém o vínculo, e a
  reconciliação cobre `semanaInicio..semanaFim`. A mudança de data é validada dentro da semana do
  plano (`TreinoPlanejadoServiceImpl.java:152` → `validarDataDentroDoPlano`, :321), então o evento
  antigo está sempre na janela.
- Custo aceito: os demais treinos do plano são reenviados (upsert idempotente no mesmo evento). Só
  acontece nesse caso raro.
- Sem método novo no `WorkoutChannel`.

**Limite aceito:** `removerOrfaos` é best-effort nos dois canais (falha logada, sem relançar; o
contrato devolve `void`, `WorkoutChannel.java:38`). Se a remoção falhar, o treino já está
`NAO_SINCRONIZADO` e o retry não o seleciona de novo, então o evento antigo fica até a próxima
reconciliação do plano (próxima aprovação). É o comportamento atual do listener, que esta change não
piora. Remoção pendente persistida exigiria schema e fica fora.

## D6e — Claim perdido suspende a reconciliação do lote (achado do Codex no DoR, 2026-12-13)

Quando um treino sai `CLAIM_PERDIDO` porque outro envio está no ar, o listener põe no conjunto o id
que o treino tinha **antes** daquele envio (`IntervalsIcuPushListener.java:181-186`). Se o envio em
voo é a criação do treino no dispositivo, o id novo ainda não está gravado. O Garmin reconcilia só
pelos ids armazenados (`GarminTrainingAdapter.java:101`) e apagaria o treino recém-criado. O
intervals.icu não tem o problema, porque usa o `external_id` canônico `menthoros-<treinoId>`.

Decisão: se algum treino do lote sai `CLAIM_PERDIDO` **ou falha com exceção** (`/qa`, 2026-12-14),
`reprocessarPlano` **não** chama `removerOrfaos` naquele lote, e registra em log `warn` o plano, a
quantidade de claims perdidos e a de falhas. O treino que falhou fica fora dos conjuntos, e
reconciliar apagaria o evento válido dele. Vale para os dois canais: o listener não distingue canal, e acrescentar essa distinção custaria mais que o
benefício.

Por que suspender em vez de coordenar: coordenar exigiria esperar o envio em voo terminar, ou reler o
id depois dele, e os dois prendem o listener à duração de outro HTTP. Os dois erros possíveis não
pesam igual:

- apagar um treino válido tira do relógio um treino aprovado, sem aviso;
- adiar a remoção de um órfão deixa por mais tempo um evento antigo.

**Vínculo relido no resultado** (achado crítico do Codex, DoR rodada 3). Suspender só no claim
perdido não basta. Um envio pode terminar entre o carregamento do lote (`IntervalsIcuPushListener.java:91`)
e o claim desse treino: a TX-B grava o id criado, e o treino sai do `SINCRONIZANDO`. O claim já não
vê envio no ar e devolve `EM_REVISAO`, ou outro desfecho sem rede. O listener então põe no conjunto
o `externalId` de `treinoOrigem`, carregado antes da gravação (:182-185), e o Garmin apaga o treino
recém-enviado.

Decisão: `ResultadoPush` ganha `externalIdRelido`, o `externalId` do treino como o claim o releu na
TX-A, em todo desfecho que relê o treino (`EM_REVISAO`, `CLAIM_PERDIDO` pela janela, `NAO_EXPORTAVEL`
e os desfechos com rede). No conjunto `idsArmazenadosAtuais`, o listener usa nesta ordem:

1. o `eventId` devolvido pelo push;
2. `externalIdRelido`;
3. `treinoOrigem.getExternalId()`, só quando não houve releitura (`CLAIM_PERDIDO` por exceção
   otimista na TX-A).

O caso 3 sempre sai `CLAIM_PERDIDO` e suspende a reconciliação. O id velho, portanto, nunca decide
uma remoção.

**Limite pré-existente, não tratado aqui:** dois lotes do mesmo plano rodando ao mesmo tempo (duas
aprovações seguidas, ou o `reprocessarPlano` do `D6d` concorrendo com uma aprovação). O lote B
reclama e cria um treino depois que o lote A já o releu, e o lote A pode remover essa criação. Isso
já acontece hoje entre duas aprovações seguidas do mesmo plano no Garmin, e esta change não piora o
cenário: o `D6d` só dispara no caso raro dele. Serializar lotes por plano é follow-up.

**Limite aceito:** num lote com claim perdido, um órfão daquele plano (treino que virou não
exportável) fica no dispositivo até a próxima reconciliação do plano. Exige duas coisas raras ao
mesmo tempo: concorrência no mesmo treino e outro treino virando não exportável no mesmo lote.

## Plano de teste

| Nível | Cobre |
|---|---|
| Service (`IntervalsIcuPushProcessorTest`) | `EM_REVISAO` sem mutação e sem tentativa (`D6`, `N7g`) |
| Service (`IntervalsIcuPushListenerTest`) | `externalId` do treino em revisão mantido no conjunto, sem órfão (`D6`) |
| Repositório | retry não seleciona treino marcado (`D6`) |
| Service (`IntervalsIcuPushProcessorTest`) | versão divergente: sucesso → `AGUARDANDO_RETRY` com `externalId`; erro na quinta tentativa → `AGUARDANDO_RETRY`, não `ERRO_PERMANENTE`; versão igual → comportamento atual (`D6b`, `N7k`, `N7n`) |
| Service (`IntervalsIcuPushProcessorTest`) | conflito otimista na TX-B e na TX-A refeito uma vez; segundo conflito seguido não relança (`D6c`, `N7o`) |
| Service (`IntervalsIcuPushProcessorTest`) | treino em revisão que virou `DESCANSO` sai `EM_REVISAO`, sem resetar vínculo (`D6`) |
| Service (`IntervalsIcuPushProcessorTest`) | treino em revisão com `SINCRONIZANDO` na janela sai `CLAIM_PERDIDO`, não `EM_REVISAO` (`D6`, `D6e`) |
| Service (`IntervalsIcuPushProcessorTest`) | `vinculoRemovido` verdadeiro só quando o claim reseta o vínculo (`D6d`) |
| Service (`IntervalsIcuRetrySchedulerImplTest`) | `NAO_EXPORTAVEL` com `vinculoRemovido` chama `reprocessarPlano`, mesmo com candidato sem `externalId`; sem `vinculoRemovido`, não chama (`D6d`, `N7p`) |
| Repositório | `findAllAguardandoRetryIntervalsIcu` traz o plano carregado e exclui treino em revisão (`D6`, `D6d`) |
| Service (`IntervalsIcuPushListenerTest`) | par em revisão que virou `DESCANSO` fica no conjunto e não é removido (`D6`, `D6d`, `N7q`) |
| Service (`IntervalsIcuPushListenerTest`) | lote com `CLAIM_PERDIDO`, inclusive de treino em revisão com envio no ar, não chama `removerOrfaos` (`D6e`, `N7r`) |
| Service (`IntervalsIcuPushListenerTest`) | treino carregado sem `externalId`, relido com id gravado por envio concluído entre a carga e o claim, sai `EM_REVISAO` e o id relido entra no conjunto (`D6e`, `N7s`) |
| Service (`IntervalsIcuPushProcessorTest`) | `externalIdRelido` preenchido em todo desfecho com releitura; nulo em `NAO_ENCONTRADO` e no `CLAIM_PERDIDO` por exceção (`D6e`) |
| Service (`WorkoutEditedPushListenerTest`) | `EM_REVISAO` não atualiza `ultimaSincronizacao` (`D6`) |

## Rollback

Reverter o merge. Sem schema. O comportamento volta ao da mãe sozinha (retry pode enviar rascunho).
