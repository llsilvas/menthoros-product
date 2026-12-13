# Tasks: add-reopened-plan-derived-views

**`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.** Só entra em execução com autorização separada do
fundador **e** depois de `add-reopened-plan-workout-freeze` mergeada em `develop`.

TDD (teste primeiro). Um worktree por repositório.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run`

Branch: `feat/add-reopened-plan-derived-views` nos dois repositórios. Fixtures sintéticas. Nada roda
contra produção.

---

## 0. Verificar as premissas

- [ ] 0.1 Confirmar em `develop` o marcador `revisaoPendente`, a limpeza na aprovação e os campos
      `emRevisao`/`diasEmRevisao` (mãe mergeada). Se não, parar.
- [ ] 0.2 Reconferir as linhas citadas no `design.md` e o número da migration (próxima livre depois
      da `V123` da mãe) contra o HEAD de `develop`.
- [ ] 0.3 Questão aberta 1 do proposal (regenerar a narrativa na aprovação) respondida pelo fundador.

## 1. Schema (backend)

- [ ] 1.1 Migration `V124__add_derived_review_fields.sql`, aditiva: `data_origem_revisao date null` em
      `tb_treino_planejado`; `volume_aprovado_km` e `volume_alvo_aprovado_km` em `tb_plano_semanal`,
      com backfill a partir dos atuais para todos os planos (`D1`, `D2`). Sem `DROP`.
- [ ] 1.2 Campos em `TreinoPlanejado` e `PlanoSemanal`.
- [ ] 1.3 Teste de migration (banco real): backfill grava os aprovados iguais aos atuais.
- **Validação:** `./mvnw clean test`

## 2. Origem do treino movido (backend)

- [ ] 2.1 Teste (vermelho) e gravação de `data_origem_revisao` em `moverTreinoParaData` só quando nula,
      em plano reaberto; aprovação zera (`D1`, `N7c'`).
- [ ] 2.2 `diasEmRevisao` com a união de destino e origem em `buscarPlanoPorAtleta` (`D1`).

## 3. Volume aprovado (backend)

- [ ] 3.1 Teste unitário (vermelho) e `PlanoSemanal.aplicarDeltaVolume` (`D2`).
- [ ] 3.2 Teste (vermelho) e chamada em `ajustarVolumePlano` e nos três pontos de
      `ProvaNoPlanoService`, com `publicado` conforme a regra do `D2` (`N7m'`).
- [ ] 3.3 Aprovação copia os volumes aprovados (`D2`).
- [ ] 3.4 Teste (vermelho) e troca dos dois volumes para `ATLETA` em revisão em `buscarPlanoPorAtleta`
      (`D2`, `N7m`).
- **Validação:** `./mvnw clean test`

## 4. Análise do realizado (backend)

- [ ] 4.1 Teste (vermelho) em `AtletaWorkoutAnalysisServiceImplTest` e omissão da comparação e do
      veredito com `prescricaoEmRevisao` no DTO (`D3`, `N7l`).
- [ ] 4.2 Teste (vermelho) em `WorkoutAnalysisPromptDataBuilderTest` e omissão do bloco `planned` em
      revisão (`D3`, `N7l'`).
- **Validação:** `./mvnw clean verify`

## 5. Aviso na análise (frontend)

- [ ] 5.1 Regenerar o cliente OpenAPI com `prescricaoEmRevisao`.
- [ ] 5.2 Teste (vermelho) e aviso em `WorkoutAnalysisCard` quando `prescricaoEmRevisao`: sem bloco de
      comparação, com o aviso de prescrição em revisão (`D3`, `N7l`). Texto pelo skill de copy, junto
      do selo da mãe.
- **Validação:** `npm run lint && npm run build && npm run test:run`

## Validação pós-deploy

Depende de autorização específica do fundador. Nenhum gap se encerra com o merge.

- [ ] V1 — Critérios `N7c'`, `N7m`, `N7l` · Ambiente: testes do Railway (`develop`) · Componentes:
      `menthoros-backend` e `menthoros-front`. Com atleta e plano sintéticos: aprovar, reabrir por prova,
      mover um treino e mudar a distância de outro. Como atleta: selo na origem e no destino, volume
      igual ao aprovado, análise de treino vinculado sem comparação e com aviso. Aprovar: volume e
      comparação novos.
