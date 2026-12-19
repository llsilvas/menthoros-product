# fix-atleta-edit-save-error — Recusa ao salvar atleta chega ao treinador e ao admin como mensagem legível

**Tamanho:** S · **Trilha:** Fast
**Iniciativa:** nenhuma — correção de defeito já na develop, sem iniciativa auditada
**Gaps:** nenhum — sem gap de portfólio; as pendências desta change estão em Open Questions e na seção de destino dos Minor
**Evidências:** HND-erro-edicao-atleta-20261218 (menthoros-brain/10-Product/Engineering Handoffs/sem-iniciativa/HND-erro-edicao-atleta-20261218.md); errata do handoff (menthoros-brain, commit 8d83719: seção 2 corrigida, A1–A5 reescritos por tela); pareceres de DoR da spec `3a1db310` (arquivos gravados com o SHA anterior ao rebase, `ca957cf2`) em menthoros-brain/10-Product/Engineering Workflow/R11-Spec Harness/teste-fora-da-amostra/ (`DoR-spec-reviewer-…-ca957cf2.md`, `DoR-codex-…-ca957cf2.md`)
**Interação:** a task 4.3 de `add-injury-clearance-flow` (409 `LESAO_REPORTADA_NAO_VISTA` no `AtletaDialog`) depende desta change e não deve reimplementar o tratamento do erro de salvamento. O caminho dela é `/coach/athletes` (`CoachAthletesPage.salvarAtleta` + `AtletaDialog`). Esta change deixa pronto o ponto onde ela se encaixa: a função `describeAthleteSaveError` (task 1.1) devolve `{ message, code }`, e o diálogo recebe o `ApiError` original. A 4.3 só acrescenta o texto por `code` ali.
**Status:** proposta v6 (v1 `3a1db310`; v2 `0650cef5` após DoR NOT READY de v1; v3 `ddaa929f` com a regra do 5xx; v4 `9d992532` reconcilia a errata A1–A5; v5 `6b6e3ac2` fecha os Minor da rodada 3; v6 fecha os da rodada 4/5 e renomeia o helper). DoR READY na v6 (`3e60fef6`, spec-reviewer e Codex); em implementação desde 2026-12-19
**Criado:** 2026-12-18
**IMPLEMENTATION_AUTHORIZATION:** GRANTED (fundador, 2026-12-19, ao chamar o `/implement` após o `init`)

Por que S/Fast: só `apps/menthoros-front`, nenhum contrato de API ou schema muda, sem risco de segurança ou multi-tenancy
(a mensagem exibida já é devolvida pelo servidor hoje). Rollback: reverter o commit/PR; nada de contrato, schema ou dado.

## Correção de premissa do handoff

O handoff descreve o problema "na tela /atletas" e a v1 desta spec o atribuiu ao treinador. **Era falso para o treinador.**
`/atletas` (`AtletasList`) só é acessível ao `ADMIN` (`src/App.tsx:102-110`, `RoleRoute allow={['ADMIN']}`, demais papéis
redirecionam para o inbox). O treinador edita em `/coach/athletes`, por `CoachAthletesPage` (`App.tsx:123-128`), que reusa o
mesmo `AtletaDialog` (`CoachAthletesPage.tsx:846-851`). Apontado pelos dois pareceres de DoR de `3a1db310` (spec-reviewer M1;
Codex, achado 1) e conferido no código. O defeito do handoff (diálogo some com o erro) existe **só** na tela do ADMIN; o do
treinador é outro (abaixo). Esta change cobre as duas telas.

## Problema, por tela (front `develop @9e07606`)

**Treinador, `/coach/athletes`** — o diálogo já permanece aberto. `CoachAthletesPage.salvarAtleta` (`:268-276`) não captura
o erro; o `catch` de `AtletaDialog.tsx:150-154` faz `setSubmitError(error.message)` e o `<Alert>` está em `:198`. Os valores
ficam preservados. O defeito é **o que ele lê** e **o que se perde**:
- Edição, 409: `AtletasService.atualizarAtleta` mapeia só 400 e 404 (`AtletasService.ts:48-51`); o 409 cai em
  `request.ts:264-281` e a mensagem exibida é `Generic Error: status: 409; status text: …; body: {JSON}` — texto técnico.
- Edição, 400: exibe "Dados inválidos" (`AtletasService.ts:49`), sem dizer o campo.
- Criação, 409: exibe "Atleta já existe" (`AtletasService.ts:116`) seja qual for a mensagem ou o `code` do servidor.
- O `code` chega ao `catch` do diálogo (o `ApiError` sobe sem embrulho), mas é ignorado: `ApiError` guarda `body` (`ApiError.ts:12`) e o diálogo só lê `error.message` (`:154`). É no admin que o `code` se perde (o `useCrud` engole o erro).

**Admin, `/atletas`** — o diálogo **fecha sem mensagem**: `useCrud.updateAtleta` captura e não relança (`src/hooks/features/useCrud.ts:85-91`;
idem `createAtleta` `:61-67`) e `AtletasList.handleSave` chama `handleCloseDialog()` sem condicionar (`:146-153`). A área de
erro do diálogo nunca recebe nada.

## Conferências pedidas (registro)

1. **O que o treinador vê hoje num 409 em `/coach/athletes`:** o diálogo aberto, valores preservados, com o `Alert`
   "Generic Error: status: 409; status text: …; body: {…}" (cadeia: `CoachAthletesPage.tsx:268-276` → `AtletasService.ts:48-51`
   sem 409 → `request.ts:264-281` → `AtletaDialog.tsx:153-154,198`). `LESAO_REPORTADA_NAO_VISTA` ainda não existe em nenhum dos
   dois repos (grep); é código futuro da `add-injury-clearance-flow`.
2. **O `GET` que antecede o `PUT` em `updateAtleta` não grava no estado nem reinicia o formulário.** `src/hooks/features/useCrud.ts:73` guarda o
   resultado numa `const` local; o `setState` de `:71` só altera `loading` e `error`; `selectedAtleta` não é tocado. O diálogo
   recebe `atleta={selectedAtleta || undefined}` (`AtletasList.tsx:524`) e só reinicia o formulário quando `atleta` ou `open`
   mudam (`AtletaDialog.tsx:97-101`). Na falha nada disso muda, portanto os valores digitados ficam. No treinador,
   `atletaParaEditar` só muda em `abrirEditar`/`closeAction` (`CoachAthletesPage.tsx:205,226,232`). O `AtletaDialog` está
   fora do ramo de `loading` da lista (`AtletasList.tsx:520`, depois de `</Paper>` `:518`).
3. **Formato real do 400 de validação** (`@Valid`, `GlobalExceptionHandler.java:52-64`): `{"status":400,"error":"Bad Request",
   "fields":{"<campo>":"<mensagem>"}}`, **sem `message`**. As mensagens de `fields` vêm de `AtletaInputDto.java:14-65` e são
   texto de produto em PT-BR escrito no próprio DTO (ex.: `pesoKg: "Peso máximo é 300kg"`, `nome: "Nome é obrigatório"`,
   `email: "Email inválido"`), cada uma já nomeia o campo. Mostrá-las não exige inventar texto nem mapear rótulos. Exceção
   aceita: `temLesao: "temLesao é obrigatório"` (`:51`) é técnica, mas o formulário sempre envia booleano, então não é
   alcançável pela tela.

## Abordagem (mínima)

1. **Função pura `describeAthleteSaveError(error)`** (arquivo próprio ao lado do `AtletaDialog`, task 1.1) devolve `{ message: string; code?: string }`:
   - **regra do 5xx (decisão do fundador):** `ApiError` com `status >= 500` → sempre o texto padrão, **mesmo que o corpo traga `message`**; o handler genérico do backend devolve `message` em 5xx e ela não é texto para o treinador. É a primeira regra e vale antes das demais;
   - senão `ApiError` com `body.message` string → `message` = essa string;
   - senão `ApiError` com `body.fields` (objeto com ao menos uma mensagem) → `Revise os dados informados: <mensagens de fields, sem repetição, separadas por "; ">`, **na ordem em que vierem no corpo, sem garantia de ordem em produção** (o backend monta `fields` com `HashMap`, `GlobalExceptionHandler.java:58-61`);
   - senão (`ApiError` sem corpo útil, erro de rede, erro que não é `ApiError`) → texto padrão `Não foi possível salvar o atleta. Tente novamente.`;
   - `code` = `body.code` quando for string, em qualquer dos casos acima.
   - `message` vazia ou só espaços conta como ausente (cai na regra seguinte). Nunca devolve o texto técnico gerado pelo cliente (`Generic Error: status…`, `request.ts:264-281`); a `message` do servidor é exibida como veio.
2. **`AtletaDialog`** passa o erro capturado por essa função (em vez de `error.message`) e mostra `message`. Isso corrige as duas telas
   num ponto só e não exige mexer em `CoachAthletesPage` nem em `AtletasService`/`request.ts` (cliente curado).
3. **`useCrud.updateAtleta` e `createAtleta`** passam a **relançar o erro original, sem embrulhar** (para o `ApiError`, com
   `status` e `body.code`, chegar ao diálogo), recolocam `loading:false` e **não** preenchem o banner da listagem com ele.
   `AtletasList.handleSave` então não chega ao `handleCloseDialog()` na falha. `deleteAtleta` e `loadAtletas` não mudam.
4. Fora disso nada muda: backend, contrato, `request.ts`, `AtletasService`, `CoachAthletesPage`.

## Ressalva: CA2 depende do backend (fundador, 2026-12-19)

A conferência com backend real mostrou que o 400 de `@Valid` **não** chega com `fields`: `spring.mvc.problemdetails.enabled: true` (`application.yml:19`) põe o handler do Spring à frente do `GlobalExceptionHandler`, e o corpo é um `ProblemDetail` (`detail: "Invalid request content."`). A conferência 3 acima leu o handler, não a resposta.
Até o backend ser corrigido, peso 301 e altura 99 mostram o texto padrão, com o diálogo aberto e os valores mantidos. O front já trata `fields` e não precisa mudar quando ele chegar. Vale para a parte de `fields` de CA2, CA6 e CA7. A correção é uma change própria de backend, **ainda não criada**, porque muda o corpo do 400 de validação em toda a API.

## Critérios de aceite

Os critérios A1–A5 do handoff, **na redação da errata `8d83719` (por tela)**, estão mapeados na tabela. CA3, CA6, CA9 e CA10 não vêm do A1–A5 e têm origem declarada na segunda tabela. A criação é coberta por CA6 (treinador) e CA7 (admin). **A5 vale para 4xx:** o handoff diz "outro motivo informado pelo servidor"; o 5xx é exceção por decisão do fundador (2026-12-18), CA10. Cenários com resposta HTTP
simulada na camada do serviço (`AtletasService`) mais o `ApiError` com `body` no formato real (409 com `message`; 400 com `fields`).

**Treinador (`/coach/athletes`, `CoachAthletesPage` + `AtletaDialog`)**
- **CA1 (A1, A2)** — Given edição de atleta, When o servidor responde 409 com `message: "Operação não permitida: conflito de dados. Verifique os dados enviados e tente novamente."` (a mensagem real do handler de `DataIntegrityViolationException`, `GlobalExceptionHandler.java:219`), Then o diálogo permanece aberto com os valores digitados e exibe essa mensagem, sem nenhum texto "Generic Error".
- **CA2 (A5)** — Given edição, When o servidor responde 400 com `fields: {pesoKg: "Peso máximo é 300kg", alturaCm: "Altura mínima é 100cm"}` (sem `message`; alcançável com peso 301 e altura 99, valores que o formulário aceita), Then o diálogo permanece aberto e exibe "Revise os dados informados: Peso máximo é 300kg; Altura mínima é 100cm" (mensagens na ordem em que vierem no corpo, sem garantia de ordem em produção), e não "Dados inválidos". Com 400 que traga `message`, exibe a `message`.
- **CA3 (code)** — Given a recusa com `body.code` (ex.: `code: "LESAO_REPORTADA_NAO_VISTA"`, 409), Then o erro que chega ao `catch` do diálogo é o `ApiError` original (`status` e `body.code` intactos) e `describeAthleteSaveError` devolve esse `code`; a `message` exibida continua sendo a do servidor, exceto em 5xx, onde vale o CA10.
- **CA4 (A1)** — Given uma recusa exibida (vale também para a criação), When o treinador corrige e salva com sucesso, Then o diálogo fecha; When cancela, Then fecha sem nova chamada de gravação; ao digitar, a mensagem some (`limparErro`, comportamento atual, preservado).
- **CA5 (A5, sucesso)** — Given salvamento bem-sucedido, Then o diálogo fecha, o roster é recarregado e a lista mostra a alteração.
- **CA6 (criação)** — Given o diálogo em modo de criação, When o servidor recusa (409 com `message`, 400 com `fields`), Then permanece aberto com os valores e exibe a mensagem pelas regras de CA1/CA2 — inclusive o 409 que hoje aparece como "Atleta já existe".

**Admin (`/atletas`, `AtletasList` + `useCrud`)**
- **CA7 (A3, A4, A5)** — Given edição ou criação, When o servidor recusa (409 com `message`; 400 com `fields` ou `message`), ou o `GET` que antecede o `PUT` da edição falha, Then o diálogo **permanece aberto** com os valores digitados e exibe a mensagem pelas regras de CA1/CA2, **sem texto técnico gerado pelo cliente ("Generic Error: status…"; a `message` do servidor é exibida como veio)**, e o banner da listagem **não** mostra esse erro.
- **CA8 (A3, A5, sucesso)** — Given recusa exibida, When corrige e salva, Then fecha e a lista (sem busca ativa) mostra a alteração; When cancela, Then fecha sem gravar. Salvamento bem-sucedido fecha o diálogo e a lista mostra o atleta criado/alterado (sem busca ativa: com busca, o atleta pode sair da lista legitimamente).
- **CA9 (não regride)** — Given o PUT/POST com sucesso e falha só no `loadAtletas()` seguinte, Then o comportamento atual se mantém: o diálogo fecha e o banner da listagem mostra o erro de carregamento (o dado foi gravado). `loading` volta a `false` em qualquer falha (a lista não fica em spinner).
- **CA10 (5xx, as duas telas)** — Given edição ou criação, When o servidor responde 5xx (ex.: 500) **com** `message` no corpo, Then o diálogo permanece aberto com os valores e exibe `Não foi possível salvar o atleta. Tente novamente.`, não a `message` do servidor; o `code`, se vier, continua acessível.

| Handoff (errata) | Critério do handoff | CA |
|---|---|---|
| A1 | Treinador, 409: janela aberta, valores preservados, corrigir ou cancelar | CA1, CA4 |
| A2 | Treinador, 409: mensagem em linguagem de produto, sem "Generic Error" | CA1 |
| A3 | Admin, 409: janela aberta, valores preservados, motivo visível | CA7, CA8 |
| A4 | Admin, 409: mensagem sem texto técnico | CA7 |
| A5 | Duas telas, outro motivo (ex.: 400) mantém a janela e mostra o motivo; sucesso fecha e a lista mostra a alteração | CA2, CA5 (treinador); CA7, CA8 (admin). 5xx fora: CA10 |

| CA sem A1–A5 | Origem |
|---|---|
| CA3 | `code` preservado: interação com a 4.3 de `add-injury-clearance-flow` (decisão do fundador, 2026-12-18) |
| CA6 | criação incluída: decisão do fundador, 2026-12-18 (pergunta 1 da seção 7 do handoff, ainda aberta lá) |
| CA9 | não regressão do comportamento atual de `loadAtletas` pós-gravação |
| CA10 | regra do 5xx: decisão do fundador, 2026-12-18 (exceção ao A5) |

Nenhum A1–A5 ficou sem CA e nenhum CA ficou sem origem. O handoff ainda lista as perguntas 1–2 da seção 7 como abertas e a seção 5 como "nenhuma registrada"; as decisões do fundador vivem só aqui.

## Métrica de sucesso

Nenhuma recusa de salvamento de atleta, em nenhuma das duas telas, termina com diálogo fechado sem mensagem nem com texto técnico
("Generic Error" gerado pelo cliente; a `message` do servidor é exibida como veio). Verificação: testes de CA1–CA10 e conferência manual com 409 e 400 provocados (400: peso 301 e altura 99) em `/coach/athletes` e `/atletas`.
Ligação com a rotina do treinador: exception-first coaching — a recusa aparece onde ele age, sem redigitar o cadastro.
Frequência de recusas em produção **não é mensurável hoje** (sem telemetria de erro de formulário) e fica fora da métrica.

## Fora de escopo

Redesenho do tratamento de erros do app; backend e contrato; telemetria; `deleteAtleta`; mapeamento de 409 no `AtletasService`/`request.ts`;
texto por `code` (é da 4.3 de `add-injury-clearance-flow`); unificar as duas telas de atleta.

## Open Questions & Assumptions

Não são critérios de aceite.

1. **Criação — decidido (fundador, 2026-12-18): incluir** (CA6, CA7).
2. **Texto próprio por motivo de recusa — decidido (fundador, 2026-12-18): nenhum.** Vale a `message` do servidor. A 4.3 de `add-injury-clearance-flow` escolhe texto por `code` só para o 409 `LESAO_REPORTADA_NAO_VISTA`; é daquela change.
3. **Alvo — decidido (fundador, 2026-12-18): as duas telas.**
   **5xx — decidido (fundador, 2026-12-18): sempre o texto padrão**, mesmo com `message` no corpo (CA10).
4. **400 de validação — decidido (fundador, 2026-12-18): texto aprovado `Revise os dados informados: <mensagens>`, com texto padrão `Não foi possível salvar o atleta. Tente novamente.`.** Formato conferido (item 3 das conferências); permite isso sem inventar texto.
5. **Telemetria/registro de recusas** (engenharia): não existe; aberta, sem tarefa nesta change.
6. **Hipótese não medida:** frequência de 409 na edição. O 409 mais provável é `DuplicateResource` ou `DataIntegrity`; se há conflito de versão real na edição não foi investigado nesta spec. Não altera o escopo.
7. **Premissa sobre mensagens do servidor:** `DuplicateResourceException` e `IllegalArgumentException` ecoam `ex.getMessage()` (`GlobalExceptionHandler.java:128,338`); o conteúdo dessas mensagens não foi inventariado. Aceito: o handoff e o fundador definem que vale a `message` do servidor.
8. **Nome do helper — decidido (fundador, 2026-12-18): `describeAthleteSaveError`** (arquivo `describeAthleteSaveError.ts`), por causa da convenção de identificadores em inglês do CLAUDE do front.

## Riscos

- `useCrud` só é consumido por `AtletasList.tsx` (grep em `src`), então relançar em `updateAtleta`/`createAtleta` não afeta outras telas.
- `AtletaDialog` é compartilhado pelas duas telas; a mudança nele vale para ambas e é coberta por testes de componente.
- Mudar `error.message` por `describeAthleteSaveError` troca o texto de erros não-`ApiError` (ex.: falha de rede) pelo texto padrão; aceito, é mais legível que o texto cru.
- E2E: criar/editar atleta alimenta o motor (fluxo crítico no CLAUDE do front). `editar-data-nascimento.spec.ts` roda em `/coach/athletes` como TECNICO e `lista.spec.ts` em `/#/atletas` como ADMIN; a task 4 cobre o treinador (4.1) e o ADMIN (4.2), os dois obrigatórios: o helper `tests/fixtures/pkceAuth.ts:62` aceita qualquer papel e usa `ADMIN` por padrão.

## Destino dos Minor dos pareceres de `0650cef5`

Pareceres: `DoR-spec-reviewer-…-e1bb84ca.md` (M1–M6) e `DoR-codex-…-e1bb84ca.md` (C1–C4); nomes de arquivo com o SHA anterior ao rebase (`e1bb84ca` = `0650cef5`). Nenhum foi descartado em silêncio.

| Minor | Destino |
|---|---|
| Codex C4 / spec-reviewer (E2E ADMIN viável) | task 4.2 passa a obrigatória, sem cláusula de adiamento |
| spec-reviewer M2 (3.1 e o diálogo mockado em `CoachAthletesPage.test.tsx:60`) | task 3.1: arquivo de teste novo com o `AtletaDialog` real; CA2, CA3 e CA6 provados por `/coach/athletes` |
| Codex C3 (500 com `message`) | regra do 5xx explícita (Abordagem 1), CA10 e casos na task 1.1 |
| spec-reviewer M6 (teste deve falhar na base) | linha `falha na base:` em cada task de teste (1.1, 1.2, 2.1, 2.2, 2.3, 3.1, 3.2, 4.1, 4.2) |
| Codex C2 (exemplo de CA2 inalcançável) | CA2 com peso 301 e altura 99; conferência manual da task 5.1 idem |
| spec-reviewer M3 (ordem das mensagens) | Abordagem 1 e CA2: "na ordem em que vierem no corpo, sem garantia de ordem em produção" |
| spec-reviewer M4 (mensagem do 409 em CA1) | CA1 usa a mensagem real de `GlobalExceptionHandler.java:219` |
| Codex C1 (premissa de concorrência em OQ6) | OQ6 reescrita sem a inferência |
| spec-reviewer M5 (redação) | corrigida: criação coberta por CA6 e CA7; extras fora da tabela explicados; `useCrud.ts` com caminho completo |
| spec-reviewer M1 (texto da 4.3 de `add-injury-clearance-flow:243-246` aponta para `useCrud` + `AtletasList`) | **Dispensado nesta change, aguardando aprovação do fundador:** a edição é no `tasks.md` de outra change, que esta spec não altera sem pedido. Recomendação: corrigir a 4.3 para `CoachAthletesPage` + `AtletaDialog` antes de ela começar. |

## Destino dos Minor dos pareceres de `ddaa929f` (rodada 3)

Pareceres: `DoR-spec-reviewer-…-432955e1.md` e `DoR-codex-…-432955e1.md` (`432955e1` = `ddaa929f`). READY dos dois; fundador aceitou e dispensou a escalada a Major dos dois gaps apontados por ambos. Nenhum foi descartado em silêncio.

| Minor | Destino |
|---|---|
| Ambos: falha do `GET` antes do `PUT` em `useCrud.updateAtleta` sem cenário | CA7 cobre; task 2.1 (hook) e 2.3 (integração) com `verify:` |
| Ambos: `falha na base:` da 1.1 não é asserção de defeito | task 1.1 reescrita: separa casos de regressão (passam após implementar a função) dos que provam o defeito, que ficam em 1.2/3.1 |
| spec-reviewer m1 (Riscos sobre E2E) | Riscos corrigido: `lista.spec.ts` roda como ADMIN em `/#/atletas` |
| spec-reviewer m2 (stubs da 3.1) | task 3.1: copiar os stubs de `DataGrid`, `useCoachRoster` e `useOutletContext`, sem mockar `AtletaDialog` |
| spec-reviewer m3 (observar `code`) | CA3/3.1: `describeAthleteSaveError` embrulhado em `vi.fn` (`vi.mock` com `importOriginal`); o teste afirma que recebeu a instância original do `ApiError` |
| Codex 1 ("o `code` não chega") | Problema por tela reescrito: chega e é ignorado no treinador; perde-se no admin |
| Codex 3 (400 em 2.2) | task 2.2 inclui 400 com `fields` e com `message` até o diálogo, sem banner |
| Codex 5 (reprodução manual do 409) | task 5.1: dois atletas de teste com o mesmo e-mail (`unique`, `Atleta.java:46`) |
| spec-reviewer m6 (4.3 de `add-injury-clearance-flow`) | segue **dispensado, aguardando aprovação do fundador** |

## Destino dos Minor dos pareceres de `9d992532` (rodada 4)

Pareceres: `DoR-spec-reviewer-…-9d992532.md` e `DoR-codex-…-9d992532.md`, ambos READY. Nenhum foi descartado em silêncio.

| Minor | Destino |
|---|---|
| Ambos: regra de "falha na base" contradiz a 1.1 | exceção declarada no cabeçalho do `tasks.md` |
| Ambos: spy da 3.1 quebra o arquivo no import | 3.1 dividida: arquivo do `code` separado dos casos do defeito |
| Ambos: local da função | 1.1: arquivo próprio `describeAthleteSaveError.ts` |
| spec-reviewer 4, 5 / Codex 6, 8 | casos novos na 1.1 (body não-objeto, `message`+`fields`, `message` vazia, deduplicação) |
| Codex 3 (3º argumento do `ApiError`) | 1.2 e 3.1: fixtures com texto técnico |
| Codex 4, 5 (3.1: 400 por tela; stub de roster) | 3.1 ampliada |
| Codex 7 (garantia "sem Generic Error") | Abordagem 1 e 1.1: garantia restrita ao texto gerado pelo cliente |
| Codex 9 (`getAtleta`) | 2.3 corrigida para `buscarAtletaPorId` |
| spec-reviewer 9 / 8 / 10 | 2.1 reescrita; CA9 antes de CA10; 4.1 e 4.2 com `page.route` |
| Codex 11 (nome em inglês) | decidido pelo fundador: `describeAthleteSaveError` (OQ8) |
| spec-reviewer 7 (mensagens ecoadas) | dispensado: já aceito em OQ7 por decisão do fundador |
| spec-reviewer 11 (sem pós-deploy) | dispensado: aceitável para S/Fast, métrica sem medição |
| spec-reviewer 6 / Codex 10 (4.3 de `add-injury-clearance-flow`) | segue dispensado, aguardando o fundador |

## Destino dos Minor dos pareceres de `6b6e3ac2` (rodada 5)

Pareceres: `DoR-spec-reviewer-…-6b6e3ac2.md` e `DoR-codex-…-6b6e3ac2.md`, ambos READY. Nenhum foi descartado em silêncio.

| Minor | Destino |
|---|---|
| Ambos: exceção de "falha na base" do arquivo do `code` (3.1) e "base" indefinida | cabeçalho do `tasks.md`: exceção declarada, base = `develop` `9e07606` sem as tasks anteriores, casos de preservação podem passar na base |
| Ambos: nome do helper | renomeado para `describeAthleteSaveError` (decisão do fundador) |
| spec-reviewer 3 (`useCrud` sem task de produção) | 2.1 inclui a alteração do hook |
| spec-reviewer 4 / Codex 6 (rótulo de versão, `Gaps`) | linhas `Gaps` e `Status` atualizadas |
| spec-reviewer 5 (texto repetido na 1.1) | removido |
| Codex 2 (stub do roster) | 3.1: atualização presa ao `fetchRoster` posterior ao salvamento, com verificação da chamada |
| Codex 3 (garantia irrestrita em CA7 e métrica) | CA7 e métrica restritos ao texto gerado pelo cliente |
| Ambos (4.3 de `add-injury-clearance-flow`) | segue dispensado, aguardando o fundador |
| spec-reviewer 6 (OQ7, handoff desatualizado, métrica) | dispensado: já registrados como aceitos |
