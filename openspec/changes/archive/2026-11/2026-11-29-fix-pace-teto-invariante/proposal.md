**Tamanho:** M · **Trilha:** Full

# Proposal — fix-pace-teto-invariante

A normalização do treino planejado gerado passa a garantir um invariante testado: **depois de
normalizar, a regra `PACE_TETO` do `PlanQualityChecker` não acusa nada** em ritmo escrito como faixa
ou como ritmo único. Hoje o corretor e o verificador discordam em pelo menos cinco casos. Esta change
corrige o comportamento sem mover código. A consolidação de corrigir e verificar no `PaceValidator`
ficou em `deepen-pace-validator-teto-invariante`, que está no backlog.

## Status

- draft (2026-11-28): separada de `deepen-pace-validator-teto-invariante` em `/change`. A change
  original misturava mudança de comportamento (D1–D4) com refactor puro. Por isso foi reclassificada
  de S·Fast para M·Full, por incerteza de design: os desacordos foram lidos no código e não
  reproduzidos (A1), e a grade existe para achar outros. Decisões D1–D4 e Q1–Q5 herdadas, já fechadas
  com o founder (2026-11-25 e 2026-11-27). DoR revisada pelo `spec-reviewer` e pelo Codex em 11-27,
  com os achados incorporados.
- product review (2026-11-28): Go com refinos. Achados incorporados em "Métrica de sucesso", em
  "Riscos" e em A6–A8.
- DoR (2026-11-28, `/implement init`): o `spec-reviewer` deu READY WITH GAPS e o Codex deu NO-GO, com
  seis achados, todos conferidos no código. Três decisões novas do founder:
  - ritmo único recebe só o teto;
  - a leitura de ritmo único fica isolada do cálculo de distância;
  - PROVA fica isenta só no verificador.
  D2 e D4 foram reescritas, CA3 saiu, e entraram D5 (gramática de faixa), D6 (tipo do treino) e
  CA10–CA12. Na segunda passada, o Codex deu GO WITH FIXES, e o único ponto restante foi incorporado:
  congelar os nomes dos cenários rejeitados, não só a contagem.
- ready-for-agent (2026-11-28): DoR aprovado.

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
2. **PROVA no verificador.** A PROVA real é inserida **depois** da normalização
   (`PlanoLlmValidator.inserirProvasDaSemana`, `:95`) e nunca passa pelo corretor. O verificador a
   acusa contra um teto de PROVA que o prompt nunca lista (`ORDEM_EXIBICAO`,
   `PaceHistoricoFormatter.java:37`).
3. **Piso desfaz o teto.** Em `PaceValidator.validar` o piso roda depois do teto e preserva a amplitude
   (`:75-87`). Com teto 4:54 e piso 6:15, a faixa 5:00–7:00/km sai 4:15–6:15/km, mais rápida que o teto.
4. **Formatos.** O corretor só entende faixa canônica (`RITMO_PATTERN`, `PaceValidator.java:30`). O
   verificador acusa qualquer `m:ss` (`PlanQualityChecker.java:170`). Ficam de fora do corretor:
   - ritmo único ("4:00/km");
   - faixa com espaço ou sem `/km` ("4:00 - 4:30/km", "4:00-4:30"), que a sanidade já aceita
     (`FAIXA_LENIENTE`, `PaceValidator.java:107`);
   - texto livre.
5. **Tipo do treino.** O corretor lê o tipo com `TipoTreino.valueOf` literal
   (`NormalizacaoDeTreino.java:705`). O verificador usa `trim().toUpperCase()`
   (`PlanQualityChecker.java:154`). Um "facil" escapa da correção e é acusado.

Para o treinador, cada desacordo é um plano que chega à revisão com uma violação de qualidade que a
normalização podia ter resolvido. Ou é um plano de prova acusado por prescrever o ritmo que é o
objetivo da prova.

## Decisões

- **D1 — teto vence o piso** (2026-11-27). Quando teto e piso não cabem na mesma faixa, a borda rápida
  nunca passa do teto, e a faixa encolhe para caber entre os dois. Se o teto for mais lento que o piso,
  o teto vence e o piso é ignorado. Nunca prescrever mais rápido que o atleta demonstrou.
- **D2 — o corretor passa a corrigir ritmo único, só contra o teto** (2026-11-27, precisada em
  2026-11-28). "4:00/km" mais rápido que o teto vira o teto, ainda como ritmo único. Ritmo único não
  recebe piso nem correção por zona. A leitura de ritmo único fica só no caminho do teto:
  `parsear`/`calcularPaceMedia` não mudam, e a distância derivada também não. Texto livre com `m:ss`
  continua acusado pelo verificador e é exceção declarada do invariante, porque não há como
  reescrevê-lo com segurança.
- **D3 — sanidade vale para ritmo único** (2026-11-27). `sanear` passa a descartar também ritmo único
  fora de 2:30–12:00/km, em todo tipo de treino que passa pela normalização.
- **D4 — PROVA isenta do teto só no verificador** (2026-11-28). A PROVA real não passa pelo corretor,
  então isentá-la no corretor não teria efeito. O verificador deixa de acusar `PACE_TETO` em PROVA.
- **D5 — faixa na gramática da sanidade** (2026-11-28). O caminho do teto lê faixa com a mesma
  gramática de `sanear` (com ou sem espaço, com ou sem `/km`). Quando corrige, ele escreve a faixa no
  formato canônico.
- **D6 — tipo do treino canônico** (2026-11-28). O corretor lê o tipo com `trim().toUpperCase()`,
  como o verificador.

## What Changes

Só `apps/menthoros-backend`. Sem classe de produção nova, sem migration, sem mudança de contrato de
API, de prompt ou de schema da LLM. Os fixes ficam onde o código está hoje (`NormalizacaoDeTreino`,
`PaceValidator`, `PlanQualityChecker`).

1. **Invariante testado (primeiro).** Teste de grade novo, no molde de
   `NormalizacaoDeTreinoInvarianteTotalTest`, com colaboradores reais e teto derivado de histórico por
   `PaceHistoricoFormatter.calcularTetoPorTipo`. Para todo cenário que a normalização aceita, com ritmo
   em faixa, faixa leniente ou ritmo único, `PlanQualityChecker` não devolve violação `PACE_TETO`. Os
   cenários aceitos em `develop` continuam aceitos.
2. **Teto vale para atleta sem zonas de pace.** O guard de `corrigirPaceZona` deixa de retornar só por
   falta de zonas. Sem zonas, a etapa mais rápida que o teto do tipo do treino é deslocada para o teto
   (com a mesma amplitude), e nada mais muda nela.
3. **PROVA isenta no verificador (D4).**
4. **Teto vence o piso (D1).**
5. **Ritmo único e faixa leniente no caminho do teto (D2, D3, D5).**
6. **Tipo do treino canônico no corretor (D6).**

## Non-goals

- Mover corrigir e verificar para a mesma classe e unificar o parser: escopo de
  `deepen-pace-validator-teto-invariante`, que está no backlog.
- Isenção de PROVA no corretor e sanidade da PROVA real inserida depois da normalização.
- Fatores fixos `FATOR_PACE_Z2`/`FATOR_PACE_Z1` (`TreinoNormalizador.java:40-41`). Se a grade achar
  etapa derivada por eles mais rápida que o teto, o caso vira exceção catalogada com follow-up e fica
  fora do CA1. Não é corrigido aqui.
- Distância derivada de ritmo único: `calcularPaceMedia` não muda.
- Verificação de ritmo na edição do treinador (`TreinoPlanejadoServiceImpl`).
- Reescrever ritmo em texto livre. Ele continua acusado, sem correção.
- Verificador de piso e correção de piso nas etapas. O piso continua só no cabeçalho e só em faixa.
- Mudar o cálculo do teto, a tabela de zona por etapa ou a ordem dos passos da receita.
- As outras saídas cedo de `validarZonaEtapa` (zonas incompletas, tipo de etapa fora da tabela) só são
  tocadas onde deixam o teto sem aplicar. A correção por zona nesses casos não muda.

## Critérios de aceite

- **CA1 — invariante.** Given a grade (tipo de treino × atleta com e sem zonas de pace × ritmo do
  cabeçalho e das etapas, em faixa, faixa leniente e ritmo único, mais rápido, igual e mais lento que o
  teto), When `NormalizacaoDeTreino.normalizar` aceita o treino, Then `PlanQualityChecker.check` com a
  regra `PACE_TETO` do mesmo teto devolve zero violações `PACE_TETO`. As exceções catalogadas na 0.2
  ficam fora. Cada tipo de treino tem pelo menos um cenário aceito; um tipo com zero aceitos é falha.
- **CA2 — sem zonas.** Given atleta sem pace de limiar nem zonas manuais e treino CONTINUO com etapa
  PRINCIPAL mais rápida que o teto do histórico, When `NormalizacaoDeTreino.normalizar` roda, Then a
  borda rápida da etapa é igual ao teto (ao segundo) e a amplitude da faixa é preservada.
- **CA4 — PROVA no verificador.** Given plano com treino PROVA de ritmo mais rápido que o teto de
  PROVA, When `PlanQualityChecker.check` roda com `PACE_TETO`, Then não há violação `PACE_TETO` para
  ele.
- **CA5 — teto vence o piso.** Given teto 4:54/km, piso 6:15/km e cabeçalho "5:00-7:00/km", When
  normaliza, Then a faixa final tem borda rápida ≥ 4:54 e borda lenta ≤ 6:15. Given teto 6:30/km e piso
  6:15/km, Then a borda rápida é 6:30 e o piso é ignorado.
- **CA6 — ritmo único corrigido.** Given teto 5:00/km e etapa com "4:00/km", When normaliza, Then a
  etapa sai com "5:00/km".
- **CA7 — sanidade do ritmo único.** Given ritmo "2:00/km" ou "13:00/km" (no cabeçalho ou numa etapa),
  When normaliza, Then o ritmo é descartado, como já acontece com a faixa implausível.
- **CA8 — texto livre.** Given etapa com ritmo em texto livre contendo `m:ss` mais rápido que o teto,
  When normaliza e verifica, Then o texto não é alterado e a violação `PACE_TETO` continua sendo emitida.
- **CA9 — comportamento preservado.** Given a suíte existente (`PaceValidatorTest`,
  `NormalizacaoDeTreinoTest`, `NormalizacaoDeTreinoInvarianteTotalTest`, `PlanQualityCheckerTest`,
  `EvalDeterministicGraderTest`, caracterização e golden do prompt), When roda depois da mudança, Then
  passa. Todo teste cuja expectativa mudou por D1–D6 é listado no PR com a decisão que o justifica.
- **CA10 — ritmo único só contra o teto.** Given ritmo único "8:00/km" no cabeçalho com piso 6:15/km,
  ou numa etapa fora da zona e mais lento que o teto, When normaliza, Then o ritmo sai intacto. Given o
  mesmo treino, Then a distância derivada é igual à de `develop`.
- **CA11 — faixa leniente.** Given teto 5:00/km e cabeçalho "4:00 - 4:30/km" ou "4:00-4:30", When
  normaliza, Then sai "5:00-5:30/km".
- **CA12 — tipo do treino.** Given treino com tipo "facil" ou " FACIL " e ritmo mais rápido que o teto
  de FACIL, When normaliza, Then o ritmo é deslocado para o teto.

## Métrica de sucesso

- `violacoes_plano{key=PACE_TETO}` (`PlanQualityChecker.java:68`), por plano gerado. Meta provisória:
  queda de 50% contra o valor de partida medido na task 0.2. A janela é de duas semanas depois do deploy
  em produção ou de 30 planos gerados, o que vier por último. A 0.2 confirma ou ajusta o número, e ele
  precisa estar escrito aqui antes de abrir o PR. A meta não é zero, porque texto livre continua acusado
  (CA8).
- Para o treinador: menos planos chegando à revisão com alerta de ritmo que a normalização podia ter
  resolvido. O contador não separa PROVA (a tag é só `key`). A ausência de alerta em plano de prova é
  conferida pelo CA4, não pela métrica.

## Riscos e mitigações

- **D1 encolhe faixas.** Uma faixa larga pode virar faixa estreita ou ponto. É o preço de nunca passar
  do teto. A grade "card = editor" (5.042 cenários) mostra se algum total diverge por isso.
- **D3 muda `sanear` para todo tipo.** Ritmo único fora de 2:30–12:00/km some onde antes passava. Os
  passos seguintes já tratam ritmo ausente, porque é o mesmo caminho da faixa implausível.
- **D5 canoniza a faixa corrigida.** Uma faixa leniente que o teto corrige sai canônica, e então passa
  a contar para a distância derivada. Isso só acontece quando ela foi corrigida. A grade "card =
  editor" mostra o impacto.
- **A grade pode passar rejeitando cenários.** A 0.1 congela os nomes dos cenários que `develop`
  rejeita, e a grade falha se esse conjunto mudar.
- **Corretor e verificador continuam com parsers diferentes.** O invariante CA1 é a rede de segurança:
  se os dois lerem um formato de forma diferente, a grade fica vermelha.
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

- **A1.** Os desacordos 1–5 foram lidos no código, não reproduzidos. A task 0 confirma ou derruba.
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
- **A9.** A PROVA real, inserida depois da normalização, fica sem sanidade de ritmo. Ela é determinística
  (vem da prova cadastrada), não da LLM, então não há ritmo absurdo para sanear.
