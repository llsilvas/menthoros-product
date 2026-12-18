# fix-atleta-edit-save-error — Recusa ao salvar atleta chega ao treinador e ao admin como mensagem legível

**Tamanho:** S · **Trilha:** Fast
**Iniciativa:** nenhuma — correção de defeito já na develop, sem iniciativa auditada
**Gaps:** nenhum
**Evidências:** HND-erro-edicao-atleta-20261218 (menthoros-brain/10-Product/Engineering Handoffs/sem-iniciativa/HND-erro-edicao-atleta-20261218.md); pareceres de DoR da spec `ca957cf2` em menthoros-brain/10-Product/Engineering Workflow/R11-Spec Harness/teste-fora-da-amostra/ (`DoR-spec-reviewer-…-ca957cf2.md`, `DoR-codex-…-ca957cf2.md`)
**Interação:** a task 4.3 de `add-injury-clearance-flow` (409 `LESAO_REPORTADA_NAO_VISTA` no `AtletaDialog`) depende desta change e não deve reimplementar o tratamento do erro de salvamento. O caminho dela é `/coach/athletes` (`CoachAthletesPage.salvarAtleta` + `AtletaDialog`). Esta change deixa pronto o ponto onde ela se encaixa: a função `descreverErroSalvarAtleta` (task 1.1) devolve `{ message, code }`, e o diálogo recebe o `ApiError` original. A 4.3 só acrescenta o texto por `code` ali.
**Status:** proposta (v2, reescrita após DoR NOT READY de `ca957cf2`)
**Criado:** 2026-12-18
**IMPLEMENTATION_AUTHORIZATION:** NOT_GRANTED

Por que S/Fast: só `apps/menthoros-front`, nenhum contrato de API ou schema muda, sem risco de segurança ou multi-tenancy
(a mensagem exibida já é devolvida pelo servidor hoje). Rollback: reverter o commit/PR; nada de contrato, schema ou dado.

## Correção de premissa do handoff

O handoff descreve o problema "na tela /atletas" e a v1 desta spec o atribuiu ao treinador. **Era falso para o treinador.**
`/atletas` (`AtletasList`) só é acessível ao `ADMIN` (`src/App.tsx:102-110`, `RoleRoute allow={['ADMIN']}`, demais papéis
redirecionam para o inbox). O treinador edita em `/coach/athletes`, por `CoachAthletesPage` (`App.tsx:123-128`), que reusa o
mesmo `AtletaDialog` (`CoachAthletesPage.tsx:846-851`). Apontado pelos dois pareceres de DoR de `ca957cf2` (spec-reviewer M1;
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
- O `code` não chega ao diálogo: `ApiError` guarda `body` (`ApiError.ts:12`), mas o diálogo só lê `error.message` (`:154`).

**Admin, `/atletas`** — o diálogo **fecha sem mensagem**: `useCrud.updateAtleta` captura e não relança (`useCrud.ts:85-91`;
idem `createAtleta` `:61-67`) e `AtletasList.handleSave` chama `handleCloseDialog()` sem condicionar (`:146-153`). A área de
erro do diálogo nunca recebe nada.

## Conferências pedidas (registro)

1. **O que o treinador vê hoje num 409 em `/coach/athletes`:** o diálogo aberto, valores preservados, com o `Alert`
   "Generic Error: status: 409; status text: …; body: {…}" (cadeia: `CoachAthletesPage.tsx:268-276` → `AtletasService.ts:48-51`
   sem 409 → `request.ts:264-281` → `AtletaDialog.tsx:153-154,198`). `LESAO_REPORTADA_NAO_VISTA` ainda não existe em nenhum dos
   dois repos (grep); é código futuro da `add-injury-clearance-flow`.
2. **O `GET` que antecede o `PUT` em `updateAtleta` não grava no estado nem reinicia o formulário.** `useCrud.ts:73` guarda o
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

1. **Função pura `descreverErroSalvarAtleta(error)`** (junto do `AtletaDialog`, task 1.1) devolve `{ message: string; code?: string }`:
   - `ApiError` com `body.message` string → `message` = essa string;
   - senão `ApiError` com `body.fields` (objeto) → `Revise os dados informados: <mensagens de fields, sem repetição, separadas por "; ">`;
   - senão (inclui `ApiError` sem corpo útil, 5xx, rede) → `Não foi possível salvar o atleta. Tente novamente.`;
   - `code` = `body.code` quando for string, em qualquer dos casos acima.
   - Nunca devolve texto contendo `Generic Error`.
2. **`AtletaDialog`** passa o erro capturado por essa função (em vez de `error.message`) e mostra `message`. Isso corrige as duas telas
   num ponto só e não exige mexer em `CoachAthletesPage` nem em `AtletasService`/`request.ts` (cliente curado).
3. **`useCrud.updateAtleta` e `createAtleta`** passam a **relançar o erro original, sem embrulhar** (para o `ApiError`, com
   `status` e `body.code`, chegar ao diálogo), recolocam `loading:false` e **não** preenchem o banner da listagem com ele.
   `AtletasList.handleSave` então não chega ao `handleCloseDialog()` na falha. `deleteAtleta` e `loadAtletas` não mudam.
4. Fora disso nada muda: backend, contrato, `request.ts`, `AtletasService`, `CoachAthletesPage`.

## Critérios de aceite

Os de origem do handoff (A1–A5) estão mapeados na tabela; CA7 cobre a criação decidida pelo fundador. Cenários com resposta HTTP
simulada na camada do serviço (`AtletasService`) mais o `ApiError` com `body` no formato real (409 com `message`; 400 com `fields`).

**Treinador (`/coach/athletes`, `CoachAthletesPage` + `AtletaDialog`)**
- **CA1 (A1, A2)** — Given edição de atleta, When o servidor responde 409 com `message: "Conflito de edição concorrente. Recarregue e tente novamente."`, Then o diálogo permanece aberto com os valores digitados e exibe essa mensagem, sem nenhum texto "Generic Error".
- **CA2 (A5)** — Given edição, When o servidor responde 400 com `fields: {pesoKg: "Peso máximo é 300kg", nome: "Nome é obrigatório"}` (sem `message`), Then o diálogo permanece aberto e exibe "Revise os dados informados: Peso máximo é 300kg; Nome é obrigatório" (ordem das chaves do corpo), e não "Dados inválidos". Com 400 que traga `message`, exibe a `message`.
- **CA3 (code)** — Given a recusa com `body.code` (ex.: `code: "LESAO_REPORTADA_NAO_VISTA"`, 409), Then o erro que chega ao `catch` do diálogo é o `ApiError` original (`status` e `body.code` intactos) e `descreverErroSalvarAtleta` devolve esse `code`; a `message` exibida continua sendo a do servidor.
- **CA4 (A3)** — Given uma recusa exibida, When o treinador corrige e salva com sucesso, Then o diálogo fecha; When cancela, Then fecha sem nova chamada de gravação; ao digitar, a mensagem some (`limparErro`, comportamento atual, preservado).
- **CA5 (A4)** — Given salvamento bem-sucedido, Then o diálogo fecha e o roster é recarregado.
- **CA6 (criação)** — Given o diálogo em modo de criação, When o servidor recusa (409 com `message`, 400 com `fields`), Then permanece aberto com os valores e exibe a mensagem pelas regras de CA1/CA2 — inclusive o 409 que hoje aparece como "Atleta já existe".

**Admin (`/atletas`, `AtletasList` + `useCrud`)**
- **CA7 (A1, A2, A5)** — Given edição ou criação, When o servidor recusa (409 com `message`; 400 com `fields` ou `message`), Then o diálogo **permanece aberto** com os valores digitados e exibe a mensagem pelas regras de CA1/CA2, e o banner da listagem **não** mostra esse erro.
- **CA8 (A3, A4)** — Given recusa exibida, When corrige e salva, Then fecha e a lista (sem busca ativa) mostra a alteração; When cancela, Then fecha sem gravar. Salvamento bem-sucedido fecha o diálogo e a lista mostra o atleta criado/alterado (sem busca ativa: com busca, o atleta pode sair da lista legitimamente).
- **CA9 (não regride)** — Given o PUT/POST com sucesso e falha só no `loadAtletas()` seguinte, Then o comportamento atual se mantém: o diálogo fecha e o banner da listagem mostra o erro de carregamento (o dado foi gravado). `loading` volta a `false` em qualquer falha (a lista não fica em spinner).

| Handoff | Critério |
|---|---|
| A1 | CA1, CA7 |
| A2 | CA1, CA7 |
| A3 | CA4, CA8 |
| A4 | CA5, CA8 |
| A5 | CA2, CA7 |

## Métrica de sucesso

Nenhuma recusa de salvamento de atleta, em nenhuma das duas telas, termina com diálogo fechado sem mensagem nem com texto técnico
("Generic Error"). Verificação: testes de CA1–CA9 e conferência manual com 409 e 400 provocados em `/coach/athletes` e `/atletas`.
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
4. **400 de validação — decidido (fundador, 2026-12-18): texto padrão + mensagens de `fields`.** Formato conferido (item 3 das conferências); permite isso sem inventar texto.
5. **Telemetria/registro de recusas** (engenharia): não existe; aberta, sem tarefa nesta change.
6. **Hipótese não medida:** frequência de 409 na edição. O `GET` antes do `PUT` em `updateAtleta` sugere que o conflito de versão é raro; o 409 de `DuplicateResource`/`DataIntegrity` é o mais provável. Não altera o escopo.
7. **Premissa sobre mensagens do servidor:** `DuplicateResourceException` e `IllegalArgumentException` ecoam `ex.getMessage()` (`GlobalExceptionHandler.java:128,338`); o conteúdo dessas mensagens não foi inventariado. Aceito: o handoff e o fundador definem que vale a `message` do servidor.

## Riscos

- `useCrud` só é consumido por `AtletasList.tsx` (grep em `src`), então relançar em `updateAtleta`/`createAtleta` não afeta outras telas.
- `AtletaDialog` é compartilhado pelas duas telas; a mudança nele vale para ambas e é coberta por testes de componente.
- Mudar `error.message` por `descreverErroSalvarAtleta` troca o texto de erros não-`ApiError` (ex.: falha de rede) pelo texto padrão; aceito, é mais legível que o texto cru.
- E2E: criar/editar atleta alimenta o motor (fluxo crítico no CLAUDE do front). Os specs existentes de `tests/e2e/atletas/` rodam em `/coach/athletes` (TECNICO); a task 4 cobre o treinador e decide, com motivo registrado, o E2E do ADMIN.
