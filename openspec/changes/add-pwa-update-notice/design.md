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
- **Versão nova em espera** = um worker chega a `installed` **com `registration.active` presente e
  diferente dele**. Na primeira instalação não há `active`, então não é versão nova.
- No registro, conferir também `registration.waiting` e `registration.installing`: a página pode
  carregar com um worker já em espera ou no meio da instalação.
- **Versão ativada** = o worker observado chega a `activated`.
- `redundant` no worker observado = foi substituído por um mais novo (que terá o próprio
  `installed`) ou descartado. Dentro desse handler `registration.waiting` ainda aponta para o
  worker velho (medido na sonda), então o handler **não** consulta `registration.waiting`.
- `controllerchange` **não é usado**: a aba sem controller não o recebe.
- Checagem periódica: `registration.update()` a cada 60 min (como já está).

### 2. Ciclo de vida da aba (o que esta aba decide)

Estado por aba, em memória, no store de módulo que já existe (`useSyncExternalStore`):

| Estado | Significado |
|---|---|
| `pendente` | o worker mais novo que esta aba conhece como versão nova (ou nenhum) |
| `visivel` | o aviso está à mostra |
| `aplicando` | o usuário clicou "Atualizar" **nesta aba** e ainda não recarregou |
| `falhou` | o clique não resultou em ativação dentro do prazo |

Regras:

- Versão nova em espera → `pendente = worker`, `visivel = true`, `falhou = false`.
- "Agora não" → `visivel = false`. Nada mais muda.
- Worker observado chega a `activated`:
  - com `aplicando` → `location.reload()`, uma única vez (guarda `recarregando`);
  - sem `aplicando` → outra aba atualizou. **Não recarrega.** `visivel = true`.
- "Atualizar" (ignorado se já `aplicando`):
  - `pendente` em `installed` → `aplicando = true`, `pendente.postMessage({ type: 'SKIP_WAITING' })`,
    inicia o prazo;
  - `pendente` em `activating` → `aplicando = true`, inicia o prazo (outra aba já pediu);
  - `pendente` em `activated` → `location.reload()` direto;
  - `pendente` em `redundant` → `location.reload()` direto (a versão ativa é a mais nova que existe;
    se houver outra em espera, o aviso volta depois do reload).
- Prazo de 15 s sem `activated` → `aplicando = false`, `falhou = true`, aviso visível com o texto de
  falha. Uma ativação que chegue **depois** do prazo cai na regra "sem `aplicando`": não recarrega.
- Um worker mais novo que chegue durante `aplicando` vira `pendente`, mas **não** cancela a
  intenção: o reload acontece quando qualquer worker observado ativar.

O reload só existe em dois lugares do código, ambos atrás de um clique desta aba.

### 3. Recuperação (independente dos dois acima)

`ErrorPage` (o `errorElement` raiz) ganha o botão **"Recarregar a página"**, que chama
`window.location.reload()`, para erro de render (`kind` diferente de `not-found`). Não importa nada
de `src/pwa`, não depende do `ProtectedRoute` nem do Snackbar. O texto passa a sugerir recarregar.
O botão "Voltar ao inbox" continua. Nada mais muda no tratamento de erros.

Depois do reload a aba é servida pelo service worker ativo e carrega a versão compatível com ele.

## Política funcional

| Situação | Comportamento |
|---|---|
| Quando o aviso aparece | Há versão nova em espera **ou** ativada por outra aba, e a aba está em rota autenticada (aviso montado no `ProtectedRoute`, depois dos gates de sessão) |
| "Agora não" | Esconde o aviso desta aba. Não é um "nunca mais": vale até o próximo evento da lista abaixo |
| Quando o aviso reaparece | (a) outra versão nova entra em espera (novo deploy); (b) a versão dispensada é ativada por outra aba; (c) a aba é recarregada com versão em espera; (d) falha de uma atualização pedida nesta aba |
| Outra aba atualizou | Esta aba não recarrega e não perde nada. O aviso reaparece. "Atualizar" aqui recarrega direto |
| Novo deploy com a aba aberta | A versão mais nova substitui a pendente e o aviso reaparece, mesmo dispensado |
| Callback OIDC (`/?code=…`) e rotas públicas | O estado é atualizado, o aviso não é montado, nenhum reload acontece. Ao entrar em rota autenticada o aviso aparece |
| Formulário em preenchimento | Nenhum reload sem clique nesta aba. O texto do aviso diz que atualizar recarrega a página; o clique é a confirmação |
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
| Manter os chunks antigos no precache | Exigiria `injectManifest` e limpeza própria. Fora de proporção para três chunks lazy |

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
| `postMessage` de `SKIP_WAITING` não ativar (worker travado) | Prazo de 15 s e estado `falhou`, sem reload |
| O `reload()` após `activated` voltar a servir a versão antiga | Medido na sonda: após `activated`, o reload da aba sem controller carregou a build nova e passou a ser controlada |
| O Snackbar no topo cobrir algo essencial (PWA-D16) | Ver "Snackbar no topo" |
| Regressão no E2E de service worker existente | Ele continua obrigatório e verde; o registro segue `immediate` e só em `PROD` |

Rollback: reverter o PR. Sem migração, sem contrato de API, sem estado persistido.

## Snackbar no topo (PWA-D16)

Mantido no topo, centralizado, nos dois shells. Condições e como são atendidas:

- **Não bloquear ação essencial:** o aviso é dispensável com um clique ("Agora não") e nunca é
  modal. O que ele cobre (busca e filtro do coach, título e botão de menu em 360 px, o banner
  "Semana de calibração" do atleta) volta a ficar acessível ao dispensar.
- **Acessibilidade:** `role="status"` com `aria-live="polite"` em vez de `alert` (não interrompe o
  leitor de tela), foco não é roubado, os dois botões são alcançáveis por teclado.
- **Perda de dados:** coberta pela política de reload.

Registrado **fora** desta change, como melhoria visual não impeditiva: com um diálogo modal aberto,
o aviso fica atrás do foco do modal (inalcançável por teclado e oculto ao leitor de tela) até o
diálogo fechar; em 360 px ele quebra em duas linhas; no atleta o slot `AthleteShellBanner` seria uma
posição melhor. Se o fundador considerar o caso do modal impeditivo, ele entra aqui antes do DoR.

## Estratégia de testes

### Identidade de build

O app passa a expor a identidade da build em `<html data-build="…">`, lida de
`import.meta.env.VITE_BUILD_ID` (padrão `local`). Com o valor fixo no padrão, duas builds do mesmo
código continuam idênticas byte a byte — não surge aviso a cada rebuild. O E2E gera a segunda build
com outro valor; como o valor entra no bundle principal, mudam o hash do `index-*.js`, o dos chunks
lazy que o importam e o manifesto do `sw.js`. É uma atualização real, não uma troca de bytes do
`sw.js`.

### Harness do E2E (task 3.x)

- **Duas builds reais:** A = `dist` (a que o `webServer` já gera); B = `dist-e2e-b`, gerada no
  mesmo comando do `webServer` com `vite build --mode e2e-b --outDir dist-e2e-b` e um `.env.e2e-b`
  versionado contendo só `VITE_BUILD_ID=B`. As variáveis do Keycloak vêm do ambiente do `webServer`
  e valem para as duas.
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

O mecanismo (servidor próprio na 5176, troca de build em memória, retorno do IdP para a origem
própria, duas abas no mesmo contexto) foi exercitado na sonda. A autenticação sob service worker
controlando foi exercitada no harness da revisão pré-PR (sessão mantida após reload). Fica para a
task confirmar os dois juntos; se o `page.route` do IdP não interceptar com o service worker no
controle, usar `context.route`.

### Distribuição dos cenários

| Cenário | Unitário (Vitest, workers falsos) | Componente (Vitest + router) | E2E (duas builds) |
|---|---|---|---|
| Primeira instalação não gera aviso | x | | x |
| Primeira visita sem controller: aviso, "Atualizar", versão nova | x | | x |
| Aba previamente controlada | x | | x |
| Duas abas: A atualiza, B não recarrega e reacende | x | | x |
| "Atualizar" depois na segunda aba | x | | x |
| Clique durante `activating` | x | | |
| Eventos repetidos, um listener por worker, um reload só | x | | |
| Worker mais novo durante `aplicando` | x | | |
| "Agora não" e cada regra de reaparecimento | x | x | x (parcial) |
| Formulário não salvo preservado | | | x |
| Callback OIDC em curso enquanto outra aba atualiza | | x (aviso não montado) | x |
| Falha de atualização (prazo) e ativação tardia | x | x | |
| Falha de chunk lazy | | | x |
| Recuperação pela `ErrorPage` | | x | x |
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

Não medido: primeira instalação (a regra "sem `active`" vem da especificação de Service Workers e
fica provada no E2E), Safari/iOS, PWA instalado.
