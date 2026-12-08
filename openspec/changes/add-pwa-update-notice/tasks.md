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

> As tasks 1.7–1.10 da rodada `f96bca0f` (correção por `onNeedReload`) foram reprovadas no segundo
> DoR e substituídas pelas seções 2 a 5. O texto delas está no histórico do git.

## 2. Ciclo de vida do service worker e da aba (`src/pwa/atualizacao.ts`)

Depende da seção 1 (reaproveita o store e o componente). Ordem: 2.1 → 2.2 → 2.3 → 2.4.

- [ ] 2.1 Teste primeiro (`src/pwa/atualizacao.test.ts`, reescrito sobre `ServiceWorker`/`ServiceWorkerRegistration` falsos baseados em `EventTarget`, com `navigator.serviceWorker.register` mockado e fake timers). Um caso por linha:
  - registra `sw.js` uma vez, com escopo de `BASE_URL`; `register` rejeitado não vira rejeição solta
  - primeira instalação (`installed` sem `registration.active`) não marca versão nova
  - `installed` com `active` presente marca versão nova e torna o aviso visível
  - registro com `registration.waiting` já presente marca versão nova; com `registration.installing`, passa a observá-lo
  - "Agora não" esconde; novo worker em espera reexibe; `activated` sem pedido desta aba reexibe e não chama `reload`
  - "Atualizar" com `pendente` em `installed`: um `postMessage({ type: 'SKIP_WAITING' })`, nenhum `reload` até `activated`, um `reload` em `activated`
  - "Atualizar" com `pendente` em `activating`: nenhum `postMessage`, um `reload` em `activated`
  - "Atualizar" com `pendente` em `activated` ou `redundant`: `reload` direto, sem `postMessage`
  - segundo clique durante `aplicando` é ignorado; `statechange` repetido não causa segundo `reload`; o mesmo worker anunciado duas vezes recebe um listener só
  - worker mais novo chega durante `aplicando`: o `reload` acontece quando o primeiro ativa
  - 15 s sem `activated`: estado de falha, sem `reload`; `activated` depois disso não recarrega; novo clique volta a tentar
  - `registration.update()` a cada 60 min; falha de rede não vira rejeição solta
  - verify: `npx vitest run src/pwa/atualizacao.test.ts` vermelho antes da 2.2
- [ ] 2.2 Reimplementar `src/pwa/atualizacao.ts` conforme `design.md` ("Ciclo de vida do service worker" e "Ciclo de vida da aba"): registro nativo, observação por `updatefound`/`statechange`, estado `pendente`/`visivel`/`aplicando`/`falhou`, prazo de 15 s. Remover o import de `virtual:pwa-register`. `src/main.tsx` continua chamando `registrarServiceWorker()` só em `PROD`
  - verify: testes da 2.1 verdes; `rg "virtual:pwa-register" src` sem resultado
- [ ] 2.3 Teste primeiro (`src/pwa/AvisoNovaVersao.test.tsx`): texto "Nova versão disponível. Atualizar recarrega a página."; `role="status"`; durante `aplicando` os botões ficam desabilitados; em falha mostra "Não foi possível atualizar. Tente de novo." com os dois botões; continua não montado no login e com a sessão em verificação; os dois botões recebem foco por Tab e o aviso não toma o foco ao aparecer
  - verify: vermelho antes da 2.4
- [ ] 2.4 Ajustar `AvisoNovaVersao` aos estados e textos novos
  - verify: testes da 2.3 verdes; testes existentes do `ProtectedRoute` verdes
- [ ] 2.5 Identidade de build: `document.documentElement.dataset.build = import.meta.env.VITE_BUILD_ID ?? 'local'` em `src/main.tsx`, com o tipo em `vite-env.d.ts`
  - verify: `npm run build` duas vezes sem `VITE_BUILD_ID` gera o mesmo `dist/sw.js` (comparar hash); com `VITE_BUILD_ID=B` o `sw.js` e o `index-*.js` mudam
- [ ] 2.6 Atualizar os comentários de `src/main.tsx` e `vite.config.ts` que descrevem o registro
  - verify: leitura do diff

## 3. Recuperação (`src/pages/error/ErrorPage.tsx`)

Independente da seção 2.

- [ ] 3.1 Teste primeiro (`ErrorPage.test.tsx`): em erro de render aparece "Recarregar a página" e o clique chama `window.location.reload` uma vez; em `kind="not-found"` o botão não aparece; "Voltar ao inbox" continua nos dois casos; o arquivo não importa nada de `src/pwa`
  - verify: vermelho antes da 3.2
- [ ] 3.2 Botão "Recarregar a página" e texto que sugere recarregar, só para erro de render
  - verify: testes da 3.1 verdes

## 4. E2E de atualização real (`tests/e2e/pwa/atualizacao.spec.ts`)

Depende das seções 2 e 3. Mecanismo em `design.md`, "Harness do E2E".

- [ ] 4.1 Segunda build: `.env.e2e-b` com `VITE_BUILD_ID=B`; comando do `webServer` em `playwright.config.ts` passa a ser `npm run build && npx vite build --mode e2e-b --outDir dist-e2e-b && npm run preview …`; `dist-e2e-b` no `.gitignore`
  - verify: depois de `npx playwright test tests/e2e/pwa/service-worker.spec.ts`, existem `dist` e `dist-e2e-b` com `index-*.js` de hashes diferentes; anotar o tempo a mais do segundo build
- [ ] 4.2 Fixtures: `autenticarComPkce` e `semSessaoNoProvedor` devolvem para o `redirect_uri` da requisição (padrão: a constante atual)
  - verify: `npx playwright test tests/e2e/auth` verde, sem alteração nos specs
- [ ] 4.3 Servidor de duas builds (`tests/fixtures/servidorDuasBuilds.ts`): HTTP estático em `localhost:5176`, build servida trocável em memória, 404 para `/assets/` inexistente, `index.html` como fallback, `Cache-Control: no-cache`. Spec em modo serial. Confirmar que as rotas mockadas (IdP e `/api`) interceptam com o service worker controlando nas duas abas; se não, trocar `page.route` por `context.route` nas chamadas deste spec
  - verify: um teste de fumaça do spec abre a build A na 5176 autenticado e lê `data-build="local"`
- [ ] 4.4 Cenários, cada um provando a versão pela leitura de `data-build` em cada aba:
  - primeira visita (aba sem controller, autenticada): primeira instalação sem aviso; deploy B → aviso; "Atualizar" → `data-build="B"`, sessão ativa
  - duas abas controladas: B preenche um campo e clica "Agora não"; A clica "Atualizar" → A em `B`; B não navegou (marca em `window` preservada), campo intacto, `data-build="local"`, aviso visível; "Atualizar" em B → `B`
  - callback OIDC: a resposta de token da aba B fica retida enquanto A atualiza; liberada, B termina autenticada sem ter navegado de novo
  - chunk e recuperação: aba B na versão antiga, depois de A atualizar, abre a Caixa de entrada (chunk lazy ainda não carregado) → tela de erro com "Recarregar a página" → clique → `data-build="B"` e a Caixa de entrada abre
  - verify: o spec passa; rodado contra o código de `e158992` (sem as seções 2 e 3), os cenários de duas abas e de primeira visita falham
- [ ] 4.5 Suíte inteira em paralelo sem vazamento: `npx playwright test` verde três vezes seguidas
  - verify: saída das três execuções

## 5. Validação final

- [ ] 5.1 `npm run lint && npm run build && npm run test:run && npx playwright test` no commit final, árvore limpa
  - verify: saída dos quatro comandos e `git status --short` vazio

## Validação pós-deploy

Responsável proposto: fundador. Prazo proposto: o primeiro deploy de front em `develop` posterior ao merge desta change.

- [ ] 6.1 Em `app-develop.menthoros.com` (componente: front, service worker), com duas abas autenticadas abertas desde antes do deploy de uma mudança de front **posterior** a esta: o aviso aparece nas duas; "Atualizar" na primeira carrega o bundle novo (hash do `index-*.js` diferente) com a sessão ativa; a segunda não recarrega sozinha e mostra o aviso; "Atualizar" na segunda carrega o bundle novo
- [ ] 6.2 No mesmo ambiente, em iPhone (Safari e PWA instalado): o aviso aparece e "Atualizar" carrega o bundle novo com a sessão ativa
