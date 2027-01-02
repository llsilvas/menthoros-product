# Tasks: add-training-consistency-map

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. TDD (teste primeiro). Um worktree por repositório, branch
`feat/add-training-consistency-map`. Três PRs de front (A, B, C) e dois de backend (A; C).

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run` · E2E `npm run test:e2e`

Fixtures sintéticas: nada de nome ou treino de atleta real.

---

## 0. DoR

- [ ] 0.1 Fundador decide DP1 a DP5; `proposal.md`, `design.md` e `specs/` refletem as respostas.
- [ ] 0.2 Pre-mortem da trilha Full, com achados incorporados em `design.md`.
- [ ] 0.3 Medir em produção, nas últimas 12 semanas: treinos vencidos sem vínculo em dia com atividade sem
      vínculo, sobre todos os vencidos sem vínculo. **Acima de 20%, parar e levar ao fundador** (R1).
- [ ] 0.4 Medir o baseline da métrica de sucesso e a diferença de percentual por atleta entre a conta atual e a D3.
- [ ] 0.5 Contar `REALIZADO` ou `CONCLUIDO` sem realizado vinculado; se houver, decidir o estado na D2.
- [ ] 0.6 Reconferir em `develop` as referências do design e o estado de `redesign-coach-athlete-profile` e `fix-coach-partial-workout-state`.

## 1. Backend — derivação e endpoints de um atleta (fatia A)

- [ ] 1.1 RED: tabela da D2, uma linha por caso, e a ordem entre elas (C1, C3, C4, C5, N4).
- [ ] 1.2 RED: totais iguais à soma dos dias em janelas de 1, 4, 12 e 53 semanas (C2); dois treinos no dia (N8).
- [ ] 1.3 `TrainingConsistencyCalculator` e DTOs.
      verify: 1.1 e 1.2 verdes
- [ ] 1.4 Projeções da D7.
      verify: IT conta as consultas com 1 e com 53 semanas e o número não muda
- [ ] 1.5 `GET /me/consistencia` com o predicado de visibilidade (A4) e `historyStart` de todo o histórico (A3).
      verify: a resposta é igual entre "plano oculto" e "sem plano"
- [ ] 1.6 `GET /coach/atletas/{id}/consistencia`; 404 de outro tenant, 403 de atleta, 400 de intervalo (N1, N2, N3).
- [ ] 1.7 Validação do bloco: `./mvnw clean verify`

## 2. Backend — denominador único (fatia A, commit próprio)

- [ ] 2.1 RED: roster, perfil e mapa com o mesmo percentual (C6); virada do dia em fuso diferente do servidor.
- [ ] 2.2 `getAderencia4Semanas` e `getAderenciaSemanal` delegam à derivação; ajustar os testes do PR #157, citando a DP1.
- [ ] 2.3 Testes da progressão passam **sem alteração**.
      verify: `git diff` não toca os testes de `ProgressaoTreinoServiceImpl`
- [ ] 2.4 `upcoming` no DTO de 4 semanas do roster e do perfil.
- [ ] 2.5 Front: "N por vir" no tooltip da célula "Ader." do Inbox.
- [ ] 2.6 Validação do bloco: `./mvnw clean verify`

## 3. Front — base compartilhada (fatia A)

- [ ] 3.1 Tokens `consistency.*`.
      verify: teste calcula o contraste de cada um sobre `elevation.card` e exige ≥ 3:1
- [ ] 3.2 Escala, nomes e frases, com os limites 39/40, 54/55 e 79/80 min testados (X1).
- [ ] 3.3 `ConsistencyGrid` nos dois modos e `ConsistencyLegend`.
      verify: teste de teclado cobre Tab, setas, Home, End, Enter e a volta do Tab ao último treino (A5)
- [ ] 3.4 Validação do bloco: `npm run lint && npm run build && npm run test:run`

## 4. Front — Progresso do atleta (fatia A)

- [ ] 4.1 Hook e serviço; o bloco 3 deixa de chamar `/me/aderencia`.
- [ ] 4.2 `AdherenceBlock` com mapa, painel, setas e regra de contagem (A1, A2).
- [ ] 4.3 Atleta novo, sem treino vencido e erro (A3, N5, N6, N7).
- [ ] 4.4 Aviso de atividade fora do plano no painel (DP2).
- [ ] 4.5 E2E em 390×844: abrir, tocar num dia, usar as setas; sem rolagem lateral.
- [ ] 4.6 Validação do bloco: `npm run lint && npm run build && npm run test:run && npm run test:e2e`

## 5. Front — card do perfil (fatia B)

- [ ] 5.1 `ConsistencyCard` com seletor governando barras, contadores e mapa (B1, B2, B3).
- [ ] 5.2 Escala 90/70/40 nas barras; `AdherenceChart` sai se ninguém mais o usar.
- [ ] 5.3 Texto por semana para leitor de tela; nenhuma frase mandando passar o mouse.
- [ ] 5.4 Nomes dos estados no perfil, conforme a DP4.
- [ ] 5.5 Ajustar `design.md` e `tasks.md` de `redesign-coach-athlete-profile`, conforme a DP5.
- [ ] 5.6 Validação do bloco: `npm run lint && npm run build && npm run test:run && npm run test:e2e`

## 6. Backend — lista da assessoria (fatia C)

- [ ] 6.1 RED: só atletas do tenant; consultas constantes com 1 e com 30 atletas (L4).
- [ ] 6.2 `GET /coach/consistencia` com agregados por semana.
- [ ] 6.3 Validação do bloco: `./mvnw clean verify`

## 7. Front — lista da assessoria (fatia C)

- [ ] 7.1 Rota, item na barra lateral, carregando, erro e assessoria sem atletas.
- [ ] 7.2 Tabela ordenada com seta e `aria-sort` (L1); "1 barra = 1 semana".
- [ ] 7.3 Painel de 12 meses com foco no título ao escolher (L2); "1 quadrado = 1 dia".
- [ ] 7.4 Link "Ver 12 meses" no card do perfil, com o atleta na URL (L3).
- [ ] 7.5 E2E: perfil → 12 meses → outro atleta, em 1366×625 e 1093×500.
- [ ] 7.6 Validação do bloco: `npm run lint && npm run build && npm run test:run && npm run test:e2e`

## Validação pós-deploy

- [ ] V.1 Produção, roster (fatia A): comparar o percentual de 4 semanas de cada atleta antes e depois; toda diferença se explica pela tabela da D3.
- [ ] V.2 Produção, app do atleta: três contas (histórico completo, novo, com plano em revisão) conferidas contra o banco.
- [ ] V.3 Produção, `GET /coach/consistencia`: tempo de resposta com a maior assessoria, p95 abaixo de 500 ms.
- [ ] V.4 Produção, D0 + 30 dias: métrica de sucesso e métrica de guarda.
