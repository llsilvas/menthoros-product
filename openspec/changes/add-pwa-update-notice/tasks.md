## 1. Frontend (`apps/menthoros-front`, branch `feat/add-pwa-update-notice`)

- [x] 1.1 Teste primeiro (`src/pwa/atualizacao.test.ts`): `onNeedRefresh` marca "versão nova"; `aplicarAtualizacao()` chama `updateSW(true)` uma vez; `onRegisteredSW` com `registration` agenda `registration.update()` a cada 60 min (fake timers) e, sem `registration`, não cria intervalo (mock de `virtual:pwa-register`)
  - verify: `npx vitest run src/pwa` vermelho antes da 1.2, verde depois
- [x] 1.2 Implementar `src/pwa/atualizacao.ts` (store de módulo + `useSyncExternalStore`) e trocar o `registerSW({ immediate: true })` de `src/main.tsx` por ele, ainda só em `PROD`; sem mudar `registerType: 'prompt'` nem o Workbox
  - verify: testes da 1.1 verdes
- [x] 1.3 Teste primeiro (`AvisoNovaVersao.test.tsx`, router real): com versão nova, o aviso "Nova versão disponível" aparece em rota autenticada e não aparece no login nem com a sessão em verificação; "Atualizar" chama `aplicarAtualizacao`; "Agora não" fecha e o aviso só volta com novo `onNeedRefresh`
  - verify: vermelho antes da 1.4, verde depois
- [x] 1.4 Componente `AvisoNovaVersao` (Snackbar MUI no topo, centralizado, tokens do tema) montado no `ProtectedRoute` junto do `Outlet`
  - verify: testes da 1.3 verdes; `ProtectedRoute` segue passando nos testes existentes
- [x] 1.5 Atualizar os comentários obsoletos de `src/main.tsx` ("Sem `onNeedRefresh` de propósito") e `vite.config.ts` ("próximo cold start")
  - verify: leitura do diff
- [x] 1.6 Validação: `npm run lint && npm run build && npm run test:run`; `npx playwright test tests/e2e/pwa/service-worker.spec.ts` verde
  - verify: saída dos quatro comandos
- [ ] 1.7 Teste primeiro (`src/pwa/atualizacao.test.ts`): `registerSW` recebe `onNeedReload`; sem clique nesta aba, `onNeedReload` não chama `window.location.reload` e marca "versão nova" (mesmo depois de `dispensarAtualizacao`); depois de `aplicarAtualizacao()`, `onNeedReload` recarrega; com o service worker novo já no controle, `aplicarAtualizacao()` recarrega direto sem chamar `updateSW`
  - verify: `npx vitest run src/pwa` vermelho antes da 1.8, verde depois
- [ ] 1.8 Implementar `onNeedReload` em `src/pwa/atualizacao.ts` e o texto "Nova versão disponível. Atualizar recarrega a página." no `AvisoNovaVersao` (ajustando os testes do componente ao texto novo)
  - verify: testes da 1.7 e da 1.3 verdes
- [ ] 1.9 E2E `tests/e2e/pwa/atualizacao.spec.ts` com atualização real do service worker e duas abas autenticadas no mesmo contexto: B digita num campo e clica "Agora não"; A clica "Atualizar"; A recarrega, B mantém o valor digitado e mostra o aviso; "Atualizar" em B recarrega B. O service worker novo fica restrito a este spec (os demais rodam em paralelo no mesmo `preview`)
  - verify: o spec falha no commit `e158992` (B recarrega) e passa depois da 1.8; `npx playwright test` inteiro verde
- [ ] 1.10 Validação final no commit novo: `npm run lint && npm run build && npm run test:run && npx playwright test`
  - verify: saída dos quatro comandos, árvore limpa

## Validação pós-deploy

- [ ] 2.1 Em `app-develop.menthoros.com`, com uma aba autenticada aberta desde antes do deploy de uma mudança de front **posterior** a esta (a aba precisa já ter este código), confirmar que o aviso aparece, que "Atualizar" carrega o bundle novo e que a sessão continua ativa depois do reload; com uma segunda aba aberta, confirmar que ela não recarrega sozinha e mostra o aviso
