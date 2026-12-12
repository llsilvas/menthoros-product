# Tasks: add-reopened-plan-workout-freeze

**`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.** Estas tasks só entram em execução com autorização
separada do fundador (handoff `HND-INI-04-20261210` §5.3) **e** depois de
`fix-athlete-visibility-predicate` mergeada em `develop`.

TDD (teste primeiro). Um worktree por repositório.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build`

Branch: `feat/add-reopened-plan-workout-freeze` nos dois repositórios. Fixtures sintéticas. Nada roda
contra produção.

---

## 0. Verificar as premissas antes de escrever

- [ ] 0.1 Confirmar que `findVisiveisParaAtletaNoPeriodo` e `VISIVEL_AO_ATLETA` existem em `develop`.
      Se não, parar: a dependência não foi entregue.
- [ ] 0.2 Listar **todo** ponto de escrita em `TreinoPlanejado` alcançável pelo treinador com o plano
      em `AGUARDANDO_REVISAO` (editar, mover data, criar, excluir, lote, regeneração). Registrar no
      `design.md` (`D2`). Cada um vira um caso de teste no bloco 2.
- [ ] 0.3 Medir o que a reabertura por prova escreve nos treinos da semana além do treino `PROVA`.
      Se alterar outros treinos, **parar e apresentar** antes do bloco 2.
- [ ] 0.6 (`PM-3`, `PM-4`, `PM-5`) Fechar no `design.md` as três pendências do pre-mortem antes do
      bloco 1: gate no processador de push, coordenação edição × aprovação, edição de prova. Se o
      tamanho sair de `M`, **parar e apresentar**.
- [ ] 0.4 Localizar no front a tela do plano do atleta e o ponto onde o selo entra; confirmar que
      nenhum outro consumidor do DTO do plano quebra com os campos novos.
- [ ] 0.5 Questões abertas 1 e 2 do proposal respondidas pelo fundador ou mantidas na premissa, por
      escrito.
- **Validação:** resultados registrados no `proposal.md`/`design.md`; `./mvnw clean test`

## 1. Marcador (backend)

- [ ] 1.1 Migration Flyway aditiva: `revisao_pendente boolean not null default false` em
      `tb_treino_planejado`. Sem `DROP`, sem backfill.
- [ ] 1.2 Campo em `TreinoPlanejado`.
- **Validação:** `./mvnw clean test` (migrations aplicam no banco de teste)

## 2. Ligar e desligar (backend)

- [ ] 2.1 Testes (vermelho) em `TreinoPlanejadoServiceImplTest`: liga em cada caminho de 0.2 com plano
      reaberto; não liga em `APROVADO` (`N7d`) nem em plano nunca aprovado.
- [ ] 2.2 Implementar a marcação (design `D2`).
- [ ] 2.3 Teste (vermelho) em `PlanoReviewServiceImplTest`: aprovação limpa o marcador nos dois
      caminhos (`N7b`).
- [ ] 2.4 Implementar a limpeza em lote (design `D3`).
- **Validação:** `./mvnw clean test`

## 3. Predicado por treino e plano do atleta (backend)

- [ ] 3.1 Estender `TreinoPlanejadoVisibilidadeAtletaTest` (vermelho): `N6`, `N7`, `N7e`.
- [ ] 3.2 Cláusula `tp.revisaoPendente = false` em `findVisiveisParaAtletaNoPeriodo` (design `D4`).
- [ ] 3.3 Teste (vermelho) em `PlanoServiceImplTest`: `emRevisao`, `diasEmRevisao` e omissão para
      `ATLETA`; `TECNICO` vê tudo.
- [ ] 3.4 Campos no DTO e omissão em `buscarPlanoPorAtleta` (design `D5`).
- [ ] 3.5 IT do ciclo completo: aprovar → reabrir → editar treino de hoje → `N7`, `N7a` → aprovar →
      `N7b`.
- **Validação:** `./mvnw clean verify`

## 4. Selo no plano do atleta (frontend)

- [ ] 4.1 Regenerar o cliente OpenAPI com os campos novos.
- [ ] 4.2 Teste do componente do plano do atleta: selo no plano com `emRevisao`; selo no dia para cada
      data de `diasEmRevisao`.
- [ ] 4.3 Implementar o selo com o texto aprovado (questão aberta 4).
- **Validação:** `npm run lint && npm run build`

## Validação pós-deploy

Depende de autorização específica do fundador. Nenhum gap se encerra com o merge.

- [ ] V1 — Critério `A5` (`N7`, `N7b`) · Ambiente: testes do Railway (`develop`) · Componentes:
      `menthoros-backend` e `menthoros-front`. Com atleta e plano **sintéticos**: aprovar, cadastrar
      prova na semana (reabre), editar o treino de hoje como treinador. Como atleta: plano com selo,
      dia em revisão sem conteúdo, treino do dia vazio. Aprovar: o treino editado aparece.
- [ ] V2 — Métrica · Ambiente: produção · Componente: banco. Depois de 30 dias de uso, contar planos
      com `motivo_reabertura` e treinos que tiveram `revisao_pendente` ligado. Registrar o número, mesmo
      se zero — o ramo nunca foi exercitado.
