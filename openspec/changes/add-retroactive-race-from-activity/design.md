# Design: add-retroactive-race-from-activity

> Código conferido em `develop`: backend `ccbfe82`, front `87b0e80` (2027-01-02).

## D1. Criar por caminho próprio, não pelo `criarProva`

| Opção | Consequência |
|---|---|
| Reusar `POST /atletas/{id}/provas` | `criarProva` chama `aplicarProvaEmSemanaExistente`: apaga `PENDENTE` do dia, insere `PROVA`, recalcula `volumePlanejadoKm` e reabre a revisão de plano `APROVADO`. Contraria T4 |
| Criar um planejado `PROVA` e conciliar | O plano passa a dizer que a prova estava prevista. Falso, e mexe no volume planejado |
| **Endpoint próprio (escolhida)** | Grava a prova e o vínculo com a atividade. Não chama `ProvaNoPlanoService` |

`POST /api/v1/coach/atletas/{atletaId}/realizados/{treinoRealizadoId}/prova` · `TECNICO`, `ADMIN` · 201 com
`ProvaOutputDto`.

```json
{ "nomeProva": "São Silvestre 2026", "dataProva": "2026-12-31",
  "tipoProva": "CORRIDA_RUA", "distancia": "CUSTOMIZADA", "distanciaKm": 15.0 }
```

O servidor define o resto: `foiRealizada = true`, `statusProva = CONCLUIDA`, `provaAlvo = false`,
`revisadaPeloCoach = true` e `tempoRealizado = realizado.duracaoMin`, a mesma fonte do
`ProvaResultadoSyncer`. O cliente não envia tempo.

| Situação | Resposta |
|---|---|
| Atividade inexistente, de outro atleta ou tenant | 404 |
| Vinculada a planejado, `CANCELADO`, `AMBIGUO` ou `PENDENTE` | 422 |
| Atividade já é prova, ou há prova não cancelada na data | 409 |
| Data a mais de 1 dia da atividade, nome vazio, `CUSTOMIZADA` sem km | 400 |

O piso de 5 km (D-T7) é da pergunta na tela, não do endpoint: ele evita ruído, não define o que é prova. Uma
prova mais curta ainda pode ser registrada pela API.

A divergência de 3% é aviso do front, calculada sobre a distância informada:
`|relógio − informada| ÷ informada`. O backend não recusa.

## D2. Vínculo prova ↔ atividade

Migration `V130` (conferir o número no init):

```sql
ALTER TABLE tb_prova
  ADD COLUMN treino_realizado_id uuid NULL
      REFERENCES tb_treino_realizado(id) ON DELETE SET NULL,
  ADD COLUMN registered_from_activity boolean NOT NULL DEFAULT false;
CREATE UNIQUE INDEX uq_prova_treino_realizado
  ON tb_prova (treino_realizado_id) WHERE treino_realizado_id IS NOT NULL;
```

- O índice único garante N5. A violação vira 409.
- `registered_from_activity` existe por causa da N7: com `ON DELETE SET NULL`, só a FK não diria mais que a
  prova é retroativa, e ela voltaria a alimentar a inferência.
- A prova planejada e executada continua ligada por `TreinoPlanejado.prova`. Não há backfill.

**Cancelar ou apagar a prova retroativa** libera a atividade: `treino_realizado_id` é zerado no cancelamento,
e ela volta a "fora do plano".

## D3. A prova retroativa nunca entra no plano

`ProvaNoPlanoService` ignora provas com `registered_from_activity = true` em `garantirProvasNaSemana` (N6),
`aplicarProvaEmSemanaExistente`, `removerProvaDeSemanaExistente` e `atualizarTreinoVinculado`. Sem isso,
"Editar prova" com troca de data inseriria um treino e reabriria a revisão.

`provaNoDiaAnteriorAoInicio` **continua** enxergando a prova: serve para proteger o dia seguinte, e a
recuperação vale do mesmo jeito.

## D4. Volume da semana

`PlanoVigenteDto` ganha campos aditivos:

```
weekVolume:          { plannedKm, executedPlannedKm, executedUnplannedKm }
unplannedActivities: [ { treinoRealizadoId, dataTreino, distanciaKm, duracaoSeg, paceMedia, fcMedia, fcMax,
                         elevacaoGanhoMetros, percepcaoEsforco, fonteDados, deviceName,
                         reconciliationPending, raceEligible,
                         race: { provaId, nomeProva } | ausente } ]
injuryLoadAlert:     { reason: INJURY_ACTIVE | INJURY_RECENT, excessPct | ausente } | ausente
```

- **Fora do plano** = realizado do atleta e tenant, com data entre `semanaInicio` e `semanaFim`, sem
  planejado vinculado e sem `CANCELADO`.
- **`AMBIGUO` e `PENDENTE` contam como fora do plano** (D-T8): entram na soma e na parcela avulsa, para o volume
  não esconder corrida do treinador. Aparecem com "Conciliação pendente" no lugar de "Não planejado", porque
  ainda podem ser o treino do plano, e sem "É uma prova?".
- **Modalidade:** só entra na soma o que o volume semanal já conta como corrida. O critério vigente é
  conferido na task 0.3.
- `plannedKm` soma os treinos exibidos, sem `DESCANSO`.
- Valores saem sem arredondar. O front soma e só então usa `formatKmPt` (D-T1): arredondar as parcelas antes
  pode errar o total.
- Uma consulta a mais por perfil, mais uma para as provas vinculadas. Nenhuma por atividade.
- Falha parcial segue o padrão `buscarNullable` do perfil: sem o volume, a semana continua como hoje.

**`raceEligible`** é calculado uma vez, no backend, e vale para a semana e para Treinos recentes. É verdadeiro
quando a atividade está sem planejado, não está `CANCELADO`, `AMBIGUO` nem `PENDENTE`, ainda não é prova e tem
`distanciaKm >= 5` (`coach.retroactive-race.min-distance-km: 5`, D-T7). A comparação usa o valor gravado, não o
arredondado: 4,96 km aparece como 5,0 e não pergunta. Status nulo conta como não planejado.

Em `realizadosRecentes` (janela de 7 dias, já existente), `RealizadoRecenteDto` ganha quatro campos aditivos:
`foraDoPlano`, `reconciliationPending`, `raceEligible` e `race { provaId, nomeProva } | ausente`. Sem consulta nova: `buscarRealizadosRecentes`
já traz o `id`, a data, a distância e o status; só `race` depende das provas que o perfil já carrega. É o que
permite a ação da D10.

## D5. Alerta de lesão

Calculado no backend, com o `InjuryPolicyResolver` e a mesma janela do planner. Não se cria segunda regra.

- `INJURY_ACTIVE` e `INJURY_RECENT` habilitam o alerta. `INJURY_DESCRIPTION_UNSTRUCTURED` não.
- Dispara com `realizado > plannedKm × (1 + limite)`, `coach.injury-load-alert.excess-threshold-pct: 20`.
  Exatamente 20% não dispara.
- `plannedKm = 0` com realizado maior que zero dispara sem `excessPct`.
- O estado "prova" não entra na conta (D-T4).
- A tela não mostra a descrição da lesão no alerta; ela já está no cabeçalho do perfil.

Verificado em produção em 2027-01-02: o resolver lê `AthleteSnapshot` montado de `tb_atleta`
(`PlanoTreinoPromptBuilder`, `PlannerShadowService`), não de `tb_injury_event`. Por isso lesão cadastrada sem
evento é `INJURY_ACTIVE` (Carla) e liberada há até 30 dias é `INJURY_RECENT` (Leandro, `CLEARED` em 28/12). O
sinal `LESAO_REPORTADA` da fila de atenção é outro caminho; não usar aqui nem como critério de teste.

Texto: "Volume acima do plano com lesão em retorno" ou "… com lesão ativa". A ação leva à edição do próximo
treino pendente e some quando não há treino editável.

## D6. "Não planejado" para o atleta

`PlanLinkState` ganha `UNPLANNED`. Revê os passos 3 e 5 da D7 de `fix-athlete-activity-link-visibility`:

1. `CANCELADO` → ausente.
2. Vinculada: como hoje.
3. Triada pelo treinador como não planejada → `UNPLANNED` (era ausente, N8).
4. Planejado livre, devido e visível no dia → `UNLINKED`, como hoje.
5. **Nenhum** planejado devido no dia, em qualquer visibilidade → `UNPLANNED` (era ausente, A6 e N9).
6. Senão → ausente. Cobre planejado oculto (N8 desta change) e planejado já ocupado por outra atividade (Q6).

O passo 5 exige uma terceira consulta em lote: dias com planejado devido **sem** o filtro de visibilidade. O
resultado só decide entre 5 e 6 e nunca sai na resposta.

O delta é `ADDED` porque a capability ainda não é canônica. A2, A5, A7, A8, A10, N5, N6, N7, N10 e N12 da
change anterior continuam valendo; no archive, A6, N8 e N9 devem ser **substituídos**, não somados.

`ReconciliationStatus` continua fora do DTO (A7). O front que não conhece `UNPLANNED` precisa não mostrar
nada: hoje `PlanLinkLine` trata todo estado diferente de `UNLINKED` como vinculado, então **o front vai
antes do backend**, ou os dois juntos.

## D7. Detalhe da atividade

`GET /api/v1/atletas/me/realizados/{id}` · `ATLETA`, `ADMIN` · 404 para id alheio. Necessário porque
`GET /me/treinos` vai só até 30 dias e "Minhas provas" não tem esse limite.

Devolve `TreinoRealizadoOutputDto` com `planLink` e dois campos novos, nulos em todas as outras respostas:
`race { provaId, nomeProva }` e `kmSplits [ { km, distanceKm, paceSecPerKm } ]`. `race` também sai em
`GET /me/treinos`. Análise e trajeto seguem nos endpoints atuais, com carregamento e erro próprios: a falha
de um não derruba a tela.

Rota `/athlete/training/:id`. A Home reusa `RecentTrainingsList` com 3 itens.

## D8. Parciais por km

Função pura no domínio, entrada `[(distanciaKm, duracao)]` na ordem de `tb_etapa_realizada`:

1. Percorre as parciais acumulando distância.
2. Parcial que cruza a virada do km é repartida na proporção da distância (P3).
3. O que sobra no fim vira a última linha, com a distância real.
4. Parcial sem distância ou sem duração, ou nenhuma parcial: lista vazia. Não inventa linha.

Invariantes de teste: a soma das distâncias e a dos tempos são iguais às da entrada, com tolerância de 1 s.
Sobra menor que 0,01 km é absorvida pelo último km.

Destaque do km mais rápido: só entre os completos. Fica no front.

## D9. Minhas provas

`ProvaOutputDto` ganha `treinoRealizadoId` e `registeredFromActivity`. O card mostra `tempoRealizado`, a
distância e o pace calculado dos dois. "Ver atividade" só aparece com `treinoRealizadoId`.

A distância da prova (15,0 oficial) pode diferir da atividade (15,5 do relógio). Cada tela mostra a sua, e o
pace de cada uma acompanha a própria distância.

## D10. "É uma prova?" em Treinos recentes (Q2)

`RecentTrainingsPanel` (`Treinos recentes`, 6 colunas do perfil, cobertura hoje-6 a hoje) passa a ser a segunda
entrada da ação, para o que escapou da semana vigente.

- Condição de exibição: `raceEligible = true` (D4), a mesma da semana. Confirmado mostra o nome da prova e
  "Prova"; com conciliação pendente mostra esse estado.
- O botão abre o mesmo dialog da D1 e chama o mesmo endpoint. Nada de rota nova, nada de permissão nova.
- Matriz de ação: "É uma prova?" é botão de contorno e "Ver realizado" é ação de texto, como na semana. Não é
  primária porque não confirmar é o padrão (D-T3). O item não é clicável no corpo, só nos dois alvos (o card de recentes do coach hoje é texto).
- Depois de confirmar, o painel recarrega o perfil. O item 30/12 que já era vinculado continua sem ação.
- O `List` do painel é uma lista de linhas: cada item passa a ser um `ListItem` com uma linha de ações no fim,
  alvo de 44 px, e nada muda no espaço vazio "Nenhum treino nos últimos 7 dias".
- Prazo: a janela é de 7 dias. Atividade mais velha não tem entrada nesta change; só backfill (Q3).
- **Piso de 5 km (D-T7).** A medição mostra avulsos pequenos nas duas contas (1,6 km e 3,0 km), e perguntar "É
  uma prova?" em corrida de aquecimento vira ruído. É o mesmo piso da métrica de sucesso.

## D11. Resolver a conciliação pendente no item (D-T9)

Item com `reconciliationPending` mostra "Não era o treino do plano", na semana e em Treinos recentes. Chama
`POST /api/v1/reconciliation/{treinoRealizadoId}/mark-not-planned`, que já aceita `TECNICO`, grava
`NAO_PLANEJADO` com o autor e registra auditoria. Sem mudança no backend. Depois, o perfil recarrega e
`raceEligible` decide se a pergunta aparece.

- O endpoint desvincula sem perguntar. Se outra sessão tiver vinculado a atividade nesse meio tempo, o vínculo
  se perde. Por isso a ação só existe no estado pendente, e o perfil é recarregado antes de qualquer nova ação.
- Triagem humana muda a aderência: o treino do dia deixa de ficar em dúvida e conta como não cumprido
  (`AdherenceCalculator.temTriagemHumanaDeNaoCorrespondencia`). É o efeito correto da resposta (R5).
- Falha mantém o item pendente e mostra o erro.

Fora daqui: o atleta não vê "É uma prova?" em nenhuma superfície, e a confirmação não notifica o atleta.
