---
seq: 16
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 9
reviewer: spec-reviewer
verdict: READY
spec_hash: 1d9e001c96b94a7d342e87daceacfc5958e772d56d2d5940d446cb6cab7d04a9
spec_files: proposal.md=7eda9d15fc3f design.md=ec2d022c3182 specs/athlete-minimum-registration/spec.md=bf97d8c80347
commit: e44ebbae
date: 2026-12-27
---
**DoR `add-athlete-minimum-registration`: READY.** Não há Critical nem Major. Passei do limite de 500 palavras para responder todas as perguntas das lentes. Não li `reviews/`. Os dois repos estão em `develop`, mas não conferi os SHAs `d041b35`/`98b594f`.

## Lacunas (todas Minor)

1. **D6, `design.md:65`:** peso ou altura vazios viram `0`, não `NaN` (`AtletaDialog.tsx:54,79-80`). Seguir a lista ao pé da letra envia `0` e o backend responde 400. Omitir pelo campo vazio do formulário.
2. **D2, `design.md:26-27`:** "como o reporte de lesão" só vale para encerrar o pedido. `report()` não substitui a descrição de lesão ativa (`InjuryClearanceServiceImpl.java:70-80`). A liberação substituiria o texto sem registrar o anterior. Confirmar.
3. **D4, `design.md:47-48`:** nesta change sozinha, o atleta pode concluir de novo e sobrescrever a edição do treinador. O 409 só vem na `self-completion`; anotar a dependência.
4. **D4:** usuário com papéis de atleta e treinador precisa de `chamadorEhCoach=false` também no `toDraftInput`, senão o rascunho sai `preenchido_por_coach=true`.
5. **D2, `design.md:23-24`:** frase truncada e repetida sobre o 422.

## Lentes
Todas se aplicam. Os arquivos abaixo são do backend, salvo indicação.

- **L1.1** `AtletaServiceImpl:133` (PUT) e `:187` (delete), `OnboardingServiceImpl:267`. `createAtleta:98-110` usa só a transação do `save`. A liberação é nova, "na transação" (D1).
- **L1.2** `montarContexto` é `@Transactional` (`:117`) e `registrarLiberacaoPeloCadastro` é `MANDATORY` (`:167`).
- **L1.3** Só o ledger no delete (`REQUIRES_NEW`, `:207`).
- **L1.4** Não conferido.
- **L2.1** Escritores de `Atleta`, todos cobertos:
  - criação `AtletaServiceImpl:109`;
  - PUT `:165` e delete `:203`;
  - onboarding `:322`;
  - lesão `:76` e `:127`;
  - `UsuarioSyncServiceImpl:166`;
  - `AthleteInviteServiceImpl:262`.
- **L2.2** Os updates travam a linha (`:144`, `:197`, `:285`, `:160`, `:258`), sem `@Version`.
- **L2.3** Há `lockRow` e `refresh` onde o atleta já está carregado.
- **L2.4** Com as travas, não.
- **L2.5** A geração em voo não revalida; a pendência nunca reabre.
- **L2.6** Corrida em Postgres na task 1.5; topologia não conferida.
- **L3.1** Carteira, perfil, geração, prompt e fila de atenção (task 1.7).
- **L3.2** Não encontrei filtro que esconda o pendente; queries não auditadas.
- **L3.3** Atletas anteriores à regra e inativos têm regra própria.
- **L3.4** Não se aplica.
- **L3.5** Delete, PUT e lesão tratados.
- **L3.6** Contagem de consultas na task 1.3.
- **L3.7** `descricaoLesao` tem limite de 1000; neutralização no prompt não conferida.
- **L4.1** Delete transacional (`:187-208`).
- **L4.2** O texto é anulado (`:201-204`); a liberação em inativo dá 404.
- **L4.3** Gate de consentimento não conferido.
- **L5.1** 422, 404, 403 e 409 definidos.
- **L5.2** O 409 é genérico (`GlobalExceptionHandler:215-224`).
- **L5.3** Não conferido.
- **L5.4** Repetir `false` é inócuo; repetir `true` regrava.
- **L5.5** 403 para outro tenant (`TenantValidationAspect:96`); ausente não conferido.
- **L5.6** Capability nova; `openspec/specs/` não conferido.
- **L5.7** O motivo do lote chega à tela (`planGenerationStore.ts:188-202`, `BatchPlanDialog.tsx:245`).
- **L6.1** A origem do timestamp não é dita; a ordem não depende dela.
- **L6.2** Não há janela no código.
- **L6.3** Não há prazo.
- **L7.1** Link antigo da rota removida não conferido.
- **L7.2** Não conferido.
- **L7.3** A página de onboarding é import estático (front `App.tsx:39`).
- **L7.4** Não há decisão sobre biblioteca.
- **L8.1** Termos definidos em D1.
- **L8.2** Tasks com nível e comandos; fixtures não detalhadas.
- **L8.3** Os CAs medem efeito.
- **L8.4** Não conferido.
- **L8.5** CA7, CA15 e CA17 cobrem ordens.
- **L8.6** E2E com API simulada; porta não conferida.
- **L8.7** Consistentes, salvo as lacunas acima.
- **L8.8** V1 a V3 têm dono e prazo.
- **L9.1** Trilha Full, já dividida em duas changes.
- **L9.2** A irmã é sequenciada por DEC-11.
- **L9.3** A última migration é `V128`, logo `V129`.
- **L9.4** Limitações descritas.

## Decisões conferidas
**Sustentam:**
- obrigatoriedades do `AtletaInputDto`;
- recusa do lote genérica e contando para o corte (`BatchPlanProcessor:182-188`);
- `validarEstadoAtleta` como ponto de recusa;
- recusa por `updatedAt` (`:296-303`);
- cópia de campos nulos na conclusão (`:305-321`);
- escrita no onboarding aberta ao treinador;
- `idade` como `int`;
- 409 de e-mail;
- PUT só com o alterado (CA14, `AtletaDialog.tsx:100-110`).

**Não sustenta em parte:** a analogia com o reporte de lesão (lacuna 2).

**Não conferidas:** `objetivo NOT NULL` em produção, planos nascerem só no persister e a temporada não criar treino.

Arquivos em `/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/add-athlete-minimum-registration/`.

VEREDITO: READY
