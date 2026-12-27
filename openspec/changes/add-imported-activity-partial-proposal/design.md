# Design: add-imported-activity-partial-proposal

## D1. A proposta é derivada na leitura

Sem tabela de propostas e sem escrita na importação: `GET /api/v1/atletas/me/treinos/hoje` calcula. Isso
garante A4 por construção e cobre as três fontes, inclusive o Strava, que não concilia na entrada.

Há proposta quando, ao mesmo tempo:

1. o planejado visível de hoje está `PENDENTE` e tem duração prescrita maior que zero;
2. há avulso de hoje pelas regras do "Concluí" (`avulsoElegivel`: sem vínculo, não cancelado, tipo
   compatível, não triado por humano como `NAO_PLANEJADO`);
3. o avulso é importado (`fonteDados` diferente de registro manual);
4. o score dele contra o planejado é menor que 0,80;
5. a fração (D2) está entre 0,150 e 0,850, inclusive;
6. nem o avulso nem uma cópia dele (D6) teve a proposta recusada ou confirmada.

Reusar `avulsoElegivel` com os filtros 3 a 6 antes da escolha, para a recusada não esconder a segunda.

## D2. Fração proposta

`duração do realizado ÷ duração prescrita`, em segundos, 3 casas, HALF_UP. Vale também
com etapas e com etapa única. No caso de 2026-12-26: 33,6 / 55 = 0,611. A distância não entra no cálculo.

## D3. Contrato

`TreinoHojeDto` ganha `propostaParcial` (nulo quando não há):
`{ treinoRealizadoId, fracao, duracaoFeitaMin, distanciaKm }`. O planejado é o `treinoPlanejadoId` que o
DTO já traz. O GET continua sem escrita.

| Operação | Corpo | 200 | 422 / 409 |
|---|---|---|---|
| `POST .../parcial/proposta/confirmar` | `{ treinoPlanejadoId, treinoRealizadoId, fracao }` | `PARCIAL`; repetir a mesma confirmação é idempotente | 422: proposta não vale mais; 409: o planejado de hoje ou a fração mudou |
| `POST .../parcial/proposta/recusar` | `{ treinoRealizadoId }` | sem aquela proposta; idempotente | 422: não é avulso de hoje do próprio atleta |
| `POST .../parcial/proposta/exibida` | `{ treinoRealizadoId }` | grava a primeira exibição; idempotente | 422: idem |

Prefixo `/api/v1/atletas/me/treinos/hoje`. Papéis ATLETA/ADMIN; `atletaId` vem do token. Os ids do
cliente só valem se saírem das consultas do próprio atleta e tenant.

O confirmar recalcula a proposta sob o lock do "Concluí": planejado primeiro, depois o realizado
(`travarPlanejadoDeHoje`, `travarAvulsoAindaLivre`). O `POST .../parcial` manual não muda.

## D4. Persistência

Migration aditiva em `tb_treino_realizado` (próximo número livre; hoje V128), todas nulas:

- `parcial_proposto_em`: primeira exibição (métrica);
- `parcial_recusado_em`: recusa (A3);
- `parcial_confirmado_em` e `parcial_planejado_id`: confirmação, e qual planejado a recebeu (retry, D6).

`TreinoRealizado` não tem `@Version` nem `@DynamicUpdate`, e o re-sync do Strava salva a entidade que
carregou antes (`StravaActivityServiceImpl.java:272-284`). Para não apagar os marcadores, eles são
`updatable = false` e só mudam por update condicional dedicado. Nada no enum.

## D5. Tela

Cartão acima das ações em `AthleteWorkoutPage`: "Seu relógio registrou 34 de 55 min (61%)", com
"Confirmar" e "Não registrar como parcial". Ao renderizar, o front chama `exibida`. Enquanto o cartão existe, "Concluí o treino", "Fiz só uma parte" e o
pulo continuam. Depois de confirmar, vale o estado "Feito em parte" que já existe.

## D6. Atividade confirmada sai da conciliação automática

Sem isso, o scheduler do dia seguinte reconcilia a mesma atividade na janela de ±1 dia, e um treino curto
vizinho pode receber score ≥ 0,80: a mesma corrida contaria duas vezes na aderência.

- O descarte fica no `ReconciliationDecisionExecutor`, por onde os três caminhos passam. Antes de gravar,
  ele trava a linha do realizado e relê o marcador no banco; filtrar a entidade já carregada não basta,
  porque o `FitWorkoutReconciler` a lê sem lock (`:43-56`). Não altera o `reconciliationStatus`.
- **Cópias:** mesmo atleta e data, duração e distância dentro de ±5%, a regra de
  `ActivityDedupServiceImpl.saoSimilares`. Recusa e confirmação valem para elas, importadas antes ou depois.

A atividade continua visível na lista de pendentes do treinador (limite já declarado no N11).

## Alternativas descartadas

- Aplicar o parcial sozinho na importação: recusado pelo fundador (EMENDA-1).
- Baixar o corte de vínculo: vincular marca `REALIZADO`, não parcial.
- Gravar a proposta na importação: estado a manter em três caminhos e a invalidar quando o plano muda.
