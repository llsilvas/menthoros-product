# Spec delta: weekly-close-jump-reason

> Capability: o atleta pode declarar que pulou um treino de dia passado, e o produto distingue pulo
> declarado de não executado na tela do atleta e na fila do treinador.
>
> **Gap:** GAP-149. **Change:** `fix-weekly-close-jump-reason`. Critérios A6 a A9 vêm do handoff
> HND-pulo-declarado-20261220 (lá A1, A2, A4 e A5); o A3 foi reescrito com o HND A3. O A10 (HND A6) é
> conferência do `tasks.md` e a métrica de sucesso é leitura pós-deploy (`## Validação pós-deploy` do
> `tasks.md`); nenhum dos dois vive aqui. Respostas do fundador de 2026-12-21
> (HND-decisoes-onda-atleta-20261221) aplicadas: Q2, Q3, Q6, Q8, Q9 e Q10. Q1 decidida em 2026-12-22:
> a janela fecha na data `semanaFim` (domingo), não no evento `CONCLUIDO`; Q10 confirmada. Do
> pre-mortem de 2026-12-22, decididas no mesmo dia (fundador, todas opção (a)): Q11 (`DOR` declarado
> gera sinal próprio ALTA na fila), Q12 (plano `CONCLUIDO` antes do `semanaFim` aceita até o fim do
> `semanaFim`) e Q13 (plano reaberto segue o predicado de visibilidade do atleta).
>
> **Declarado** = `pulado_em` não nulo, em todo leitor, sem combinar com o status. O motivo é opcional
> no contrato atual (`PularTreinoInputDto`), então `motivo_pulo` é detalhe da declaração, não o
> marcador (revisão de 2026-12-21; definição única na rodada 1 do DoR, 2026-12-22).
>
> **Status depois da declaração** (D-STATUS, fundador, 2026-12-22): `PENDENTE` vira `PERDIDO` na hora;
> `PERDIDO` continua `PERDIDO`. A declaração grava só o treino e não recalcula o status do plano.

## Requirement: Declaração de pulo para dia passado

O atleta DEVE poder declarar pulo para um treino de dia passado dentro da janela — até o fim do dia
`semanaFim` do plano, inclusive, no "hoje" do atleta; depois disso NÃO aceita, mesmo que o plano ainda
não esteja `CONCLUIDO` (Q1); e aceita até o fim do `semanaFim` mesmo com o plano já `CONCLUIDO`
antes dele, sem mudar o status do plano (Q12) —, gravando `pulado_em` e o motivo quando informado, a partir de uma entrada na agenda da
semana ou no detalhe do dia. A recusa de `PARCIAL` é guarda própria desta declaração: o pulo de hoje
recusa só `REALIZADO`/`CONCLUIDO` e não serve de garantia. A declaração segue o predicado de
visibilidade do atleta: plano visível (`VISIVEL_AO_ATLETA`) e treino não congelado
(`revisaoPendente = false`) (Q13).

#### Scenario: A1 — declaração retroativa sobre PENDENTE
- **Given** um treino planejado `PENDENTE` de dia passado dentro da janela
- **When** o atleta declara que pulou, com motivo
- **Then** o treino passa a `PERDIDO` na hora, `pulado_em` e `motivo_pulo` são gravados, o status e a
  versão do plano não mudam, e o treino é distinguível como pulo declarado

#### Scenario: A1 — declaração retroativa sobre PERDIDO sem declaração
- **Given** um treino planejado `PERDIDO` sem `pulado_em`, de dia passado dentro da janela
- **When** o atleta declara que pulou, com motivo
- **Then** o status segue `PERDIDO`, só `pulado_em` e `motivo_pulo` são gravados, e o plano não muda

#### Scenario: A1 — declaração sem motivo
- **Given** um treino planejado `PENDENTE` de dia passado dentro da janela
- **When** o atleta declara que pulou sem escolher motivo
- **Then** o treino passa a `PERDIDO`, `pulado_em` é gravado, `motivo_pulo` fica nulo, e o treino é
  lido como pulo declarado (não como não executado) na resposta, na tela e na fila

#### Scenario: A6 — declaração pela agenda
- **Given** a agenda da semana com um treino de ontem não executado, dentro da janela
- **When** o atleta abre a linha ou o detalhe do dia e declara o pulo com um dos motivos
  (`SEM_TEMPO`, `CANSADO`, `DOR`, `OUTRO`)
- **Then** a declaração é gravada e a linha passa, logo depois da resposta, de "sem registro" (ou do
  estado pendente) para "pulado" seguido do motivo ("pulado · dor"); sem motivo, só "pulado". Não
  navega para `workout/today` nem espera o fechamento

#### Scenario: A6 — semana corrente com a próxima já aprovada (Q14)
- **Given** o sábado da semana corrente, com a semana seguinte já aprovada e um treino de quinta da
  semana corrente não executado
- **When** o atleta abre o Plano
- **Then** a agenda abre na semana que contém o "hoje" do atleta no servidor (E6), não na seguinte, e
  o treino de quinta continua alcançável pela entrada de declaração até o fim do domingo
- **And** na segunda, com a semana corrente já sem conter o "hoje", a agenda abre na semana nova
- **And** sem plano visível que contenha o "hoje", a agenda mostra o plano visível mais recente, como
  antes

#### Scenario: A6 — banner "semana encerrada" da Home segue a semana corrente (Q14)
- **Given** o sábado da semana corrente, com a semana seguinte já aprovada, a semana corrente
  `CONCLUIDO` antes do `semanaFim` (Q12) e ao menos um treino `PERDIDO` nela
- **When** o atleta abre a Home (mesmo plano único de `useAthletePlan`, lido por
  `selectWeekClosedInfo`)
- **Then** o banner "semana encerrada" reflete a semana corrente, não a seguinte: aparece com a
  contagem de `PERDIDO` dela
- **And** com a semana corrente ainda não `CONCLUIDO` o banner não aparece, mesmo com a seguinte
  aprovada; na segunda, o banner passa a ler a semana nova

#### Scenario: A6 — fronteira no "hoje" do servidor (E6)
- **Given** o "hoje" do atleta no servidor diferente da data do aparelho (fuso do aparelho à frente
  ou atrás do fuso do atleta) na virada de domingo para segunda
- **When** a agenda decide se oferece a entrada de declaração para um treino da semana
- **Then** a decisão usa o `hoje` devolvido pelo servidor com o plano: oferece enquanto
  `hoje(atleta) <= semanaFim` e deixa de oferecer na segunda do atleta, qualquer que seja a data do
  aparelho; se o servidor recusar (422), a tela mostra o erro e recarrega o plano

#### Scenario: Treino de data futura
- **Given** um treino planejado `PENDENTE` com data depois do "hoje" do atleta, na semana corrente
- **When** o atleta tenta declarar o pulo dele pelo endpoint por treino
- **Then** a resposta é 422 sem gravar; o treino `PENDENTE` de hoje declarado por esse endpoint tem
  resultado idêntico ao do pulo de hoje (`PERDIDO`, `pulado_em` e motivo, plano intacto)

#### Scenario: N1 — fora da janela
- **Given** um treino fora da janela de declaração (hoje do atleta depois do `semanaFim` do plano,
  com o plano `CONCLUIDO` ou ainda não encerrado)
- **When** o atleta tenta declarar pulo
- **Then** a operação é recusada com erro de negócio, sem gravar, e a entrada não é oferecida na tela

#### Scenario: Q12 — plano CONCLUIDO antes do semanaFim
- **Given** um plano que passou a `CONCLUIDO` antes do `semanaFim` (todos os treinos `REALIZADO` ou
  `PERDIDO`) e um treino `PERDIDO` sem declaração desse plano
- **When** o atleta declara o pulo com o "hoje" do atleta ainda no `semanaFim` ou antes
- **Then** `pulado_em` (e o motivo, se informado) é gravado, e o plano continua `CONCLUIDO`

#### Scenario: N4 — plano reaberto, treino congelado e não congelado (Q13)
- **Given** um plano reaberto pelo treinador (`AGUARDANDO_REVISAO` com `motivoReabertura`), visível ao
  atleta, com um treino passado congelado (`revisaoPendente = true`) e outro não congelado, ambos
  dentro da janela
- **When** o atleta declara o pulo de cada um
- **Then** a declaração do não congelado é gravada; a do congelado é recusada sem gravar

#### Scenario: N4 — plano rejeitado ou em revisão inicial
- **Given** um treino passado de plano rejeitado ou em `AGUARDANDO_REVISAO` sem reabertura
- **When** o atleta tenta declarar pulo
- **Then** a operação é recusada sem gravar

#### Scenario: N2 — treino já realizado
- **Given** um treino `REALIZADO` ou `PARCIAL`
- **When** o atleta tenta declarar pulo
- **Then** a operação é recusada com erro de negócio, e o estado, `pulado_em` e o motivo não mudam

#### Scenario: R5 — pulo de hoje sobre PARCIAL
- **Given** o treino de hoje em `PARCIAL`
- **When** o atleta usa o pulo de hoje
- **Then** a operação é recusada com a mesma regra da declaração retroativa, e o treino não muda (E3)

#### Scenario: R7 — fechamento grava antes da declaração (declaração prevalece)
- **Given** um treino `PENDENTE` de dia passado dentro da janela, lido ao mesmo tempo pela declaração
  retroativa (`PENDENTE`→`PERDIDO`) e pelo fechamento semanal (`PENDENTE`→`PERDIDO`), e o fechamento
  commita primeiro (treino `PERDIDO` sem `pulado_em`, versão nova)
- **When** a declaração perde o conflito otimista (`@Version` do treino) no commit
- **Then** o serviço relê o treino em transação nova e reaplica a declaração uma única vez; vê
  `PERDIDO` sem `pulado_em`, que a janela por data aceita, e grava só `pulado_em` e o motivo, com o
  status `PERDIDO` mantido (A1); se a segunda tentativa também perder o conflito, a resposta é 409 sem
  gravar e o atleta pode repetir. A prova da segunda perda é a task 1.11 (c), em PostgreSQL
  (Testcontainers), não em H2 nem com mock do repositório

#### Scenario: R7 — declaração grava antes do fechamento
- **Given** o mesmo treino, e a declaração commita primeiro (treino `PERDIDO` com `pulado_em`)
- **When** o fechamento, que leu o treino ainda `PENDENTE`, perde o conflito otimista ao marcar `PERDIDO`
- **Then** a declaração fica gravada; o fechamento daquele plano falha e volta sem alterar nada (409 no
  fechamento sob demanda de um plano; falha registrada do plano no lote e no automático) e, ao rodar de
  novo, não seleciona o treino (só lê `PENDENTE`) e deixa status, `pulado_em` e motivo do treino
  intactos (N7). Sem outro `PENDENTE` elegível no plano, o reprocesso só o fecha se o "hoje" do
  encerramento (fuso `America/Sao_Paulo`, não o do atleta) for `>= semanaFim`; antes disso o status do
  plano não muda e ele fecha no encerramento depois do `semanaFim`. Com outro `PENDENTE` elegível, o
  reprocesso o finaliza e o recálculo do plano pode concluí-lo antes do `semanaFim`, como já acontece
  hoje (`TreinoServiceImpl.java:504` → `:258`). A janela da declaração usa o "hoje" do atleta; o
  encerramento não muda nesta change. Em nenhuma ordem a declaração é
  perdida em silêncio nem o treino fica com estado e declaração incoerentes

## Requirement: Pulo declarado é distinto de não executado

A partir da declaração, antes e depois do fechamento semanal, o produto DEVE distinguir treino com
pulo declarado de treino não executado sem declaração, na resposta da API, na tela do atleta e na
fila de atenção do treinador. O texto do rótulo do não declarado é **"sem registro"** (Q8); o do
declarado é **"pulado"**, seguido do motivo quando houver (E4). A representação é derivada de
`PERDIDO` + `pulado_em`, sem valor novo em `TreinoExecucaoStatus` (Q2).

#### Scenario: A2 — distinção desde a declaração
- **Given** dois treinos de dia passado `PENDENTE`, e o atleta declara o pulo de um deles
- **When** a resposta, a tela e a fila são lidas antes do fechamento, e de novo depois do fechamento
- **Then** nas duas leituras o declarado é lido como pulo declarado e o outro não; depois do
  fechamento o outro é `PERDIDO` sem `pulado_em` ("sem registro")

#### Scenario: A7 — rótulo do dia no app do atleta
- **Given** dois treinos `PERDIDO` na semana, um declarado (`pulado_em` preenchido) e um sem
  declaração, e um treino `REALIZADO`
- **When** o atleta abre a agenda, a "Sua semana" da Home ou o hero do dia
- **Then** o feito, o pulado declarado e o não executado têm rótulos distintos; o treino sem
  declaração aparece como "sem registro" e não é chamado de "pulado"; o declarado aparece como
  "pulado" (com o motivo, se houver)

#### Scenario: A7 — treino de hoje sem registro após o encerramento (E7)
- **Given** o domingo do atleta, com o treino de hoje marcado `PERDIDO` pelo encerramento, sem
  declaração
- **When** o atleta abre a Home e depois a página do treino de hoje
- **Then** as duas mostram o treino como "sem registro", com a ação de registrar; nenhuma diz "Hoje você
  pulou" nem deixa o hero vazio

#### Scenario: A8 — fila do treinador separa pulo de falta
- **Given** na janela da fila de atenção um treino `PERDIDO` declarado e um sem declaração
- **When** a fila do treinador é calculada para o atleta
- **Then** no sinal de aderência o pulo declarado sai da razão de "não cumprido" e tem razão própria
  com o motivo declarado, e continua contando no limiar de severidade desse sinal (1 declarado + 1
  falta = mesma severidade de 2 não cumpridos) (Q9, que continua valendo para a aderência)

#### Scenario: A8 — pulo declarado com DOR chega ao treinador (Q11)
- **Given** na janela da fila de atenção um treino `PERDIDO` declarado com motivo `DOR` e uma falta,
  e nenhum outro sinal do atleta
- **When** a fila do treinador é calculada logo depois da declaração, antes do fechamento semanal
- **Then** o atleta aparece na fila com severidade ALTA e motivo principal próprio do pulo com `DOR`
  (rótulo legível no front do treinador); `ADERENCIA` segue entre os motivos com a severidade da Q9;
  a data do pulo com `DOR` aparece uma única vez nas evidências

#### Scenario: A8 — ação primária com e sem plano em revisão (Q15)
- **Given** um item da fila com motivo `PULO_DOR`
- **When** o painel do treinador resolve a ação primária
- **Then** sem plano em revisão a ação primária é "Contatar atleta"
- **And** com plano `AGUARDANDO_REVISAO` (reaberto, Q13) a ação primária é "Aprovar plano", como em
  `DOR_RECORRENTE`, e o `PULO_DOR` aparece no item com rótulo e texto próprios

#### Scenario: A8 — pulo declarado sem DOR não gera sinal próprio
- **Given** na janela um treino `PERDIDO` declarado com motivo `CANSADO` (ou sem motivo) e uma falta
- **When** a fila é calculada
- **Then** não há sinal próprio; o item tem só o sinal de aderência (MEDIA) e fica abaixo do corte,
  como hoje

#### Scenario: A4 — fechamento preservado
- **Given** treinos pendentes elegíveis sem declaração
- **When** o fechamento semanal roda
- **Then** eles continuam marcados como `PERDIDO` como hoje

#### Scenario: N7 — fechamento sobre treino declarado (preservação)
- **Given** um treino declarado (`PERDIDO` com `pulado_em`, com ou sem motivo) de dia passado do plano
- **When** o fechamento semanal roda
- **Then** o fechamento não o seleciona (só lê `PENDENTE`); status, `pulado_em` e `motivo_pulo` saem
  iguais, e ele continua lido como pulo declarado

#### Scenario: N3 — declaração duplicada
- **Given** um treino que já recebeu declaração
- **When** o atleta declara de novo
- **Then** existe uma única declaração e nenhum estado novo; dentro da janela o motivo é sobrescrito
  pelo novo e o primeiro `pulado_em` é mantido; depois do `semanaFim` a segunda declaração é recusada
  (Q10, confirmada em 2026-12-22). Vale também para o pulo de hoje repetido

## Requirement: Aderência não promete o que não lê

O número da aderência NÃO DEVE mudar por causa de uma declaração de pulo; a declaração é contexto,
não crédito (Q3). A leitura de aderência DEVE expor a contagem de pulos declarados no período ao lado
do número, fora do numerador e do denominador (Q6).

#### Scenario: A3 — aderência com pulo declarado e falta
- **Given** uma semana com um treino cumprido, um pulo declarado e uma falta
- **When** a aderência é calculada (`AdherenceCalculator`)
- **Then** o número é o mesmo que seria sem a declaração, e a leitura expõe a contagem de pulos
  declarados = 1 ao lado do número (`AderenciasSemanalDto`, mostrada no bloco de aderência do atleta)

#### Scenario: A3 — pulo da semana em curso conta na hora
- **Given** a semana em curso, ainda não encerrada, com um treino de ontem
- **When** o atleta declara o pulo dele e a aderência semanal é lida em seguida
- **Then** a semana em curso já traz contagem de pulos declarados = 1, com o mesmo número de aderência

#### Scenario: A9 — vínculo posterior limpa a declaração
- **Given** um treino declarado pela declaração retroativa
- **When** um realizado é vinculado a ele pelo vínculo manual do treinador, pela conciliação
  automática, pelo registro manual do atleta ou pelo registro com o planejado informado
  (`marcar-realizado`)
- **Then** o treino vira `REALIZADO` com `pulado_em` e `motivo_pulo` nulos, e deixa de ser lido como
  pulo declarado

## Requirement: Declaração não altera o passado executado

A declaração NÃO DEVE alterar treino já realizado nem reabrir plano encerrado.

#### Scenario: A9 / N5 — semana encerrada
- **Given** um plano cujo `semanaFim` já passou no "hoje" do atleta
- **When** o atleta tenta declarar pulo tardio
- **Then** a declaração é recusada (Q1: depois do `semanaFim` não aceita), o plano não é reaberto e
  nada muda no treino nem no plano. Plano `CONCLUIDO` com o `semanaFim` ainda não passado não é
  semana encerrada: aceita a declaração e o plano não muda de status (Q12, cenário acima)

#### Scenario: A9 — realizado preservado
- **Given** um treino `REALIZADO` vinculado a um `TreinoRealizado`
- **When** uma declaração de pulo chega para ele
- **Then** a declaração é recusada e o vínculo, o estado e as métricas do realizado não mudam
