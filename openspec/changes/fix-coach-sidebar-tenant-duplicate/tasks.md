# Tasks: fix-coach-sidebar-tenant-duplicate

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. Nada abaixo é executável antes de autorização
explícita do fundador. O gap não fecha no merge.

TDD (teste primeiro). Em `apps/menthoros-front`, no worktree da change:

- **Inner loop:** `npm test -- --run`
- **Gate de entrega:** `npm run lint && npm run build && npm test -- --run`

Branch: `fix/fix-coach-sidebar-tenant-duplicate`. Independente das changes de logout.

---

## 0. Verificar as premissas

- [ ] 0.1 Confirmar as linhas de renderização dos dois nomes (`CoachSidebar.tsx:666` e `:259`) e a
      ordem relativa ao `TenantSwitcher` (`:672`) e ao `LogoutButton` (`:680`). Registrar no
      `design.md`.
- [ ] 0.2 Confirmar a origem dos dois valores: `me.nome` via `Usuario.getNomeCompleto()` e
      `me.assessoria.nome`. Se um dos dois não vier do contrato de `me`, parar e reavaliar.
- [ ] 0.3 Medir quantos usuários `TECNICO` em `develop`/produção têm nome completo idêntico ao da
      assessoria, com a normalização escolhida em `Q2`. Registrar o número e a data.

## 1. RED

- [ ] 1.1 Teste: nomes iguais → string aparece uma vez (`A1`).
- [ ] 1.2 Teste: nomes diferentes → assessoria continua visível (`A2`).
- [ ] 1.3 Teste: igualdade normalizada (caixa/espaço/acento) conforme `Q2` (`A1b`).
- [ ] 1.4 Teste: multi-tenant mantém o seletor funcional (`A3`, `N4`).

## 2. GREEN

- [ ] 2.1 Implementar a condição de supressão conforme `Q1` decidida no DoR.
- [ ] 2.2 Preservar o `TenantSwitcher` e sua função de troca.
- [ ] 2.3 Não alterar `LogoutButton` (`A4`).

## 3. Cenários negativos

- [ ] 3.1 `N1` nome da assessoria ausente.
- [ ] 3.2 `N2` nome do usuário ausente.
- [ ] 3.3 `N5` sidebar colapsada.
- [ ] 3.4 `N6` nome muito longo, sem overflow novo.

## 4. Fechamento

- [ ] 4.1 `npm run lint && npm run build && npm test -- --run` verdes, incluindo
      `CoachSidebar.test.tsx` e `CoachSidebar.responsive.test.tsx`.
- [ ] 4.2 Apresentar ao fundador; **não** mergear, **não** fazer deploy, **não** fechar GAP-187.
- [ ] 4.3 Se `Q1` mudar depois do merge, o ponto de decisão deve estar isolado — trocá-lo não pode
      exigir reescrever critério de aceite.
