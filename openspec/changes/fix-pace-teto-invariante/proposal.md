**Tamanho:** M · **Trilha:** Full

# Proposal — fix-pace-teto-invariante

A normalização do treino planejado gerado passa a garantir um invariante testado: **depois de
normalizar, a regra `PACE_TETO` do `PlanQualityChecker` não acusa nada** em ritmo escrito como faixa
ou como ritmo único. Hoje o corretor e o verificador discordam em pelo menos quatro casos. Esta change
corrige o comportamento sem mover código. A consolidação de corrigir e verificar no `PaceValidator`
fica para `deepen-pace-validator-teto-invariante`, que depende desta.

## Status

- draft (2026-11-28): separada de `deepen-pace-validator-teto-invariante` em `/change`. A change
  original misturava mudança de comportamento (D1–D4) com refactor puro. Por isso foi reclassificada
  de S·Fast para M·Full, por incerteza de design: os desacordos foram lidos no código e não
  reproduzidos (A1), e a grade existe para achar outros. Decisões D1–D4 e Q1–Q5 herdadas, já fechadas
  com o founder (2026-11-25 e 2026-11-27). DoR revisada pelo `spec-reviewer` e pelo Codex em 11-27,
  com os achados incorporados.
- product review (2026-11-28): Go com refinos. Achados incorporados em "Métrica de sucesso", em
  "Riscos" e em A6–A8.

## Why

A regra do teto de pace foi corrigida aos pedaços em pelo menos sete commits recentes, cada um num
ponto diferente da mesma regra: `91c9978` (5 arquivos), `35758af`, `929a414`, `f2854cf`, `39182f2`,
`bf3b82c` e `556e48e`. O padrão se repete: um lado da regra é ajustado e o outro passa a discordar.
**Nenhum teste** roda a normalização seguida do verificador com um teto real. A grade existente
(`NormalizacaoDeTreinoInvarianteTotalTest`) cobre distância e duração, não ritmo.

Desacordos visíveis na leitura do código:

1. **Atleta sem zonas de pace.** `corrigirPaceZona` retorna em `NormalizacaoDeTreino.java:667` quando
   `ctx.zonasPace() == null`, antes de chamar o validator. O validator também sai cedo, em
   `PaceValidator.java:149`. As etapas não são corrigidas contra o teto, e o verificador as acusa.
2. **Treino PROVA.** O corretor não mexe nas etapas de PROVA (`PaceValidator.java:149`), mas o
   verificador não tem a isenção. O texto do prompt nunca lista o teto de PROVA (`ORDEM_EXIBICAO`,
   `PaceHistoricoFormatter.java:37`), então o verificador cobra um limite que o modelo não recebeu.
3. **Piso desfaz o teto.** Em `PaceValidator.validar` o piso roda depois do teto e preserva a amplitude
   (`:75-87`). Com teto 4:54 e piso 6:15, a faixa 5:00–7:00/km sai 4:15–6:15/km, mais rápida que o teto.
4. **Formatos.** O corretor só entende faixa (`RITMO_PATTERN`, `PaceValidator.java:30`). O verificador
   acusa qualquer `m:ss`, inclusive ritmo único ("4:00/km") e texto livre.

Para o treinador, cada desacordo é um plano que chega à revisão com uma violação de qualidade que a
normalização podia ter resolvido. Ou é um plano de prova acusado por prescrever o ritmo que é o
objetivo da prova.

## Decisões

- **D1 — teto vence o piso** (2026-11-27). Quando teto e piso não cabem na mesma faixa, a borda rápida
  nunca passa do teto, e a faixa encolhe para caber entre os dois. Nunca prescrever mais rápido que o
  atleta demonstrou.
- **D2 — o corretor passa a corrigir ritmo único** (2026-11-27). "4:00/km" mais rápido que o teto vira
  o teto, ainda como ritmo único. Ritmo único recebe só o teto, sem correção por zona (confirmado em
  2026-11-28). Texto livre com `m:ss` continua acusado pelo verificador e é exceção
  declarada do invariante, porque não há como reescrevê-lo com segurança.
- **D3 — sanidade vale para ritmo único** (2026-11-27). `sanear` passa a descartar também ritmo único
  fora de 2:30–12:00/km, em todo tipo de treino. É a proteção que resta para PROVA depois da isenção.
- **D4 — PROVA isenta só do teto** (Q3 do grilling, precisada em 2026-11-27). Piso e `sanear`
  continuam valendo para PROVA.

## What Changes

Só `apps/menthoros-backend`. Sem classe de produção nova, sem migration, sem mudança de contrato de
API, de prompt ou de schema da LLM. Os fixes ficam onde o código está hoje (`NormalizacaoDeTreino`,
`PaceValidator`, `PlanQualityChecker`). Mover o código é escopo da change seguinte.

1. **Invariante testado (primeiro).** Teste de grade novo, no molde de
   `NormalizacaoDeTreinoInvarianteTotalTest`, com colaboradores reais e teto derivado de histórico por
   `PaceHistoricoFormatter.calcularTetoPorTipo`. Para todo cenário que a normalização aceita, com ritmo
   em faixa ou ritmo único, `PlanQualityChecker` não devolve violação `PACE_TETO`.
2. **Teto vale para atleta sem zonas de pace.** O guard de `corrigirPaceZona` deixa de retornar só por
   falta de zonas. Sem zonas, a etapa mais rápida que o teto do tipo do treino é deslocada para o teto
   (com a mesma amplitude), e nada mais muda nela.
3. **PROVA isenta do teto nos dois lados (D4).** O corretor não desloca o ritmo de PROVA por causa do
   teto (nem no cabeçalho nem nas etapas), e o verificador não acusa PROVA.
4. **Teto vence o piso (D1).** Depois de aplicar o piso, a borda rápida é limitada ao teto.
5. **Ritmo único (D2, D3).** Corretor e `sanear` passam a tratar ritmo único.

## Non-goals

- Mover corrigir e verificar para a mesma classe, unificar o parser e as limpezas do eval: escopo de
  `deepen-pace-validator-teto-invariante`.
- Fatores fixos `FATOR_PACE_Z2`/`FATOR_PACE_Z1` (`TreinoNormalizador.java:40-41`) contra a tabela
  Friel. Trocá-los muda a distância derivada de aquecimento e desaquecimento, então pedem change
  própria.
- Verificação de ritmo na edição do treinador (`TreinoPlanejadoServiceImpl`).
- Reescrever ritmo em texto livre. Ele continua acusado, sem correção.
- Verificador de piso e correção de piso nas etapas. O piso continua só no cabeçalho.
- Mudar o cálculo do teto, a tabela de zona por etapa ou a ordem dos passos da receita.
- As outras saídas cedo de `validarZonaEtapa` (zonas incompletas, tipo de etapa fora da tabela) só são
  tocadas onde deixam o teto sem aplicar. A correção por zona nesses casos não muda.

## Critérios de aceite

- **CA1 — invariante.** Given a grade (tipo de treino × atleta com e sem zonas de pace × ritmo do
  cabeçalho e das etapas, em faixa e em ritmo único, mais rápido, igual e mais lento que o teto), When
  `NormalizacaoDeTreino.normalizar` aceita o treino, Then `PlanQualityChecker.check` com a regra
  `PACE_TETO` do mesmo teto devolve zero violações `PACE_TETO`. Cada tipo de treino tem pelo menos um
  cenário aceito; um tipo com zero aceitos é falha.
- **CA2 — sem zonas.** Given atleta sem pace de limiar nem zonas manuais e treino CONTINUO com etapa
  PRINCIPAL mais rápida que o teto do histórico, When `NormalizacaoDeTreino.normalizar` roda, Then a
  borda rápida da etapa é igual ao teto (ao segundo) e a amplitude da faixa é preservada.
- **CA3 — PROVA no corretor.** Given treino PROVA com cabeçalho e etapas plausíveis (2:30–12:00/km) e
  mais rápidos que o teto de PROVA, When normaliza, Then o teto não altera nenhum ritmo.
- **CA4 — PROVA no verificador.** Given o mesmo treino, When `PlanQualityChecker.check` roda com
  `PACE_TETO`, Then não há violação `PACE_TETO` para ele.
- **CA5 — teto vence o piso.** Given teto 4:54/km, piso 6:15/km e cabeçalho "5:00-7:00/km", When
  normaliza, Then a faixa final tem borda rápida ≥ 4:54 e borda lenta ≤ 6:15.
- **CA6 — ritmo único corrigido.** Given teto 5:00/km e etapa com "4:00/km", When normaliza, Then a
  etapa sai com "5:00/km".
- **CA7 — sanidade do ritmo único.** Given ritmo "2:00/km" ou "13:00/km" (no cabeçalho ou numa etapa,
  em qualquer tipo, PROVA incluída), When normaliza, Then o ritmo é descartado, como já acontece com a
  faixa implausível.
- **CA8 — texto livre.** Given etapa com ritmo em texto livre contendo `m:ss` mais rápido que o teto,
  When normaliza e verifica, Then o texto não é alterado e a violação `PACE_TETO` continua sendo emitida.
- **CA9 — comportamento preservado.** Given a suíte existente (`PaceValidatorTest`,
  `NormalizacaoDeTreinoTest`, `NormalizacaoDeTreinoInvarianteTotalTest`, `PlanQualityCheckerTest`,
  `EvalDeterministicGraderTest`, caracterização e golden do prompt), When roda depois da mudança, Then
  passa. Todo teste cuja expectativa mudou por D1–D4 é listado no PR com a decisão que o justifica.

## Métrica de sucesso

- `violacoes_plano{key=PACE_TETO}` (`PlanQualityChecker.java:68`): queda em relação ao valor de partida
  medido na task 0.2, nas duas semanas seguintes ao deploy em produção. O alvo numérico é fixado na 0.2
  e precisa estar escrito aqui antes de abrir o PR. Não é zero, porque texto livre continua acusado
  (CA8).
- Para o treinador: menos planos chegando à revisão com alerta de ritmo que a normalização podia ter
  resolvido. O contador não separa PROVA (a tag é só `key`). A ausência de alerta em plano de prova é
  conferida pelo CA4, não pela métrica.

## Riscos e mitigações

- **Isenção de PROVA esconde prescrição absurda.** D3 estende a sanidade ao ritmo único. Texto livre
  em PROVA fica sem proteção (aceito, A6).
- **D1 encolhe faixas.** Uma faixa larga pode virar faixa estreita ou ponto. É o preço de nunca passar
  do teto. A grade "card = editor" (5.042 cenários) mostra se algum total diverge por isso.
- **D3 muda `sanear` para todo tipo.** Ritmo único fora de 2:30–12:00/km some onde antes passava. Os
  passos seguintes já tratam ritmo ausente, porque é o mesmo caminho da faixa implausível.
- **Corretor e verificador continuam com parsers diferentes até a change seguinte.** O invariante CA1
  passa a ser a rede de segurança: se os dois parsers lerem faixa ou ritmo único de forma diferente, a
  grade fica vermelha.
- **A correção silenciosa distorce o sinal "proposta da IA vs edição do treinador".** O treinador deixa
  de editar ritmo que a normalização já ajustou, e a IA parece mais acertiva do que é. O baseline de
  aceitação usado em qualquer comparação tem de ser medido sobre o plano **depois** da normalização,
  nos dois lados do deploy. Isso é conferido na task 0.2.
- **A grade revela mais desacordos.** É o objetivo da task 0. Um desacordo da regra de teto é corrigido
  aqui. Um desacordo de outra regra vira exceção catalogada com follow-up.

## Dependências

- `deepen-pace-validator-teto-invariante` (backlog desde 2026-11-28) depende desta grade, se for
  retomada.
- **Conflito possível** com worktrees ativos que mexem em `NormalizacaoDeTreino`. Rebase sobre
  `develop` antes da task 1.1.

## Open Questions & Assumptions

- **A1.** Os desacordos 1–4 foram lidos no código, não reproduzidos. A task 0 confirma ou derruba.
- **A2.** O prompt (`PlanoTreinoPromptBuilder.java:380`) e a normalização (`PlanoLlmValidator.java:284`)
  chamam `calcularTetoPorTipo` com o mesmo `treinosUltimas4Semanas`. A verificar na task 0.2, nos dois
  chamadores.
- **A3.** Resolvida (2026-11-27): PROVA está no mapa de teto, mas nunca no texto do prompt. A isenção
  alinha verificador e prompt; o mapa não muda.
- **A4.** O teto de produção sai sempre em segundo inteiro, por isso corretor e verificador concordam no
  arredondamento. Teto fracionário só aparece escrito à mão (fixture de eval). O lado do corretor já é
  coberto por `PaceValidatorTest` (`:133`, `:259`); não entra teste novo para o verificador.
- **A5.** O eval continua sem zonas de FC e sem piso, porque não tem banco.
- **A6.** Texto livre com `m:ss` é raro na saída da LLM. A task 0.2 conta quantos cenários reais caem
  nele. Gatilho: se o texto livre responder por mais de 20% dos `PACE_TETO` que sobram depois do
  deploy, vira change própria.
- **A7 (aberta).** O treinador não recebe sinal de que um ritmo foi ajustado ao teto pela normalização.
  Hoje o alerta `PACE_TETO` ao menos mostrava o problema. Default desta change: não-objetivo, porque o
  treinador continua aprovando ou editando o plano. Se o founder decidir que o ajuste precisa aparecer,
  vira change própria.
- **A8 (aberta).** Prioridade frente ao pilot. Se esta change competir com algo que leve ao primeiro
  cliente pagante, a ordem é: sem zonas (item 2) e piso (item 4) primeiro, depois a grade, depois o
  resto.
