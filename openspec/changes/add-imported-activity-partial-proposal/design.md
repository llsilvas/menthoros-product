# Design: add-imported-activity-partial-proposal

Segunda versão (2026-12-27), depois do DoR NOT READY sobre `5395569c` (registro em `proposal.md`).
Premissa da simplificação: o estado fica só no `TreinoPlanejado`, e quem diz se haveria vínculo é o
próprio motor de conciliação. Saem a regra de cópias por similaridade, o marcador no realizado e o
travamento do realizado.

## D1. A proposta é derivada na leitura

Sem tabela e sem escrita na importação: `GET /api/v1/atletas/me/treinos/hoje` calcula (A4 por
construção; cobre FIT, intervals.icu e Strava). O GET continua sem escrita.

Há proposta quando, ao mesmo tempo:

1. o planejado visível de hoje está `PENDENTE`, tem duração prescrita maior que zero e
   `partialProposalDismissedAt` nulo;
2. o dia tem **exatamente uma** atividade não cancelada de tipo compatível, contando as vinculadas e
   as manuais;
3. essa atividade está sem vínculo, é importada (`fonteDados` não nulo, diferente de `MANUAL` e de
   `IA_GERADO`) e não foi triada por humano como `NAO_PLANEJADO`;
4. a fração (D2) está entre 0,150 e 0,850, inclusive;
5. o motor **não a vincularia**: a decisão calculada sem gravar, sobre os candidatos do
   `CandidateSelector`, não é `VINCULADO_AUTOMATICO`.

O item 2 é o que impede propor o aquecimento de uma corrida completa e contar duas vezes a corrida que
chegou por duas fontes. Com duas ou mais atividades no dia não há proposta, e tudo segue como hoje.

O item 5 usa o mesmo cálculo que grava: `ReconciliationDecisionExecutor` passa a ter `avaliar` (scores,
motor e guarda de campos ausentes, sem efeito) e `executar` = `avaliar` + persistência. Assim valem o
veto por distância ausente, o empate (`TIE_BREAK`) e os planejados vizinhos de ±1 dia.

## D2. Fração proposta

`duração do realizado ÷ duração prescrita`, em segundos, 3 casas, HALF_UP, também com etapas e com
etapa única. No caso de 2026-12-26: 33,6 / 55 = 0,611. A distância não entra.

## D3. Contrato

`TreinoHojeDto` ganha `partialProposal` (nulo quando não há):
`{ activityId, fraction, doneDurationMin, distanceKm }`. O planejado é o `id` do DTO.

Prefixo `/api/v1/atletas/me/treinos/hoje/partial-proposal`, papéis ATLETA/ADMIN, `atletaId` do token.
Todas devolvem `TreinoHojeDto` e travam o planejado de hoje como o "Concluí"
(`travarPlanejadoDeHoje`). Só o planejado é travado e gravado.

| Operação | Corpo | 200 | 409 | 422 |
|---|---|---|---|---|
| `POST /confirm` | `{ plannedWorkoutId, activityId, fraction }` | grava `PARCIAL`, fração e `partialConfirmedAt`; repetir com o mesmo planejado e fração devolve o mesmo estado | o planejado de hoje é outro, ou a atividade ou a fração da proposta mudaram | não há mais proposta (inclui `PERDIDO`, `REALIZADO`, segunda atividade no dia) |
| `POST /dismiss` | `{ plannedWorkoutId }` | grava `partialProposalDismissedAt`; idempotente | o planejado de hoje é outro | sem treino hoje, ou planejado fora de `PENDENTE` |
| `POST /shown` | `{ plannedWorkoutId }` | grava a primeira exibição, só se há proposta; idempotente | o planejado de hoje é outro | sem treino hoje |

Ordem das checagens no `confirm`: (1) repetição (`PARCIAL` com `partialConfirmedAt`, mesmo planejado e
fração) devolve 200; (2) sem proposta, 422; (3) planejado diferente, 409; (4) atividade ou fração
diferente, 409.

O `POST .../parcial` manual não muda.

## D4. Persistência

Migration aditiva em `tb_treino_planejado` (próximo número livre; hoje V128), três colunas
`timestamptz` nulas: `partial_proposal_shown_at`, `partial_proposal_dismissed_at`,
`partial_confirmed_at`. Sem FK nova, sem enum, sem backfill. O planejado tem `@Version`, então escrita
concorrente falha em vez de sobrescrever. `partial_confirmed_at` distingue o parcial confirmado do
declarado.

## D5. Tela

Cartão acima das ações em `AthleteWorkoutPage`: "Seu relógio registrou 34 de 55 min (61%)", com
"Confirmar" e "Não registrar como parcial". Ao mostrar o cartão o front chama `shown` e ignora erro
dessa chamada. Em 409 ou 422 de `confirm` ou `dismiss`, o front recarrega o treino e mostra
"O treino mudou. Confira e tente de novo." (409) ou a mensagem da API (422). Se a recarga trouxer
`PERDIDO`, vale o cartão de pulo, sem mensagem. "Concluí o treino", "Fiz só uma parte" e o pulo continuam. Depois de confirmar vale o estado
"Feito em parte" que já existe.

## D6. O dia confirmado sai da conciliação automática

Se há planejado do atleta na data da atividade, de tipo compatível, com `partialConfirmedAt`
preenchido, `CandidateSelector` devolve lista vazia. A atividade sai como `NAO_PLANEJADO` e não se
vincula a vizinho. Cobre a cópia que chega depois, sem regra de similaridade, nos três caminhos
automáticos. O vínculo manual do treinador não usa o seletor e não muda. O marcador não é apagado quando o
treinador leva o dia a `PERDIDO`: o dia segue excluído.

Corrida entre confirmar e conciliar: a proposta só existe quando o motor não vincularia, e o
`confirm` refaz o cálculo. Uma conciliação em voo sobre os mesmos dados chega à mesma decisão de não
vincular.

## Limites aceitos

- Atleta com duas fontes importando a mesma corrida, ou com aquecimento separado, não recebe proposta.
- Recusar vale para o planejado, não para a atividade.
- Se a corrida completa sincronizar depois de o atleta confirmar o aquecimento, o dia fica `PARCIAL`;
  o treinador corrige.
- Conciliação em voo enquanto o treinador edita o plano pode vincular um vizinho (janela de uma
  transação).
- Em plano reaberto, o treinador pode mover de dia um parcial confirmado; o dia original perde a
  exclusão de D6 e a atividade pode vincular um vizinho.
- Vínculo manual do treinador na mesma atividade, concorrente com o `confirm`, conta a corrida duas
  vezes (só o planejado é travado).

## Alternativas descartadas

- Aplicar o parcial sozinho na importação: recusado pelo fundador (EMENDA-1).
- Baixar o corte de vínculo: vincular marca `REALIZADO`, não parcial.
- Gravar a proposta na importação: estado em três caminhos, a invalidar quando o plano muda.
- Marcador no realizado com cópias por ±5% (primeira versão): travamento cruzado, sobrescrita pelo
  re-sync do Strava e risco de juntar duas corridas distintas.
