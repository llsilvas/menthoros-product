## 1. Frontend (`apps/menthoros-front`, branch `feat/add-pwa-update-notice`)

- [x] 1.1 Teste primeiro (`src/pwa/atualizacao.test.ts`): `onNeedRefresh` marca "versão nova"; `aplicarAtualizacao()` chama `updateSW(true)` uma vez; `onRegisteredSW` com `registration` agenda `registration.update()` a cada 60 min (fake timers) e, sem `registration`, não cria intervalo (mock de `virtual:pwa-register`)
  - verify: `npx vitest run src/pwa` vermelho antes da 1.2, verde depois
- [x] 1.2 Implementar `src/pwa/atualizacao.ts` (store de módulo + `useSyncExternalStore`) e trocar o `registerSW({ immediate: true })` de `src/main.tsx` por ele, ainda só em `PROD`; sem mudar `registerType: 'prompt'` nem o Workbox
  - verify: testes da 1.1 verdes
- [x] 1.3 Teste primeiro (`AvisoNovaVersao.test.tsx`, router real): com versão nova, o aviso "Nova versão disponível" aparece em rota autenticada e não aparece no login nem com a sessão em verificação; "Atualizar" chama `aplicarAtualizacao`; "Agora não" fecha e o aviso só volta com novo `onNeedRefresh` *(regra superada pela seção 2: ver "Quando o aviso reaparece" em `design.md`)*
  - verify: vermelho antes da 1.4, verde depois
- [x] 1.4 Componente `AvisoNovaVersao` (Snackbar MUI no topo, centralizado, tokens do tema) montado no `ProtectedRoute` junto do `Outlet`
  - verify: testes da 1.3 verdes; `ProtectedRoute` segue passando nos testes existentes
- [x] 1.5 Atualizar os comentários obsoletos de `src/main.tsx` ("Sem `onNeedRefresh` de propósito") e `vite.config.ts` ("próximo cold start")
  - verify: leitura do diff
- [x] 1.6 Validação: `npm run lint && npm run build && npm run test:run`; `npx playwright test tests/e2e/pwa/service-worker.spec.ts` verde
  - verify: saída dos quatro comandos

> As tasks 1.7–1.10 da rodada `f96bca0f` (correção por `onNeedReload`) foram reprovadas no segundo
> DoR e substituídas pelas seções 2 a 7. O texto delas está no histórico do git.

Ordem de execução: a do arquivo. O E2E nasce vermelho na seção 3 e fica verde na seção 6.

## 2. Identidade de build

- [x] 2.1 `document.documentElement.dataset.build = import.meta.env.VITE_BUILD_ID ?? 'local'` como primeira linha executável de `src/main.tsx` (antes do desvio de deep link e do render), com o tipo em `vite-env.d.ts`
  - verify, separando as três identidades (`design.md`, "Identidade de build"):
    - **service worker:** `npm run build` duas vezes sem `VITE_BUILD_ID` gera `dist/sw.js` idêntico (mesmo hash de arquivo) — rebuild do mesmo código não vira versão nova; com `VITE_BUILD_ID=B`, o `sw.js` muda
    - **declarada pelo bundle:** no build com `VITE_BUILD_ID=B`, o `index-*.js` contém o valor `B` atribuído a `dataset.build`, e os nomes de `index-*.js` e `CoachInboxPage-*.js` diferem dos do build sem a variável
    - **efetivamente executada:** servir o build com `npm run preview` e ler `document.documentElement.dataset.build` no navegador: `local` sem a variável, `B` com ela. Só esta leitura comprova a versão carregada; a mudança do hash do `sw.js` não comprova
    - resultado (2026-12-08): `sw.js` idêntico nos dois builds sem a variável e diferente com `VITE_BUILD_ID=B`; `index-D4I8QwUj.js` → `index-Bi68DrdW.js` e `CoachInboxPage-CV587S5G.js` → `CoachInboxPage-EGWYldcY.js`; bundles com `dataset.build="local"` e `"B"`; lido na aba em execução: `local` e `B`. A leitura na aba usou um servidor estático próprio sobre o `dist`, no lugar do `npm run preview`

## 3. Harness e E2E vermelho (`tests/e2e/pwa/atualizacao.spec.ts`)

Mecanismo em `design.md`, "Harness do E2E". Vem antes da seção 4 para o E2E nascer vermelho contra o módulo atual.

- [x] 3.1 Segunda build: `VITE_BUILD_ID: 'A'` no `env` do `webServer` de `playwright.config.ts`; comando passa a `npm run build && VITE_BUILD_ID=B npx vite build --outDir dist-e2e-b && npm run preview …`; `dist-e2e-b` no `.gitignore` e no `globalIgnores` de `eslint.config.js` (que hoje ignora só `dist`; sem isso o `npm run lint` varre o bundle minificado)
  - verify: depois de `npx playwright test tests/e2e/pwa/service-worker.spec.ts`, `dist/index.html` e `dist-e2e-b/index.html` apontam para `index-*.js` de hashes diferentes, e os `CoachInboxPage-*.js` também diferem; anotar o tempo a mais do segundo build
  - resultado (2026-12-08): `dist/index.html` → `index-DlsB4VIo.js`, `dist-e2e-b/index.html` → `index-CtKfJ9LC.js`; `CoachInboxPage-BJLq_kAI.js` e `CoachInboxPage-Onnbe3XV.js`. Segundo build: 4,6 s de relógio, medido isolado (`vite build`, sem o `tsc -b`)
- [x] 3.2 Fixtures: `autenticarComPkce` e `semSessaoNoProvedor` devolvem para o `redirect_uri` da requisição (padrão: a constante atual)
  - verify: `npx playwright test tests/e2e/auth tests/e2e/pwa/service-worker.spec.ts` verde, sem alteração nesses specs
  - resultado (2026-12-08): 19 passaram. Só o `/auth` mudou; o `/logout` da fixture continua devolvendo para a constante, porque nenhum cenário desta change faz logout na 5176
- [x] 3.3 Servidor de duas builds (`tests/fixtures/servidorDuasBuilds.ts`): HTTP estático em `localhost:5176`, build servida trocável em memória, 404 para `/assets/` inexistente, `index.html` como fallback, `Cache-Control: no-cache`. Spec em modo serial
  - verify: teste de fumaça com **duas abas** no mesmo contexto, autenticadas (`TECNICO`) na build A da 5176, com as rotas do IdP e da API registradas por `page.route` **em cada aba** (contadores por aba; `context.route` somaria as duas e não é usado), cada uma recarregada até o service worker controlar: as duas leem `data-build="A"`, seguem autenticadas depois do reload e recebem resposta mockada de `/api`. "Autenticada" e "sessão ativa", em todo o E2E desta change, querem dizer três coisas observáveis: a aba está na mesma rota autenticada de antes, um dado mockado da API está visível na tela (o nome de um atleta do roster) e o contador de pedidos **interativos** ao `/auth` do IdP é zero. O token vive em memória, então todo reload refaz o login silencioso (`prompt=none`); isso é o esperado, não perda de sessão. A interceptação por `page.route` com o service worker no controle já foi medida em sonda (`design.md`, "Evidências"); este teste a repete no harness definitivo. O comentário de `tests/e2e/pwa/service-worker.spec.ts` que afirma que o `page.route` do IdP não intercepta a troca de code com o service worker controlando contradiz a sonda: conferir nesta task e corrigir o comentário se a medição se repetir
  - resultado (2026-12-08): fumaça verde (`harness: duas abas autenticadas sob o service worker…`): as duas abas leem `data-build="A"`, sessão ativa depois do reload e duas buscas do roster por aba (uma por carga), atendidas pelo `page.route` com o service worker no controle. A medição se repetiu; o comentário de `service-worker.spec.ts` foi corrigido
- [x] 3.4 Cenários que reproduzem os defeitos, escritos contra o módulo atual:
  - duas abas controladas em `/#/coach/athletes`: aba recarregada sem deploy não mostra aviso; deploy B; B preenche um campo e clica "Agora não"; A clica "Atualizar" → A em `data-build="B"`; B **não navegou** (marca em `window` preservada), campo intacto, `data-build="A"`, aviso visível; "Atualizar" em B → `B`
  - primeira visita (aba autenticada que nunca recarregou, sem controller — `navigator.serviceWorker.controller === null` é afirmado como pré-condição, para uma corrida entre o login silencioso e a ativação falhar na preparação e não na asserção): nenhum aviso da instalação à ativação; deploy B → aviso; "Atualizar" → `data-build="B"`, sessão ativa (mesma rota autenticada, atleta mockado visível, nenhum pedido interativo ao IdP)
  - verify: os dois cenários chegam às asserções e falham nelas — "B não navegou" no primeiro, "`data-build` é `B`" no segundo. Guardar a saída. Falha na preparação (autenticação, servidor, leitura de `data-build`) não conta
  - resultado (2026-12-08): o primeiro falha em "a aba B não navegou" (marca perdida), como previsto. O segundo falha **um passo antes do previsto**: depois do deploy o aviso não aparece (`expect(aviso).toBeVisible()`), então o teste não chega ao clique. Causa conferida: o `workbox-window` só trata como externo o worker que chega mais de 60 s depois do registro (`REGISTRATION_TIMEOUT_DURATION`); antes disso a aba sem controller recebe `installed` sem `isExternal` e o `register.js` chama `onOfflineReady`, não `onNeedRefresh`. Numa rodada temporária com a aba parada 61 s antes do deploy (espera não commitada), o aviso aparece e o teste falha na asserção prevista: `data-build` continua `A` depois de "Atualizar". As duas falhas são do defeito D2, não da preparação: autenticação, pré-condição `controller === null` e "nenhum aviso da instalação à ativação" passaram nas duas rodadas. O cenário commitado fica sem a espera de 61 s. Em modo serial a falha do primeiro impede o segundo de rodar; cada um foi executado sozinho com `-g`. Suíte inteira nesta seção: 203 passaram, 1 falhou (duas abas), 1 não rodou (primeira visita)
## 4. Ciclo de vida do service worker e da aba (`src/pwa/atualizacao.ts`)

- [x] 4.1 Teste primeiro (`src/pwa/atualizacao.test.ts`, reescrito sobre `ServiceWorker`/`ServiceWorkerRegistration` falsos baseados em `EventTarget`, com `navigator.serviceWorker.register` mockado, fake timers e `Date.now` controlado). Um caso por linha:
  - registra `sw.js` uma vez, com escopo de `BASE_URL`; `register` rejeitado não vira rejeição solta e não cria intervalo de checagem
  - `serviceWorker` ausente em `navigator`: não registra, não cria intervalo, não lança
  - primeira instalação, de `installing` a `activated`: nunca marca versão nova nem mostra aviso
  - `installed` com `active` presente marca versão nova e torna o aviso visível
  - registro com `registration.waiting` já presente marca versão nova; com `registration.installing`, passa a observá-lo
  - registro só com `registration.active` (sem `waiting` nem `installing`): sem aviso, com ou sem controller
  - "Agora não" esconde; novo worker em espera reexibe; `activated` do `pendente` sem pedido desta aba reexibe e não chama `reload`
  - "Atualizar" com `pendente` em `installed`: um `postMessage({ type: 'SKIP_WAITING' })`, nenhum `reload` até `activated`, um `reload` em `activated`
  - "Atualizar" com `pendente` em `activating`: nenhum `postMessage`, um `reload` em `activated`
  - "Atualizar" com `pendente` em `activated`: `reload` direto, sem `postMessage`; segundo clique não causa segundo `reload`
  - "Atualizar" com `pendente` em `redundant` e sucessor instalando: nenhum `reload`; quando o sucessor chega a `installed`, recebe `SKIP_WAITING`; `reload` no `activated` dele
  - "Atualizar" com `pendente` em `redundant` e `registration.waiting` ainda apontando para ele mesmo, sem `installing`: não é sucessor — nenhum `postMessage`, nenhum `reload`, aviso some
  - "Atualizar" com `pendente` em `redundant` e sem sucessor: nenhum `reload`, aviso some
  - segundo clique durante `aplicando` é ignorado; `statechange` repetido não causa segundo `reload`; o mesmo worker anunciado duas vezes recebe um listener só
  - regra única de reload (PWA-D24), em tabela: para cada combinação de {intenção válida, intenção vencida, sem intenção} × {`activated` de versão nova, sem ativação}, só "intenção válida + `activated`" chama `reload`, e uma vez só
  - worker mais novo chega durante `aplicando`: recebe `SKIP_WAITING`; o `reload` acontece no primeiro `activated` de um worker de versão nova dentro do prazo, seja o anterior (que já ativava) ou o sucessor; se o anterior vira `redundant` e o sucessor não ativa, falha em 15 s e um novo clique tenta de novo
  - anterior ativa depois de substituído como `pendente`, **sem** clique: nenhum `reload`, aviso visível
  - prazo, nas duas ordens: (a) timer dispara, depois chega `activated` → sem `reload`; (b) `activated` chega com o relógio além do prazo e o timer ainda não disparou → sem `reload`. Nos dois, novo clique recarrega
  - timer de um clique vencido não derruba um clique posterior: clique 1 vence e falha, clique 2 começa; o timer do clique 1, se ainda disparar, não marca falha; e nenhum timer marca falha depois que `recarregar()` foi chamado
  - `registration.update()` a cada 60 min; falha de rede não vira rejeição solta
  - verify: `npx vitest run src/pwa/atualizacao.test.ts` vermelho antes da 4.2
  - resultado (2026-12-08): 31 falhas contra o módulo antigo. Cada linha acima tem pelo menos um caso; o registro só com `active` é testado em `activated` e em `activating` (o "com ou sem controller" não é um caso à parte, porque o módulo não lê `controller`), e há um caso a mais para o sucessor que já está em espera no clique
- [x] 4.2 Reimplementar `src/pwa/atualizacao.ts` conforme `design.md` ("Ciclo de vida do service worker" e "Ciclo de vida da aba"): registro nativo, classificação em `installed`, reconciliação no registro, estado `pendente`/`visivel`/`aplicando`/`prazo`/`falhou`, função única `recarregar()` com guarda. Remover o import de `virtual:pwa-register`. `src/main.tsx` continua chamando `registrarServiceWorker()` só em `PROD`
  - verify: testes da 4.1 verdes; `rg "virtual:pwa-register" src` sem resultado
  - resultado (2026-12-08): 37 testes verdes; nenhuma ocorrência de `virtual:pwa-register` em `src`. A referência de tipos `vite-plugin-pwa/client` em `src/vite-env.d.ts` ficou, sem uso
- [x] 4.3 Teste primeiro (`src/pwa/AvisoNovaVersao.test.tsx`): título "Nova versão disponível", mensagem "Salve o que estiver fazendo. A atualização recarregará esta página." e ações na ordem "Agora não", "Atualizar"; `role="status"`; durante `aplicando` os botões ficam desabilitados; em falha mostra "Não foi possível atualizar. Tente de novo." com os dois botões; continua não montado no login, na rota do callback OIDC (raiz com `?code=`) e com a sessão em verificação — neste último caso o `ProtectedRoute` também não monta as rotas filhas, então nenhum controle de reload existe na tela (critério 11a); dispensado, reaparece quando o store volta a marcar visível; os dois botões recebem foco por Tab e o aviso não toma o foco ao aparecer; com um `Dialog` do MUI aberto na mesma árvore, Tab não leva o foco para fora do diálogo, e fechado o diálogo os dois botões voltam a receber foco
  - verify: vermelho antes da 4.4
  - resultado (2026-12-08): 8 de 10 falharam contra o componente antigo (os dois de ausência já passavam). O store é falso neste arquivo: as transições do service worker ficam na 4.1. O caso do foco preso ao `Dialog` do MUI rodou em jsdom
- [x] 4.4 Ajustar `AvisoNovaVersao` aos estados e textos novos
  - verify: testes da 4.3 verdes; testes existentes do `ProtectedRoute` verdes
  - resultado (2026-12-08): 10 verdes, e os do `ProtectedRoute` também. Durante `aplicando` os botões desabilitados saem da ordem de Tab; em falha o título continua "Nova versão disponível" e só a mensagem muda
- [x] 4.5 Atualizar os comentários de `src/main.tsx` e `vite.config.ts` que descrevem o registro
  - verify: leitura do diff; a guarda `import.meta.env.PROD` em volta de `registrarServiceWorker()` em `src/main.tsx` continua lá (critério 15)
  - resultado (2026-12-08): comentários atualizados; a guarda `PROD` continua. Gate da seção: lint, build e 3245 testes unitários verdes. `npx playwright test` inteiro: 205 passaram, inclusive os dois cenários da 3.4, que ficaram verdes já nesta seção (frontend `e8e33af`)

## 5. Recuperação (`src/pages/error/ErrorPage.tsx`)

Independente da seção 4.

- [x] 5.1 Teste primeiro (`ErrorPage.test.tsx`): em erro de render aparecem "Recarregar a página" e o texto "o que você já salvou continua salvo", e o clique chama `window.location.reload` uma vez; o botão não aparece com `kind="not-found"` nem com erro 404 de rota (`isRouteErrorResponse`); "Voltar ao inbox" continua em todos os casos; nenhum `reload` é chamado sem clique (render e re-render não recarregam); o arquivo não importa nada de `src/pwa`
  - verify: vermelho antes da 5.2

  - resultado (2026-12-08): o caso do erro de render falhou contra a tela antiga (texto e botão ausentes). Os casos de ausência (catch-all, sem import de `src/pwa`) já passavam, como é da natureza deles. O caso do 404 de rota foi reescrito antes de ficar verde: a primeira versão usava um `loader`, que não roda no jsdom; a versão final lança no render o mesmo `ErrorResponse` que um loader produz (`UNSAFE_ErrorResponseImpl`), e só foi executada já com a 5.2 aplicada
- [x] 5.2 Botão e texto novos, sob a condição `!rotaInexistente` que o componente já calcula
  - verify: testes da 5.1 verdes

  - resultado (2026-12-08): 6 testes verdes em `ErrorPage.test.tsx` (frontend `f9cd1d8`). Gate: lint, build e 3249 testes unitários verdes; `npx playwright test` inteiro: 205 passaram

## 6. E2E verde

Depende das seções 4 e 5.

- [x] 6.1 Cenários restantes:
  - callback OIDC: a resposta de token da aba B fica retida enquanto A atualiza; enquanto retida, B não mostra o aviso nem "Recarregar a página" e a URL de B não muda; liberada, B termina autenticada, com a marca em `window` preservada desde antes de A atualizar. A asserção de ausência dos dois controles é a guarda executável do critério 11a: quebra se a tela de erro ou o aviso passarem a montar na rota do callback
  - chunk e recuperação: aba B (`TECNICO`) em `/#/coach/athletes`, versão antiga; depois de A atualizar, B navega para a Caixa de entrada → o `CoachInboxPage-*.js` antigo responde 404 → tela de erro com "Recarregar a página" → clique → `data-build="B"` e a Caixa de entrada abre
  - verify: o spec inteiro passa, inclusive os dois cenários da 3.4, agora verdes

  - resultado (2026-12-08): `atualizacao.spec.ts` com 5 cenários verdes (frontend `34a033d`). O harness ganhou um mock do dashboard: a Caixa de entrada lê `roster.items` e quebrava com o `[]` genérico depois do reload, por causa do mock e não do app
- [x] 6.2 Suíte inteira em paralelo sem vazamento: `npx playwright test` verde três vezes seguidas
  - verify: saída das três execuções

  - resultado parcial (2026-12-08, antes da investigação), task mantida aberta para decisão do fundador: oito execuções verdes seguidas (207 testes), mas no total de 18 execuções válidas 5 tiveram uma falha cada, por timeout de 10 s, sempre num spec anterior a esta change e diferente a cada vez. Controle sem o spec de atualização: 10 de 10 verdes. Numa falha com horário medido, o teste terminou 6 s antes de o spec de atualização começar; o mecanismo de uma eventual interferência não foi encontrado. Registro em `menthoros-brain/.../30-evidencias-piloto-add-pwa-update-notice/e2e-secao6-execucoes.txt`

  - resultado (2026-12-08, depois da investigação pedida pelo fundador): oito execuções verdes seguidas da suíte inteira (207 testes), frontend `34a033d`. A instabilidade observada é anterior à change: no commit base de `develop` (`0e57401`), 2 de 11 execuções falharam com o mesmo padrão (timeout de 10 s num spec diferente a cada vez). Na branch: suíte inteira 19 verdes em 27; sem o spec de atualização, 20 em 22. Nenhuma falha ocorreu no spec de atualização, e as falhas da suíte inteira começam antes de ele rodar. Não ficou demonstrado que a change aumente a taxa. Fora do escopo desta change: estabilizar os specs antigos

## 7. Validação final

- [x] 7.1 `npm run lint && npm run build && npm run test:run && npx playwright test` no commit final, árvore limpa
  - verify: saída dos quatro comandos e `git status --short` vazio

  - resultado (2026-12-08): no frontend `34a033d`, os quatro comandos saíram com código 0 na primeira tentativa: lint limpo, build ok, 321 arquivos e 3249 testes unitários, 207 E2E. `git status --short` vazio
  - revalidação (2026-12-08, depois das correções do quality gate): no frontend `b5f9c46`, os quatro comandos saíram com código 0 na primeira tentativa: lint limpo, build ok, 321 arquivos e 3250 testes unitários, 207 E2E. `git status --short` vazio. Correções aplicadas por decisão do fundador: mensagem "Atualizando…" durante a aplicação e guarda contra segunda chamada de `registrarServiceWorker()`. O terceiro achado (checagem de 60 min só por `setInterval`) ficou registrado como limitação aceita em `design.md`, seção "Riscos"

## Validação pós-deploy

**Estado:** VALIDATION_PENDING — engenharia concluída: PR front #245 mergeado em `develop` em 2026-12-08 (merge `dc81c26`). Prazo das validações: 2026-12-22.

Responsável: fundador (PWA-D17). Prazo: o primeiro deploy de front subsequente ao merge desta change, no máximo 14 dias corridos após o merge. Sem deploy nesse período, registrar o impedimento e pedir reavaliação do prazo; não fazer deploy em produção só para cumprir o prazo. Os itens ficam pendentes até haver evidência.

- [ ] 8.1 Em `app-develop.menthoros.com` (componente: front, service worker), com duas abas autenticadas abertas desde antes do deploy de uma mudança de front **posterior** a esta, sem recarregá-las (o deploy é descoberto pela checagem de 60 minutos ou ao abrir uma terceira aba na mesma origem): o aviso aparece nas duas; "Atualizar" na primeira carrega o bundle novo com a sessão ativa — o hash é lido **na aba**, no console, antes e depois do clique, com `[...document.scripts].map(s => s.src).filter(s => s.includes('/assets/index-'))`, e os dois valores vão para o registro da validação; a segunda não recarrega sozinha e mostra o aviso; "Atualizar" na segunda carrega o bundle novo
- [ ] 8.2 No mesmo ambiente, em iPhone (Safari e PWA instalado): o aviso aparece e "Atualizar" carrega o bundle novo com a sessão ativa. Sem console no aparelho, a evidência é o mesmo comando rodado pelo Web Inspector do Safari no Mac ou, na falta dele, a mudança visível trazida por esse deploy. Se falhar: abrir change de correção; reverter só em caso de reload sem clique ou perda de dados
