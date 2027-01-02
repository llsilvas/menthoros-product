# Tasks: add-retroactive-race-from-activity

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. TDD (teste primeiro). Um worktree por repositório, branch
`feat/add-retroactive-race-from-activity`. Dois PRs por repositório: fatia A (1 a 4) e fatia B (5 a 8).

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run` · E2E `npm run test:e2e`

Fixtures sintéticas: nada de nome ou dado de saúde de atleta real.

---

## 0. DoR

- [x] 0.1 Q1, Q2 e Q3 respondidas pelo CPO em 2027-01-02 e registradas em `proposal.md`; T10, T11, T12 e os cenários afetados reescritos.
- [x] 0.2 Pre-mortem em 2027-01-02: PM1 a PM12 em `design.md`.
- [x] 0.3 Reconferido em 2027-01-02: backend `ccbfe82`, front `d68aae3`, `V130` livre, modalidade por `contaNaCarga()`, esta antes do `redesign-coach-athlete-profile`. Repetir no init se `develop` tiver andado.
- [x] 0.4 `fix-athlete-activity-link-visibility` segue em validação por 30 dias; convivência registrada em Dependências.

- [x] 0.5 Q4 decidida em 2027-01-02: ação "Não era o treino do plano" (D-T9, D11).
- [ ] 0.6 Conferir em produção as distâncias exatas da semana da Carla: a tela 7 traz 3,1 e 4,1 km vinculados (7,2), e o resto da change usa 7,0. Corrigir `proposal.md`, V.1 e o protótipo.
- [ ] 0.7 Medir em produção, em 90 dias, realizados do mesmo atleta e dia com duração e distância a menos de 3% entre si (PM8). Havendo caso, decidir a regra antes da 2.2.
- [x] 0.8 Q5 decidida em 2027-01-02: alerta segue pela janela de Treinos recentes (D-T10).

## 1. Backend — prova a partir da atividade (D1, D2, D3)

- [ ] 1.1 Migration com o vínculo, a marca de origem e o índice único; campos em `Prova`.
      verify: `./mvnw verify` sobe o contexto com Flyway em Testcontainers
- [ ] 1.2 RED: criação (T3), 404, 422, 409 e 400 (T7, N2, N3, N4, N10), atleta 403 (N1).
- [ ] 1.3 RED: IT comparando plano, treinos, volume, `reviewStatus` e sincronização antes e depois (T4).
- [ ] 1.4 Service e endpoint; violação do índice único vira 409.
      verify: 1.2 e 1.3 verdes; IT com duas confirmações simultâneas deixa uma prova (N5)
- [ ] 1.5 `ProvaNoPlanoService` ignora a prova retroativa nos quatro métodos da D3, e `TreinoHistoricoProvider` a tira das preparatórias; teste de que `provaNoDiaAnteriorAoInicio` ainda a enxerga (N6, T18).
- [ ] 1.6 Cancelar a prova libera a atividade; apagar a atividade mantém a prova (N7).
- [ ] 1.7 Fora da inferência de limiar e da projeção (T10, conforme a Q1).
      verify: teste com atleta cuja única prova é retroativa, resultado igual ao de sem prova
- [ ] 1.9 `atualizarProva` protege a prova retroativa: alvo recusado, resultado e status mantidos, tolerância de data (T16).
      verify: IT com prova-alvo e temporada `ACTIVE`, idênticas depois da tentativa
- [ ] 1.10 Trava do atleta na confirmação; IT com duas atividades do mesmo dia deixa uma prova (PM11).
- [ ] 1.8 Validação do bloco: `./mvnw clean test`

## 2. Backend — semana e alerta (D4, D5)

- [ ] 2.1 RED: parcelas do volume, atividade no intervalo da semana, `CANCELADO` fora, outro tenant fora (T1, T2, N4).
- [ ] 2.2 `weekVolume` e `unplannedActivities` no `PlanoVigenteDto`, com `race` quando houver prova.
      verify: teste conta as consultas com 1 e com 5 atividades e o número não muda
- [ ] 2.3 RED: alerta com lesão ativa, recente, fora da janela e ausente; limite exato e logo acima; planejado zero; semana anterior em `hoje - 6` e `hoje - 7`; as duas semanas acima (T8, T9, T19).
- [ ] 2.4 `injuryLoadAlert` na raiz do perfil, pela semana de hoje no fuso do atleta e sem depender do plano exibido (T17, PM10), com o `InjuryPolicyResolver` e o limite configurável.
      verify: o log não traz descrição da lesão
- [ ] 2.8 Plano de semana futura sai sem `weekVolume` (PM2); sem plano, sem alerta (PM3).
- [ ] 2.5 Validação do bloco: `./mvnw clean verify`
- [ ] 2.6 `foraDoPlano`, `reconciliationPending`, `raceEligible` e `race` em `RealizadoRecenteDto`, com a mesma consulta de provas da 2.2; `CANCELADO` fora (T11).
- [ ] 2.7 `raceEligible` numa função única para a semana e Treinos recentes: 4,96 e 5,00 km, cada `ReconciliationStatus` e nulo, já prova (T13, T14).

## 3. Front — semana do treinador

- [ ] 3.1 Tipos dos campos novos; ausência deles mantém a semana como hoje.
- [ ] 3.2 Volume com barra em duas parcelas, marca do planejado e texto equivalente para leitor de tela (T2, N9).
- [ ] 3.3 Card da atividade fora do plano no dia dela, com "Ver realizado", "É uma prova?" só com `raceEligible` e o estado "Conciliação pendente" (T1, T13, T14).
- [ ] 3.4 `ExecucaoTreinoDialog` abre sem treino planejado para comparar.
- [ ] 3.5 Alerta de lesão com a ação de editar o próximo treino pendente (T8, T12).
- [ ] 3.6 Ação "É uma prova?" em `RecentTrainingsPanel`, pelo mesmo `raceEligible` da semana, alvo de 44 px (T11, T13, T14).

- [ ] 3.7 "Não era o treino do plano" no item pendente, nas duas superfícies: sucesso recarrega o perfil, falha mantém o item (T15).

## 4. Front — dialog da prova

- [ ] 4.1 Extrair a derivação terreno + distância → `TipoProva` para uso comum com o formulário do atleta.
- [ ] 4.2 Dialog com nome, data, distância e terreno; 5, 10, 21 e 42 viram o enum, o resto `CUSTOMIZADA`.
- [ ] 4.3 Aviso de 3% não bloqueante; distância inválida bloqueia (T5).
- [ ] 4.4 Cancelar não escreve; 409 explica que já existe prova; sucesso recarrega o perfil (T6, T7).
- [ ] 4.5 "Editar prova" abre o `ProvasDialog` existente, sem prova-alvo, status nem resultado quando a prova veio de atividade (T16).
- [ ] 4.6 E2E: confirmar a prova e ver a semana atualizada com o alerta mantido.
- [ ] 4.7 Validação do bloco: `npm run lint && npm run build && npm run test:run && npm run test:e2e`
- [ ] 4.8 E2E: confirmar a prova pela entrada de "Treinos recentes" do perfil (T11).

## 5. Backend — leitura do atleta (D6, D7, D8, D9)

- [ ] 5.1 RED: `unplanned` nos quatro casos e ausência com plano oculto ou ocupado (B2, N8). Atualizar os testes de A6, N8 e N9 da change anterior, citando a D-A2.
- [ ] 5.2 Terceira consulta em lote e a regra nova.
      verify: a resposta não muda entre "plano oculto" e "planejado ocupado"
- [ ] 5.3 RED e função pura das parciais por km: cruzamento, sobra, soma, volta parada, incompletas (B3, PM7).
- [ ] 5.4 `GET /me/realizados/{id}` com `planLink`, `race` e `kmSplits`; 404 para id alheio (B5); atividade com mais de 30 dias abre.
- [ ] 5.5 `race` em `GET /me/treinos`; as demais respostas e o prompt do plano seguem sem os campos novos.
- [ ] 5.6 `treinoRealizadoId` e `registeredFromActivity` no `ProvaOutputDto`.
- [ ] 5.7 Validação do bloco: `./mvnw clean verify`

## 6. Front — lista e Home

- [ ] 6.1 `unplanned` no item da lista e no detalhe; `PlanLinkLine` deixa de tratar estado desconhecido como vinculado. Sem ordem obrigatória com o 5.2.
- [ ] 6.2 Item clicável, com alvo de toque de 44 px ou mais e rótulo acessível.
- [ ] 6.3 "Treinos recentes" na Home com 3 itens; acesso ao detalhe no card "Treino feito" (B1).

## 7. Front — detalhe da atividade

- [ ] 7.1 Rota, página, carregando e erro.
- [ ] 7.2 Resumo, parciais, zonas, trajeto e análise, reusando os componentes existentes.
- [ ] 7.3 Seção ausente explica o motivo; análise e trajeto falham sozinhos (B4).

## 8. Front — Minhas provas e fechamento

- [ ] 8.1 Resultado, "Ver atividade" e a origem da prova (B6).
- [ ] 8.2 E2E do atleta: Home → detalhe → Minhas provas → detalhe.
- [ ] 8.3 Validação do bloco: `npm run lint && npm run build && npm run test:run && npm run test:e2e`

## Validação pós-deploy

- [ ] V.1 Produção, endpoint da prova: registrar a São Silvestre de Carla e Leandro (Q3) e conferir que o plano de 28/12 a 03/01 não mudou. As duas semanas fecham em 03/01 com 22,5 de 11,2 km (Carla) e 23,8 de 10,5 km (Leandro, que tem outra avulsa de 3,0 km em 28/12); o esperado depois do backfill é o alerta mantido nas duas.
- [ ] V.2 Produção, app do atleta: as duas contas veem a prova em Minhas provas e abrem o detalhe; parciais, zonas e trajeto batem com o Garmin.
- [ ] V.3 Produção, limiar e projeção: valores dos dois atletas iguais antes e depois de V.1 (T10).
- [ ] V.4 Produção, D0 + 30 dias: conferir a métrica de volume e contar os alertas de lesão por treinador, para calibrar os 20%.
- [ ] V.5 Abrir o card de calibração de limiar por evidência de esforço (Q1), que fica fora desta change.
