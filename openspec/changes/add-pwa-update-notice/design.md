# Design — add-pwa-update-notice

Versões instaladas no front: `vite-plugin-pwa` 1.3.0, `workbox-window` 7.4.1, `workbox-build` 7.4.1,
`@playwright/test` 1.60.0, `react-router` 7.18.5. Tudo o que este documento afirma sobre elas foi
lido no código instalado ou medido na sonda descrita em "Evidências".

## Contexto

As tasks 1.1–1.6 estão implementadas na branch `feat/add-pwa-update-notice` (`9f2aeb0`, `e158992`)
sobre o cliente do plugin (`registerSW` de `virtual:pwa-register`). Dois DoR e uma revisão pré-PR
reprovaram esse desenho. Os defeitos, todos com origem no cliente do plugin:

| # | Defeito | Causa no código instalado |
|---|---|---|
| D1 | Clicar "Atualizar" numa aba recarrega as outras sem clique | `register.js:55-64`: toda aba que recebeu o aviso registra `controlling → onNeedReload ?? location.reload()` |
| D2 | Na aba de primeira visita, "Atualizar" não faz nada | `Workbox.ts:119`: `_isUpdate` é fixado no registro; sem controller fica falso e `register.js:59` filtra por `event.isUpdate`. Além disso a aba sem controller não recebe `controllerchange` |
| D3 | Um segundo deploy com a aba aberta não reacende o aviso | `Workbox.ts` (`_onUpdateFound`): na primeira atualização externa o Workbox remove o próprio listener de `updatefound` |
| D4 | Listeners acumulam | `register.js:55`: cada `waiting`/`installed` externo registra mais um listener de `controlling` |
| D5 | Aba que não recarregou quebra ao abrir um chunk lazy, e o aviso some junto | o `activate` do precache apaga o que não está no manifesto novo; o `errorElement` substitui o `ProtectedRoute`, onde o aviso mora (`App.tsx:99-100`) |

## Decisão central

**O módulo `src/pwa/atualizacao.ts` deixa de usar o cliente do plugin e passa a observar o
`ServiceWorkerRegistration` pela API nativa.** O plugin continua gerando o `sw.js` (`registerType:
'prompt'`, sem `clientsClaim`, com o handler de `SKIP_WAITING` — conferido no `dist/sw.js`); só o
registro e a observação mudam de dono.

O desenho separa três responsabilidades.

### 1. Ciclo de vida do service worker (o que o navegador informa)

Fonte única: o `registration` devolvido por `navigator.serviceWorker.register()`.

- `registration.updatefound` → pegar `registration.installing` e ouvir o `statechange` **desse
  worker**. Um listener por worker (um `WeakSet` impede registrar duas vezes).
- **Classificação, feita uma vez, quando o worker chega a `installed`:** é **versão nova** se
  `registration.active` existe e é outro worker; senão é **primeira instalação**. Só um worker
  classificado como versão nova pode virar `pendente`. Os eventos de um worker de primeira
  instalação (inclusive `activated`) são ignorados: não mexem no aviso.
- **Reconciliação no registro** (o que já tinha acontecido antes de o módulo observar):
  - `registration.waiting` presente com `registration.active` → versão nova em espera;
  - `registration.installing` presente → observar e classificar quando chegar a `installed`;
  - **Limite conhecido — ativação alheia durante o carregamento e a inicialização (PWA-D19,
    ampliado em PWA-D22):** a janela vai do início da carga do documento até este módulo registrar
    o service worker (o `register()` roda depois dos imports de `src/main.tsx`, com um bundle
    principal de cerca de 2,4 MB). Não tem duração fixa: depende de rede e dispositivo. Se a
    ativação pedida por outra aba termina dentro dela, a aba encontra a versão nova já como
    `active`, sem `waiting` nem `installing`, e não tem como saber que o JS que carregou é o
    anterior — `navigator.serviceWorker.controller` mostra o controlador **atual**, não quem
    entregou o documento. Não há reconciliação para esse caso: a aba fica sem aviso até o próximo
    deploy ou reload. Nela continuam valendo as garantias: nenhum reload involuntário, recuperação
    pela seção 3, nenhum ciclo de erro e reload. Ressalva: a seção 3 cobre a falha de um chunk
    lazy. Se o que falta é o próprio bundle principal (documento entregue pelo worker anterior e
    `index-*.js` pedido depois de o precache antigo ser apagado, sem cópia no cache HTTP), o app
    não monta e a `ErrorPage` não aparece; a saída é o reload do navegador, também sem ciclo.
    Comparar o controller guardado com
    `registration.active` cobriria só uma fração da janela e foi descartado.
    O registro que encontra o worker novo ainda em `activating` é este mesmo caso: `active` existe
    (em `activating`), sem `waiting` nem `installing`; o worker não é observado e seu `activated`
    não gera aviso nem reload. Medido na sonda (ver "Evidências"): só durante `activating` o
    `controller` ainda é o worker anterior, já `redundant`, e difere de `active`; em `activated`
    os dois voltam a coincidir. É a fração da janela citada acima.
- **Versão ativada** = um worker classificado como versão nova chega a `activated` — o `pendente`
  ou um anterior que já estava ativando quando foi substituído como `pendente`.
- `redundant` no `pendente` = foi substituído por um worker mais novo, que terá a própria
  classificação. Dentro desse handler `registration.waiting` ainda aponta para o worker velho
  (medido na sonda), então o handler **não** consulta `registration.waiting`; ele só marca que o
  `pendente` não serve mais (ver "Atualizar" abaixo).
- `controllerchange` **não é usado** como gatilho: a aba sem controller não o recebe.
- Checagem periódica: `registration.update()` a cada 60 min (como já está), sem jitter (PWA-D27):
  o custo é uma requisição pequena por aba por hora, e variar o intervalo seria otimização sem
  problema medido.

### 2. Ciclo de vida da aba (o que esta aba decide)

Estado por aba, em memória, no store de módulo que já existe (`useSyncExternalStore`):

| Estado | Significado |
|---|---|
| `pendente` | o worker de versão nova mais recente que esta aba conhece (ou nenhum) |
| `visivel` | o aviso está à mostra |
| `aplicando` | o usuário clicou "Atualizar" **nesta aba** e ainda não recarregou |
| `prazo` | instante absoluto (`Date.now()` do clique + 15 s) até o qual o clique vale. `Date.now()` e não `performance.now()`, que pode não contar o tempo de suspensão do sistema |
| `falhou` | o clique não resultou em ativação dentro do prazo |

**Regra única de reload (PWA-D24).** A aba só recarrega quando coexistem:

1. **intenção local explícita** — `aplicando` verdadeiro e `Date.now() <= prazo`, ou seja, um clique
   em "Atualizar" **nesta aba** ainda válido; e
2. **condição verificável de ativação** — um worker classificado como versão nova está em
   `activated` (observado pelo `statechange`, ou lido em `pendente.state` no momento do clique).

Sem as duas, não há reload. Com as duas, há exatamente um. Quando duas versões se cruzam (uma
anterior ainda ativando, outra mais nova já em espera), vale a mesma regra para qualquer das duas:
o primeiro `activated` de versão nova que encontrar a intenção válida recarrega; os seguintes
encontram a guarda. As regras abaixo são aplicações dela, não regras adicionais.

Todo reload passa por uma única função `recarregar()`, com a guarda `recarregando`: a segunda
chamada não faz nada. Ela só é chamada nos pontos marcados **[reload]** abaixo, todos atrás de um
clique desta aba.

Regras:

- Worker classificado como versão nova → vira `pendente`, `visivel = true`, `falhou = false`.
  Se a aba está `aplicando` e dentro do `prazo`, ele recebe `SKIP_WAITING` na hora (a intenção do
  clique passa para a versão mais nova).
- "Agora não" → `visivel = false`. Nada mais muda.
- Um worker de versão nova chega a `activated` (o `pendente`, ou um anterior que já ativava):
  - com `aplicando` **e** `Date.now() <= prazo` → **[reload]**. Se quem ativou foi um anterior e há
    um `pendente` mais novo em espera, a aba recarrega na versão que ativou e o aviso reaparece
    depois do reload;
  - caso contrário (sem clique, ou clique vencido) → outra aba atualizou, ou o prazo passou.
    **Não recarrega.** `aplicando = false`, `falhou = false`, `visivel = true`.
  A checagem do `prazo` é feita aqui, no handler, e não só no timer: uma aba suspensa pode processar
  o `activated` antes do callback do timeout, e a ordem dos dois não pode decidir se há reload.
- "Atualizar" (ignorado se já `aplicando`), conforme o estado do `pendente`:
  - `installed` → `aplicando = true`, define o `prazo`, `pendente.postMessage({ type: 'SKIP_WAITING' })`;
  - `activating` → `aplicando = true`, define o `prazo` (outra aba já pediu);
  - `activated` → **[reload]** direto (a versão nova já é a ativa);
  - `redundant` → procurar o sucessor. **Sucessor** é `registration.installing`, ou
    `registration.waiting` **somente se** for outro objeto que não o `pendente` e estiver em
    `installed` (logo após o `redundant`, `registration.waiting` ainda pode apontar para o próprio
    worker descartado — sonda). Com sucessor: `aplicando = true`, define o `prazo`; se ele já está
    em espera, vira `pendente` e recebe `SKIP_WAITING`; se ainda instala, recebe quando for
    classificado (primeira regra). **Não** recarrega direto: nessa janela quem está ativo ainda é a
    versão antiga;
  - `redundant`, sem sucessor (ramo defensivo: um worker em espera só vira `redundant` ao ser substituído ou com o registro removido) → não há versão a aplicar e a aba
    segue compatível com a versão ativa: `pendente` é limpo e o aviso some. Sem reload.
- Timer de 15 s: se ainda `aplicando` → `aplicando = false`, `falhou = true`, aviso visível com o
  texto de falha. Novo clique recomeça pelo estado atual do `pendente`. O timer pertence ao clique
  que o criou: é cancelado quando a intenção termina (reload, falha ou ativação alheia) e, se ainda
  disparar, só age se o `prazo` em vigor for o dele. Depois de `recarregar()` nenhum timer marca
  falha.
- Num mesmo clique o `SKIP_WAITING` pode ir a dois workers: o `pendente` e um mais novo que chegue
  durante `aplicando`. O que acontece uma única vez é o reload.

### 3. Recuperação (independente dos dois acima)

`ErrorPage` (o `errorElement` raiz) ganha o botão **"Recarregar a página"**, que chama
`window.location.reload()`, sempre que **não** for rota inexistente (a condição `!rotaInexistente`
que o componente já calcula, cobrindo tanto `kind="not-found"` quanto o 404 de rota). Não importa
nada de `src/pwa`, não depende do `ProtectedRoute` nem do Snackbar. O texto passa a ser: "Encontramos
um problema ao carregar esta página. Recarregar costuma resolver; o que você já salvou continua
salvo." O botão "Voltar ao inbox" continua. Nada mais muda no tratamento de erros.

**Sem ciclo de erro e reload (PWA-D19).** A tela de erro nunca recarrega sozinha: cada reload exige
um clique. Se a falha se repetir depois do reload, a pessoa volta à mesma tela e decide de novo.

**O que a recuperação não faz.** Ela devolve o app numa versão compatível; **não** recupera dados
não salvos da aba que caiu na tela de erro. Esse risco residual permanece e não é declarado
eliminado. Persistência de formulários não faz parte desta change.

Depois do reload a aba é servida pelo service worker ativo e carrega a versão compatível com ele.

## Política funcional

| Situação | Comportamento |
|---|---|
| Quando o aviso aparece | Há versão nova em espera **ou** ativada por outra aba, e a aba está em rota autenticada (aviso montado no `ProtectedRoute`, depois dos gates de sessão) |
| "Agora não" | Esconde o aviso desta aba. Não é um "nunca mais": vale até o próximo evento da lista abaixo |
| Quando o aviso reaparece | (a) outra versão nova entra em espera (novo deploy); (b) uma versão nova é ativada sem clique válido desta aba — por outra aba, ou depois de vencido o prazo de um clique daqui; (c) a aba é recarregada com versão em espera; (d) falha de uma atualização pedida nesta aba |
| Quando o aviso some sozinho | Só num caso: o usuário clica "Atualizar" e descobre-se que a versão em espera foi descartada sem sucessora. Não há o que aplicar e a aba segue compatível |
| Outra aba atualizou | Esta aba não recarrega e não perde nada. O aviso reaparece. "Atualizar" aqui recarrega direto |
| Novo deploy com a aba aberta | A versão mais nova substitui a pendente e o aviso reaparece, mesmo dispensado |
| Callback OIDC (`/?code=…`) e rotas públicas | O estado é atualizado, o aviso não é montado, nenhum reload acontece. Ao entrar em rota autenticada o aviso aparece |
| Formulário em preenchimento | Nenhum reload sem clique nesta aba. O aviso diz "Salve o que estiver fazendo. A atualização recarregará esta página."; o clique é a confirmação |
| Falha de atualização | Depois de 15 s sem ativar: "Não foi possível atualizar. Tente de novo.", com os dois botões. Sem reload |
| Aba incompatível (JS antigo, service worker novo) | O aviso reaparece na hora. Se um chunk lazy falhar antes do clique, a `ErrorPage` oferece "Recarregar a página" |

**Contradição resolvida.** A versão anterior dizia, num critério, que depois de "Agora não" o aviso
só voltava com novo `onNeedRefresh`, e em outro que voltava quando outra aba atualizasse. A regra
agora é uma só: "Agora não" dispensa o aviso **daquele estado**; qualquer mudança de estado listada
em "Quando o aviso reaparece" o traz de volta. A ativação por outra aba é mudança de estado porque
o risco mudou — a aba passou a ser incompatível.

## Alternativas avaliadas

| Alternativa | Por que não |
|---|---|
| Manter o cliente do plugin e passar `onNeedReload` (rodada `f96bca0f`) | Fecha D1, não fecha D2, D3 nem D4. Reprovada no segundo DoR |
| Manter o `registerSW` só para registrar, com `onNeedReload` vazio, e observar por fora | Dois observadores do mesmo registro, e o comportamento dependeria de neutralizar um callback de terceiro. O registro nativo é uma linha |
| `registerType: 'autoUpdate'` / `clientsClaim` | Reload sem clique em todas as abas: perde formulário e o `state` do PKCE. Era o motivo original do `prompt` |
| Recarregar todas as abas quando uma atualiza | É o defeito D1 |
| Recarregar sozinho ao falhar um chunk (`vite:preloadError`) | Reload involuntário, com risco de laço. A recuperação fica num botão |
| Avisar as outras abas por `BroadcastChannel` | Desnecessário: o `statechange` do worker já chega a toda aba da origem, com ou sem controller (sonda) |
| Manter os chunks antigos no precache | Exigiria `injectManifest` e limpeza própria. Fora de proporção para os três chunks lazy do build atual (`CoachInboxPage`, `PMCChart`, `PmcChartControls`) |

## Trade-offs aceitos

- O módulo passa a carregar uma pequena máquina de estados em vez de delegar ao plugin. Em troca,
  cada transição é testável com objetos falsos e não depende de heurística do Workbox.
- `workbox-window` deixa de ser importado pelo app (o pacote continua instalado; remover dependência
  não é desta change).
- O caminho do `sw.js` passa a ser montado a partir de `import.meta.env.BASE_URL`. O app não define
  `base`, então é `/sw.js`, o mesmo de hoje.
- Uma aba incompatível pode chegar à `ErrorPage` antes de o usuário clicar "Atualizar". É o pior
  caso; na prática o cache HTTP do navegador costuma ainda ter o chunk antigo (`/assets/` é
  `immutable` no nginx). A recuperação é um clique.
- Um build a mais em cada execução do E2E (ver "Estratégia de testes").

## Riscos

| Risco | Tratamento |
|---|---|
| A semântica nativa diferir em Safari/iOS e no PWA instalado | Só Chromium é exercitado. Fica na validação pós-deploy, com iPhone |
| Perda de formulário após falha de chunk na aba incompatível | **Residual, não eliminado.** A recuperação devolve o app, não os dados não salvos |
| Ativação alheia durante o carregamento e a inicialização deixa a aba sem aviso | Limitação aceita (PWA-D19, ampliada em PWA-D22), sem duração fixa; recuperação pela tela de erro |
| Custo de tempo do segundo build no E2E | Não medido; medir na task 3.1, sem limite prévio |
| Autenticação de duas abas sob service worker controlando | Não exercitada; é a primeira verificação do harness (task 3.3) |
| A checagem de 60 min atrasar com a aba em segundo plano ou o equipamento suspenso (o `setInterval` não corre), sem checagem ao voltar ao primeiro plano | Limitação aceita pelo fundador em 2026-12-08, a partir de achado do quality gate. A PWA-D27 fica como está; a navegação seguinte e a volta seguinte do intervalo reconsultam o `sw.js` |
| `postMessage` de `SKIP_WAITING` não ativar (worker travado) | Prazo de 15 s e estado `falhou`, sem reload |
| O `reload()` após `activated` voltar a servir a versão antiga | Medido na sonda: após `activated`, o reload da aba sem controller carregou a build nova e passou a ser controlada |
| O Snackbar no topo cobrir algo essencial (PWA-D16) | Ver "Snackbar no topo" |
| Regressão no E2E de service worker existente | Ele continua obrigatório e verde; o registro segue `immediate` e só em `PROD` |

Rollback: reverter o PR. Sem migração, sem contrato de API, sem estado persistido.

**Rollback e republicação (PWA-D25).** Reverter o PR e publicar gera um `sw.js` diferente do que
está ativo nos clientes. Para o navegador é uma versão nova como outra qualquer: é encontrada na
checagem (navegação ou os 60 min), fica em espera, e só ativa por clique em "Atualizar" (clientes
que já rodam esta change) ou no próximo cold start (clientes ainda no código anterior, e também os
desta change que dispensarem o aviso). Não existe caminho de rollback que force reload.

## Fluxo OIDC (PWA-D23)

Critério: o mecanismo de atualização não interrompe o processamento do callback nem a troca do
authorization code. A propriedade já é garantida pela arquitetura existente; esta change não
adiciona código para isso, só não pode quebrá-la. Evidência no código (`e158992`):

| Propriedade | Evidência |
|---|---|
| O retorno do provedor cai na raiz, sem hash | `redirect_uri` é `window.location.origin + '/'` (`oidcConfig.ts:21-27`; `oidcConfig.test.ts:61-62` exige que não contenha `#`) |
| A raiz é rota pública, fora do `ProtectedRoute` | `App.tsx`: `path: '/'` → `LandingPage`, declarada antes e fora do ramo do `ProtectedRoute` |
| A tela de recuperação não pertence à rota do callback | `errorElement: <ErrorPage />` existe só no ramo do `ProtectedRoute` (`App.tsx:99-100`); a rota `/` não tem `errorElement` e o coringa usa `ErrorPage` como `element` de 404, sem botão de reload |
| Durante a troca do code, as rotas autenticadas não renderizam | `AuthProvider` começa com `carregando = true` (`AuthProvider.tsx:46-48`) e só o desliga no `finally` que segue a troca (`AuthProvider.tsx:165-168`); com `carregando`, o `ProtectedRoute` devolve o spinner antes do `Outlet` e do aviso (`ProtectedRoute.tsx:19-25`) |
| O mecanismo não age sem clique | Regra única de reload; o módulo não navega nem toca na URL |

Consequência: enquanto o code é trocado não há na tela nenhum controle que recarregue a página
(nem o aviso, nem "Recarregar a página"), e nenhum evento do service worker recarrega. Isso não se
apoia na equivalência com um F5: apoia-se em o controle não existir na tela nesse intervalo.

Fora do alcance desta garantia: o reload manual do navegador (F5) durante o callback, que já existe
hoje e não é alterado.

## Snackbar no topo (PWA-D16)

Mantido no topo, centralizado, nos dois shells. Condições e como são atendidas:

- **Não bloquear ação essencial:** o aviso é dispensável com um clique ("Agora não") e nunca é
  modal. O que ele cobre (busca e filtro do coach, título e botão de menu em 360 px, o banner
  "Semana de calibração" do atleta) volta a ficar acessível ao dispensar.
- **Acessibilidade:** `role="status"` com `aria-live="polite"` em vez de `alert` (não interrompe o
  leitor de tela), foco não é roubado, os dois botões são alcançáveis por teclado quando não há
  modal aberto.
- **Texto (PWA-D18):** título "Nova versão disponível"; mensagem "Salve o que estiver fazendo. A
  atualização recarregará esta página."; ações "Agora não" e "Atualizar", nesta ordem.
  Entre o clique em "Atualizar" e o reload a mensagem passa a "Atualizando…" (acréscimo aprovado
  pelo fundador em 2026-12-08, a partir de achado do quality gate: os botões ficam desabilitados
  por até 15 s e o texto não mudava).
- **Perda de dados:** coberta pela política de reload.

**Diálogo modal (PWA-D20).** O gerenciamento de foco do diálogo tem precedência. O aviso não
rompe o focus trap: enquanto um modal está aberto ele não é alcançável por teclado e fica oculto ao
leitor de tela, como o resto da página atrás do modal. Fechado o modal, se o aviso continuar
pendente, volta a ser acessível. Nada é feito para "furar" o modal (sem portal acima dele, sem
`disableEnforceFocus`).

Registrado **fora** desta change, como melhoria visual não impeditiva: em 360 px o aviso quebra em
mais de uma linha; no atleta o slot `AthleteShellBanner` seria uma posição melhor.

## Estratégia de testes

### Identidade de build

O app passa a expor a identidade da build em `<html data-build="…">`, lida de
`import.meta.env.VITE_BUILD_ID` (padrão `local`), atribuída na primeira linha executável de
`src/main.tsx`, antes de qualquer desvio de deep link ou render. Em produção, sem a variável
preenchida no CI, todo deploy mostra `local`: o atributo serve ao E2E; a validação pós-deploy
identifica a versão pelo hash do `index-*.js`. Limitação aceita pelo fundador (PWA-D29): a prova
por `data-build` é do E2E; em ambiente publicado a prova é o hash do bundle carregado.

São três identidades diferentes, e nenhuma substitui a outra (PWA-D26):

| Identidade | O que é | O que prova |
|---|---|---|
| Do service worker | bytes do `sw.js` (inclui o manifesto de precache) | que o navegador verá, ou não, uma versão nova. Não diz qual código a aba executa |
| Declarada pelo bundle | o valor de `VITE_BUILD_ID` gravado no `index-*.js` | qual build aquele arquivo é. Não diz que ele foi carregado |
| Efetivamente executada | `document.documentElement.dataset.build` lido **na aba, em execução** | qual versão a aba está rodando. É a única que os critérios de "carregou a versão nova" aceitam |

A mudança do hash do `sw.js`, sozinha, não comprova a versão carregada. Com o valor fixo no padrão, duas builds do mesmo
código continuam idênticas byte a byte — não surge aviso a cada rebuild. O E2E gera a segunda build
com outro valor; como o valor entra no bundle principal, mudam o hash do `index-*.js`, o dos chunks
lazy que o importam e o manifesto do `sw.js`. É uma atualização real, não uma troca de bytes do
`sw.js`.

### Harness do E2E (seções 3 e 6 de `tasks.md`)

- **Duas builds reais:** A = `dist` (a que o `webServer` já gera), com `VITE_BUILD_ID: 'A'` no
  `env` do `webServer`; B = `dist-e2e-b`, gerada no mesmo comando com o valor fixado na própria
  linha: `VITE_BUILD_ID=B npx vite build --outDir dist-e2e-b`. Os dois valores são explícitos, então
  uma variável herdada do ambiente não consegue igualar A e B. As variáveis do Keycloak vêm do `env`
  do `webServer` e valem para as duas. (Atribuição na linha de comando é sintaxe POSIX: macOS e o
  runner Linux do CI. Windows fica fora.)
- **Mesma origem, isolada dos outros specs:** o spec sobe, em `beforeAll`, um servidor HTTP de
  arquivos estáticos em `http://localhost:5176` que serve a build apontada por uma variável do
  próprio processo. "Deploy" = trocar a variável. Os outros specs usam a porta 5175 e nunca veem o
  service worker novo. O arquivo roda em modo serial (um servidor, uma porta).
- **Fixtures de auth:** `autenticarComPkce` e `semSessaoNoProvedor` hoje devolvem para a constante
  `REDIRECT_URI` (porta 5175). Passam a devolver para o `redirect_uri` da própria requisição, com a
  constante como padrão. Os specs existentes não mudam de comportamento.
- **Versão por aba:** cada asserção de versão lê `document.documentElement.dataset.build` na aba.
- **"Não recarregou":** uma marca em `window` posta antes do evento e um valor digitado num campo,
  ambos conferidos depois.

- **E2E vermelho primeiro, na asserção certa:** o harness e os cenários de primeira visita e de
  duas abas são escritos **antes** de reimplementar o módulo, com a identidade de build já no app.
  Contra o código atual eles têm de falhar nas asserções do defeito ("a aba B não navegou",
  "`data-build` é `B` depois de Atualizar na aba sem controller"), não na preparação.
- **Cenário de chunk:** a aba B é um treinador (`TECNICO`) parado em `/#/coach/athletes`, rota que
  não carrega o chunk `CoachInboxPage`. Depois que A atualiza, B navega para a Caixa de entrada; o
  chunk antigo não existe na build B e o servidor responde 404 em `/assets/`.

O mecanismo (servidor próprio na 5176, troca de build em memória, retorno do IdP para a origem
própria, duas abas no mesmo contexto) foi exercitado na sonda, sem autenticação. A autenticação sob
service worker controlando, com duas abas, foi medida numa segunda sonda (ver "Evidências"): o
`page.route` intercepta o IdP e o `/api` com o service worker no controle. A task 3.3 repete essa
verificação no harness definitivo, como teste de fumaça. O harness registra as rotas com
`page.route`, em cada aba: os contadores ficam por aba, que é o que a definição de sessão ativa
precisa. `context.route` funciona igual, mas soma as abas, e não é usado.

### Distribuição dos cenários

| Cenário | Unitário (Vitest, workers falsos) | Componente (Vitest + router) | E2E (duas builds) |
|---|---|---|---|
| Primeira instalação, até `activated`, não gera aviso | x | | x |
| Aba controlada recarregada sem deploy não gera aviso | x | | x |
| `activated` processado depois do prazo, antes e depois do timer | x | | |
| `pendente` em `redundant`: clique espera o sucessor, não recarrega; `waiting` obsoleto não conta como sucessor | x | | |
| Anterior ativa depois de substituído como `pendente`: recarrega só com clique válido | x | | |
| Primeira visita sem controller: aviso, "Atualizar", versão nova | x | | x |
| Aba previamente controlada | x | | x |
| Duas abas: A atualiza, B não recarrega e reacende | x | | x |
| "Atualizar" depois na segunda aba | x | | x |
| Clique durante `activating` | x | | |
| Eventos repetidos, um listener por worker, um reload só | x | | |
| Worker mais novo durante `aplicando`: recebe `SKIP_WAITING`; se nada ativar, falha e nova tentativa | x | | |
| "Agora não" e cada regra de reaparecimento | x | x | x (parcial) |
| Formulário não salvo preservado | | | x |
| Callback OIDC em curso enquanto outra aba atualiza; nenhum controle de reload na tela durante a troca do code | | x (aviso e rotas filhas não montados com a sessão em verificação) | x |
| Falha de atualização (prazo) e ativação tardia | x | x | |
| Falha de chunk lazy | | | x |
| Recuperação pela `ErrorPage`, sem reload automático | | x | x |
| Diálogo modal: focus trap preservado; aviso acessível de novo ao fechar | | x | |
| Checagem a cada 60 min | x | | |

Clique durante a ativação e eventos repetidos ficam só no unitário: no navegador não há como
posicionar o clique dentro da janela de `activating` de forma determinística.

No cenário OIDC do E2E, a resposta do endpoint de token da aba B fica retida enquanto a aba A
atualiza; depois é liberada e a aba B precisa terminar o login sem ter recarregado.

## Evidências

Sonda no Chromium com duas builds reais, servidor próprio e API nativa (2026-12-07; log e script em
`menthoros-brain/10-Product/Engineering Workflow/R10-Agentic Delivery Readiness/30-evidencias-piloto-add-pwa-update-notice/sonda-ciclo-sw-3o-dor.*`):

- Aba **sem controller** recebe `updatefound` e `statechange` (`installed`, `activating`,
  `activated`) do worker novo.
- Três deploys seguidos geram três `updatefound`; o worker em espera anterior vira `redundant`.
- Em `installed`, `registration.active` existe e `registration.waiting` é o worker novo.
- `SKIP_WAITING` enviado pela aba sem controller ativa o worker; essa aba **não** recebe
  `controllerchange` e continua sem controller na build antiga.
- Reload dessa aba depois de `activated`: build nova, com controller.
- A aba controlada recebe `controllerchange` e, com o código atual (`e158992`), recarrega sozinha —
  o defeito D1, outra vez.

Sondas do harness (2026-12-08; `sonda-harness-page-route-sob-sw.*` e
`sonda-harness-tela-autenticada-sob-sw.*` na mesma pasta; vale a segunda, de log mais limpo): duas
abas autenticadas como `TECNICO` no mesmo contexto, na origem 5176, em `/#/coach/athletes`, com o
roster mockado devolvendo um atleta, cada uma recarregada até o service worker controlar.

- Com `page.route`, em cada aba, depois do reload **com o service worker controlando**: a aba
  continuou em `/#/coach/athletes`, o nome do atleta mockado ficou visível, o login silencioso e a
  troca de code foram interceptados de novo (1→2) e o roster também (1→2). Nenhum login interativo.
- Nenhuma resposta de `/api` veio do service worker.
- Com `context.route` o resultado foi o mesmo.

Sonda do registro durante a ativação e do cache HTTP (2026-12-08;
`sonda-registro-em-activating-e-cache-http.*` na mesma pasta), Chromium, duas builds reais:

- Em `activating`: `registration.active` é o worker novo (estado `activating`), `waiting` e
  `installing` são nulos, e o `controller` da aba antiga é o worker anterior, já `redundant`. Em
  `activated`, `controller` e `active` são o mesmo worker.
- Uma aba que começa a carregar no instante do `SKIP_WAITING` de outra viu, no início do documento,
  `active` ativado e `waiting` em `installed`: é o caso coberto pela reconciliação no registro.
- Reload depois de `activated` carregou a build nova com os cabeçalhos de produção (`index.html` e
  `sw.js` em `no-cache`, `/assets/` imutável) e também com `index.html` em `max-age=3600`, que não
  é a configuração de produção. O segundo reload manteve a build nova.

### Sessão ativa nos testes

O token vive em memória: todo reload refaz o login silencioso (`prompt=none`) e a troca de code.
Isso é o comportamento esperado. Nos testes, "sessão ativa" depois de um reload significa três
coisas observáveis: a aba está na mesma rota autenticada de antes; um dado mockado da API está
visível; e nenhum pedido interativo foi feito ao `/auth` do IdP.

Não medido: primeira instalação (a regra "sem `active`" vem da especificação de Service Workers e
fica provada no E2E), Safari/iOS, PWA instalado.
