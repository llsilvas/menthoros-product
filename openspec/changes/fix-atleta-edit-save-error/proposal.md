# fix-atleta-edit-save-error — Erro ao salvar edição de atleta não some junto com o diálogo

**Tamanho:** S · **Trilha:** Fast
**Iniciativa:** nenhuma — correção de defeito já na develop, sem iniciativa auditada
**Gaps:** nenhum
**Evidências:** HND-erro-edicao-atleta-20261218 (menthoros-brain/10-Product/Engineering Handoffs/sem-iniciativa/HND-erro-edicao-atleta-20261218.md)
**Interação:** a task 4.3 de `add-injury-clearance-flow` (409 `LESAO_REPORTADA_NAO_VISTA` no `AtletaDialog`) depende desta change e não deve reimplementar o tratamento do erro de salvamento: ela só acrescenta a escolha do texto pelo `code` sobre o caminho que esta change deixa pronto. O helper desta change preserva `ApiError.body.code` acessível.
**Status:** proposta
**Criado:** 2026-12-18
**IMPLEMENTATION_AUTHORIZATION:** NOT_GRANTED

Por que S/Fast: só `apps/menthoros-front`, nenhum contrato de API ou schema muda, sem risco de segurança ou multi-tenancy
(a mensagem exibida já é devolvida pelo servidor hoje).

## Problema

Em `/atletas`, ao editar um atleta e o servidor recusar o salvamento (ex.: 409), o diálogo fecha e nenhuma mensagem
aparece. O treinador perde o que digitou sem saber que nada foi gravado.

## Conferência no HEAD (2026-12-18)

Front `develop @9e07606`, backend `develop @20fa9c7` — os mesmos commits citados no handoff; todos os fatos de código
do handoff foram reconferidos e **continuam válidos**, com estas precisões:

| Fato do handoff | Resultado | Onde (HEAD) |
|---|---|---|
| `updateAtleta` captura o erro e o guarda no estado, sem relançar | confirmado | `src/hooks/features/useCrud.ts:85-91` (idem `createAtleta` :61-67 e `deleteAtleta` :99-105) |
| `handleSave` fecha o diálogo sem condicionar ao resultado | confirmado | `src/pages/atletas/AtletasList.tsx:146-153` |
| O diálogo tem área de erro de salvamento, só acionada se `onSave` rejeitar | confirmado | `src/components/features/atleta/AtletaDialog.tsx` — `try { await onSave(...); onClose() } catch { setSubmitError(...) }` e `<Alert>` em `{submitError && ...}` |
| 409 do backend traz `message` em linguagem de produto | confirmado | `GlobalExceptionHandler.java:100-130,213-221` (`OptimisticLock*`, `DuplicateResourceException`, `DataIntegrityViolation`) |
| Cliente não mapeia 409 e monta "Generic Error: ..." | confirmado | `src/api/core/request.ts:269-282`; `AtletasService.atualizarAtleta` mapeia só 400 e 404 |

Precisões que mudam o desenho (não estão no handoff):

1. O 400 **está** mapeado, mas para o texto genérico `Dados inválidos` (`AtletasService.atualizarAtleta`). Só relançar o
   erro resolveria o 409 ("Generic Error..." apareceria), mas **não** o A5: a mensagem do servidor precisa ser lida de
   `ApiError.body.message`, para qualquer status.
2. `ApiError` já carrega `status` e `body` (`src/api/core/ApiError.ts`), e existe precedente do padrão
   "mensagem do backend ou texto padrão" em `src/features/coach/adapters/seasonPlanError.ts`.
3. O formulário só será preservado enquanto o diálogo ficar montado e `atleta` não mudar: hoje `AtletaDialog` reinicia o
   estado em `useEffect([atleta, open])`. Na falha nada recarrega a lista, então a referência de `atleta` não muda.
4. Além do banner da própria listagem (`AtletasList.tsx` renderiza `error` do hook), a falha também aparece **atrás** do
   modal. Ver Abordagem.

## Abordagem (mínima)

1. `useCrud.updateAtleta` passa a **relançar** o erro (depois de ou em vez de guardá-lo no estado — ver decisão abaixo),
   para que `handleSave` não chegue ao `handleCloseDialog()` e o `catch` do `AtletaDialog` assuma.
2. A mensagem mostrada é a `message` do corpo da resposta quando existir (`ApiError.body.message` string), com texto
   padrão ("Não foi possível salvar o atleta.") caso contrário. Reutilizar/generalizar o padrão de `seasonPlanError`
   em vez de criar um segundo helper com a mesma lógica.
3. Decisão de implementação: na falha do salvamento, o erro vai **só para o diálogo**; o banner da listagem não é
   preenchido por ele (evita mensagem duplicada atrás do modal e banner que sobra após o treinador cancelar).
4. Fora disso nada muda: backend, contrato, `request.ts` (cliente curado), `deleteAtleta`, outros diálogos.

## Critérios de aceite

CA1–CA5 vêm do handoff (seção 4: A1–A5); CA6 vem da decisão do fundador sobre a criação. Cada um e é verificável por teste. Cenários com resposta HTTP simulada na camada do
serviço (`AtletasService`), exercitando `useCrud` + `AtletasList` + `AtletaDialog` juntos.

- **CA1 (A1)** — Given um atleta em edição, When o servidor responde 409 ao salvar, Then o diálogo permanece aberto e os
  campos mantêm os valores digitados.
- **CA2 (A2)** — Given a resposta 409 com `message: "Conflito de edição concorrente. Recarregue e tente novamente."`,
  When o treinador vê a recusa, Then o diálogo exibe essa mensagem e **não** exibe texto contendo "Generic Error".
- **CA3 (A3)** — Given uma recusa já exibida, When o treinador corrige e salva com sucesso, Then o diálogo fecha;
  and When em vez disso clica em Cancelar, Then o diálogo fecha sem gravar. Ao digitar, a mensagem de erro some
  (comportamento já existente de `limparErro`, deve ser preservado).
- **CA4 (A4)** — Given um salvamento bem-sucedido, When o servidor responde 2xx, Then o diálogo fecha e a lista mostra o
  valor alterado.
- **CA6 (criação)** — Given o diálogo em modo de criação, When o servidor recusa o salvamento (409 ou 400 com `message`), Then o diálogo permanece aberto com os valores preservados e mostra a `message` do servidor; When o salvamento tem sucesso, Then o diálogo fecha e o novo atleta aparece na lista.
- **CA5 (A5)** — Given resposta 400 (ou outro status de recusa) com `message` no corpo, When o treinador salva, Then o
  diálogo permanece aberto e mostra essa `message` — não o texto genérico "Dados inválidos" do mapa de erros.

## Métrica de sucesso

Nenhuma recusa de salvamento de edição termina com diálogo fechado sem mensagem legível. Verificação: testes de CA1–CA5
e conferência manual em `/atletas` com 409 provocado. Frequência de recusas em produção **não é mensurável hoje** (sem
telemetria de erro de formulário) — não faz parte da métrica; ver Open Questions.
Ligação com a rotina do treinador: exception-first coaching — a recusa precisa estar visível onde ele age, sem
retrabalho de redigitar o cadastro.

## Fora de escopo

Redesenho do tratamento de erros do app; backend e contrato de atualização de atleta; telemetria; `deleteAtleta`;
mapear 409 no `AtletasService`/cliente curado.

## Open Questions & Assumptions

Não são critérios de aceite.

1. **Criação de atleta — decidido (fundador, 2026-12-18): incluir.** `createAtleta` recebe a mesma mudança de `updateAtleta`; coberto por CA6.
2. **Texto próprio por motivo de recusa — decidido (fundador, 2026-12-18): nenhum.** Vale a `message` do servidor. (A task 4.3 de `add-injury-clearance-flow` escolhe o texto pelo `code` só para o 409 `LESAO_REPORTADA_NAO_VISTA`; isso é daquela change.)
3. **Telemetria/registro de recusas** (engenharia): não existe; aberta, sem tarefa nesta change.
4. **Formato do corpo do 400** de validação: o handoff só garante `message` para 409. Assumido que o 400 de
   `atualizarAtleta` também traz `message` string — **a verificar na task 1.1**; se vier apenas lista de erros por
   campo, a regra de CA5 precisa de um segundo formato de mensagem (volta ao fundador, não se inventa texto).
5. **Falha pós-gravação:** `updateAtleta` faz `GET` antes do `PUT` e `loadAtletas()` depois dentro do mesmo `try`. Se só
   o recarregamento falhar, o atleta já foi gravado e o diálogo passaria a mostrar "erro ao salvar". Premissa: caso raro,
   aceito nesta change; registrar na task 1.2 qual mensagem aparece.
6. **Hipótese não medida:** frequência de 409 na edição. O `GET` imediatamente antes do `PUT` em `updateAtleta` sugere
   que o conflito de versão é raro; o 409 de `DuplicateResource`/`DataIntegrity` é o caso mais provável. Não altera o
   escopo.

## Riscos

- Mudar `updateAtleta` para relançar afeta qualquer outro consumidor. Verificado: `useCrud` só é usado por
  `AtletasList.tsx` (`grep` no HEAD).
- E2E: o CLAUDE do front trata entrada de dados que alimenta o motor como fluxo crítico. Há specs em
  `tests/e2e/atletas/` (`editar-data-nascimento.spec.ts`, `lista.spec.ts`); a task 2.2 decide se estende um deles ou
  registra o adiamento com motivo.
