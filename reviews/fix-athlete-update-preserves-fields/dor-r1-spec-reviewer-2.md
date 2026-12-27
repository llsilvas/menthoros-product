---
seq: 3
change: fix-athlete-update-preserves-fields
gate: dor
kind: review
round: 1
reviewer: spec-reviewer
verdict: READY
spec_hash: e850d9433f3ad409f6efeaec41b66f9b803e0e13c148119cb8f87b90858428b0
spec_files: proposal.md=ada4521565f8 design.md=ea1e4e18d857 specs/athlete-record-update/spec.md=24f7740f29da
commit: 9ed376b5
date: 2026-12-27
---
**DoR de `fix-athlete-update-preserves-fields`: READY.** Nenhum gap Critical ou Major. Não li `menthoros-product/reviews/` e não editei nada. A verificação foi por leitura de código, sem rodar testes.

Os caminhos abaixo são relativos a `/Users/leandrosilva/dev/workspace/menthoros-workspace/`; "change" é `menthoros-product/openspec/changes/fix-athlete-update-preserves-fields/`.

**Gaps Minor (resolver antes ou durante a implementação)**

1. **Teste que vai quebrar e não está listado.** `apps/menthoros-front/src/pages/atletas/AtletasList.test.tsx:102-110` exige falha no GET anterior ao PUT e que o PUT não saia. A decisão D3 remove esse GET (`useCrud.ts:71`). A task 2.1 (`change/tasks.md:16`) só cita `CoachAthletesPage.test.tsx` e `useCrud.test.ts`. Incluir o arquivo, com autorização para alterar o teste.
2. **`id` no corpo.** `AtletaDialog.tsx:88` põe `id` no payload de edição. "Só o alterado, mais `nome`" (`change/design.md:26`) deve excluí-lo, senão a verificação da task 2.2 fica ambígua.
3. **Convenção de PUT.** `apps/menthoros-backend/CLAUDE.md` define PUT como atualização completa e PATCH como parcial. A change muda isso só neste endpoint e convém registrar a exceção.
4. **Documentação no código.** Ficam desatualizados o comentário "payload traz temLesao inteiro" (`AtletaServiceImpl.java:143`), o JavaDoc (`:112-128`) e os `requiredMode = REQUIRED` de `AtletaInputDto.java:33-49`. A trava `findByIdAndTenantIdForUpdate` (`:144`) deve permanecer.

**Decisões conferidas**

- **D1, ignorar nulos: sustenta.** Hoje `AtletaMapper.java:24-25` não tem estratégia para nulos, e os campos do DTO são tipos de referência.
- **D1, obrigatoriedade só no POST: sustenta.** POST e PUT compartilham `@Valid` (`AtletaController.java:56,76`), e não achei outro consumidor do DTO que acione a validação. O grupo exige `@Validated` no POST, mantendo também o grupo `Default`.
- **D1, retirar a guarda e condicionar a regra de lesão: sustenta.** A guarda está em `AtletaServiceImpl.java:138-140`. `InjuryClearanceRule.java:43-52` de fato limpa a descrição de atleta sem lesão, e a recusa por reporte não visto depende só de `FALSE` explícito (`AtletaServiceImpl.java:149`).
- **D2, dia longo: sustenta.** É uma regra nova, aplicável depois do mapeamento (`:153`). O diálogo já limpa o longão ao desmarcar o dia e exige outro (`AtletaDialog.tsx:119,135`).
- **D3, front: sustenta.** `toPayload` envia tudo (`AtletaDialog.tsx:73-89`). Os dois chamadores mesclam com o atleta carregado (`CoachAthletesPage.tsx:278`, `useCrud.ts:71-81`). O tipo do cliente exige `CreateAtleta` (`AtletasService.ts:38`).
- **Ordem de publicação: sustenta.** O backend atual exige os campos e recusaria o payload parcial (`AtletaInputDto.java:34-52`).

**Não conferido:** a restrição única de e-mail citada na task 1.3 (fora do escopo) e os specs Playwright existentes.

VEREDITO: READY
