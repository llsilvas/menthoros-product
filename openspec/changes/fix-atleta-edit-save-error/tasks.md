# Tasks — fix-atleta-edit-save-error

Repositório afetado: `apps/menthoros-front` (branch `fix/fix-atleta-edit-save-error`, em worktree).
Handoff de origem: HND-erro-edicao-atleta-20261218. **Implementação NÃO autorizada.**

## 1. Falha de salvamento chega ao diálogo

- [ ] 1.1 (CA2, CA5) Confirmar o formato do corpo do 400 de `PUT /api/v1/atletas/{id}` (Open Question 4) e escrever o teste do helper de mensagem: `ApiError` 409 e 400 com `body.message` devolvem a `message`; sem `body.message` devolve o texto padrão; erro que não é `ApiError` mantém sua mensagem. Generalizar o padrão de `seasonPlanError` em vez de duplicá-lo.
- [ ] 1.2 (CA1, CA2, CA5) Teste primeiro, depois ajuste: `useCrud.updateAtleta` relança o erro com a mensagem do helper e não preenche o banner da listagem na falha. Registrar a mensagem exibida quando só o `loadAtletas()` pós-gravação falha (Open Question 5).
- [ ] 1.3 (CA1, CA3, CA4) Teste de componente `AtletasList` + `AtletaDialog` (serviço simulado): 409 → diálogo aberto, valores preservados, mensagem do servidor, sem "Generic Error"; recusa → corrigir → salvar fecha; recusa → cancelar fecha; sucesso fecha e a lista mostra a alteração.
- [ ] 1.4 (CA5) Mesmo teste com resposta 400 com `message`.
- [ ] 1.5 Validação: `npm run lint && npm run build && npm run test:run`.

## 2. Cobertura de fluxo crítico

- [ ] 2.1 Conferir se o E2E de `tests/e2e/atletas/` exercita a edição; se sim, estender com o cenário de recusa (409 simulado na rede). Se não for viável, registrar aqui o adiamento com motivo.
- [ ] 2.2 Conferência manual em `/atletas` com 409 provocado. Validação: `npm run test:e2e` nos specs de atletas.

## 3. Criação de atleta (decisão do fundador, 2026-12-18)

- [ ] 3.1 (CA6) Mesma mudança em `createAtleta` (relançar com a mensagem do helper, sem banner) e teste equivalente à 1.3 em modo de criação: recusa mantém o diálogo e os valores; sucesso fecha e o atleta aparece na lista. Validação: `npm run lint && npm run build && npm run test:run`.

## Estimativa

S (aprox. 0,5–1 dia). Uma mudança de comportamento em `useCrud`, um helper de mensagem e testes.
