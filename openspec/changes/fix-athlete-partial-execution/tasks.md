# Tasks: fix-athlete-partial-execution

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. O gap não fecha no merge.

TDD (teste primeiro). Backend: `src/main/java/br/com/menthoros/backend`. Front:
`src/features/athlete`.

---

## 0. DoR / premissas

- [ ] 0.1 Confirmar em `develop` as linhas citadas: `TreinoExecucaoStatus.java:11`,
      `AthleteWorkoutPage.tsx:132`, `TreinoServiceImpl.java:618`,
      `TreinoPlanejadoRepository.java:158`.
- [ ] 0.2 Decidir no DoR como o parcial é representado (fração, etapas concluídas ou só o estado).
- [ ] 0.3 Confirmar se há migration necessária para o parcial.
- [ ] 0.4 Pre-mortem (trilha Full).

## 1. RED — backend

- [ ] 1.1 Teste: concluir treino planejado grava `REALIZADO` e vínculo ao realizado (A1, A6).
- [ ] 1.2 Teste: plano em `AGUARDANDO_REVISAO`/`REJEITADO` não recebe vínculo (A5, N1).
- [ ] 1.3 Teste: parcial grava `PARCIAL` (A3).
- [ ] 1.4 Teste: clique duplo não duplica (N2).
- [ ] 1.5 Teste: atividade importada no mesmo dia não duplica (N4).

## 2. GREEN — backend

- [ ] 2.1 Escrita de conclusão no serviço de treino do atleta com vínculo.
- [ ] 2.2 Regra de visibilidade aplicada ao vínculo por conclusão e ao match manual.
- [ ] 2.3 Escrita de `PARCIAL` na origem (tela e importação), conforme decisão 0.2.

## 3. GREEN — front

- [ ] 3.1 "Concluí o treino" chama a conclusão em vez de navegar ao log manual (A1).
- [ ] 3.2 Estado parcial visível na tela do treino (A3).
- [ ] 3.3 Teste existente que assere a navegação para o registro manual é atualizado (A4 preservado
      para treino avulso).

## 4. Verificação

- [ ] 4.1 `clean verify` verde no backend; `npm run lint && npm run build && npm run test:run` no front.
- [ ] 4.2 Nenhum backfill; contagem de realizados sem vínculo inalterada pelo PR.
