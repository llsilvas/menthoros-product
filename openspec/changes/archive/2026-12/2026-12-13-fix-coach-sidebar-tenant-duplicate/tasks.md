# Tasks: fix-coach-sidebar-tenant-duplicate

`IMPLEMENTATION_AUTHORIZATION = GRANTED` (fundador, 2026-12-12): Q1 = (c), rótulos sempre; Q2 =
normalizada, registrada e sem uso nesta change. O gap não fecha no merge.

TDD (teste primeiro). Em `.worktrees/front-fix-coach-sidebar-tenant-duplicate`, branch
`fix/fix-coach-sidebar-tenant-duplicate`. Componente: `src/features/coach/layout/CoachSidebar.tsx`.

- **Inner loop:** `npx vitest run src/features/coach/layout`
- **Gate de entrega:** `npm run lint && npm run build && npm run test:run`

---

## 0. Verificar as premissas

- [x] 0.1 Linhas confirmadas em `develop` (2026-12-12): coach `:666`, assessoria `:259` (com "N atletas"
      em `:261-267`), `TenantSwitcher` `:672`, `LogoutButton` `:680`. O arquivo mudou de
      `components/` para `layout/`.
- [x] 0.2 Origem dos valores: `coach.name` ← `me.nome` (`Usuario.getNomeCompleto()`); `currentTenant.name`
      ← `me.assessoria.nome` (`useCurrentUser.ts`). Os dois vêm do contrato de `me`.
- [x] 0.3 Medição de 2026-12-11 no proposal (1 de 4 `TECNICO` com nomes iguais). Com D1 o número não muda
      o comportamento, e a sessão não consulta produção; não remedir.

## 1. RED (`CoachSidebar.test.tsx`)

- [x] 1.1 Nomes diferentes, expandida: `within` do bloco do coach, "Treinador" e o nome; `within` do
      gatilho do seletor, "Assessoria" e o nome da assessoria (A1, A2).
- [x] 1.2 Nomes iguais: o nome aparece duas vezes, uma sob cada rótulo (A1).
- [x] 1.3 Nome vazio: "—" sob o rótulo correspondente, para a assessoria (N1) e para o coach (N2).
- [x] 1.4 Colapsada: nenhum rótulo renderizado (N5).
- [x] 1.5 Seletor com opções por props (A3, N4): abre, escolher o outro tenant chama `onTenantSwitch`
      com o id, e rerender com o novo `currentTenant` mostra o nome sob "Assessoria". Sair continua por
      último (A4).
      verify: 1.1–1.3 e a parte de rótulo da 1.5 falham no código atual; a 1.4 e a troca por props já
      passam e protegem regressão.

## 2. GREEN

- [x] 2.1 Rótulo "Treinador" acima do nome do coach e "Assessoria" acima do nome no gatilho do
      `TenantSwitcher`, só no modo expandido, na fonte da contagem de atletas (`0.6875rem`, `surface[500]`).
- [x] 2.2 Nome vazio vira "—", tudo dentro da `CoachSidebar` (o `useCurrentUser` não muda: também atende
      a `AthleteHomePage`). `TenantSwitcher` e `LogoutButton` sem outra mudança (A3, A4).
      verify: 1.1–1.5 verdes; `CoachSidebar.responsive.test.tsx` verde (N5).

## 2b. E2E

- [x] 2.3 Cenário novo em `tests/e2e/coach/` (A6, N6): viewport 1280×600, sidebar expandida, `/users/me`
      mockado com nome do coach e da assessoria de 60 caracteres. Asserções: "Treinador" e "Assessoria"
      visíveis; o topo do rodapé fica abaixo do último item de navegação (bounding boxes sem
      sobreposição); cada nome numa linha só (altura de uma linha) e contido na largura da sidebar
      (`scrollWidth > clientWidth` com `text-overflow: ellipsis`), preservando `noWrap`/`minWidth: 0`.

## 3. Fechamento

- [x] 3.1 `npm run lint && npm run build && npm run test:run` verdes.
      feito (2026-12-12): lint ok, build ok, 3278/3278 unitários; E2E 210/210 (uma falha intermitente numa
      rodada, fora deste spec; o spec novo passou 5/5 com `--repeat-each`).
- [x] 3.2 `/qa` sem Critical.
      feito (2026-12-12): frontend-reviewer e Codex apontaram, cada um por conta própria, o contraste
      do rótulo (`surface[500]`, 3,6:1) — trocado por `surface[400]` (7:1). Frontend-reviewer: rótulo
      não ligado ao nome para leitor de tela — cada nome agora fica em `role="group"` com
      `aria-labelledby`, com teste. Não feito: E2E comparar com rolagem interna do `nav` (6 itens a
      600 px não rolam; vira ajuste se a navegação crescer).
- [x] 3.3 Apresentar ao fundador; **não** mergear, **não** fechar GAP-187. Se Q1 mudar depois, a mudança
      fica restrita ao rodapé, e a D2 já diz qual comparação usar.
      - 2026-12-12: apresentado; fundador autorizou push e PR para `develop`.

## Validação pós-deploy

**Estado:** GAP_CLOSURE_PROPOSED (FD-10 no G5, 2026-12-13) — PR #248 mergeado em `develop` (`ecf3c6f`) em 2026-12-13; V1 aprovada em 2026-12-13.

- [x] V1 Em `develop`, logado como coach: o rodapé mostra "Treinador" e "Assessoria" com os nomes
      corretos, e a sidebar colapsada fica sem rótulo. Registrar data e bundle. Só então avaliar fechar
      o GAP-187.
  - critério: A1/A2 e N5 · ambiente: testes (`develop`) · componente: front
  - SHA ou versão: merge `ecf3c6f` em `develop` · data: 2026-12-13
  - resultado: aprovado · evidência: confirmação do fundador no chat ("funcionando em develop", ratificada para este item)
  - responsável: fundador · limitações: bundle servido não registrado; observado pelo fundador, não pelo agente
