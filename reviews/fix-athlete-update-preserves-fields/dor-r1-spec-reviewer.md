---
seq: 2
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
**Re-revisão DoR: `fix-athlete-update-preserves-fields`.** Nenhum gap Critical ou Major. Não li `menthoros-product/reviews/`. Os caminhos `back/` e `front/` abaixo são relativos a `apps/menthoros-backend/src/main/java/br/com/menthoros/backend/` e `apps/menthoros-front/src/`, dentro de `/Users/leandrosilva/dev/workspace/menthoros-workspace/`.

**Minor (tratar antes ou durante a implementação)**

1. **Descrição enviada com a caixa desmarcada** (`design.md:26-28`). O treinador marca a lesão, digita, desmarca e salva. `temLesao` não mudou, mas `descricaoLesao` difere do inicial e seria enviada. Se o atleta registrou lesão nesse intervalo, o texto digitado substitui o dele (`InjuryClearanceRule.java:43` retorna sem corrigir). O campo apenas fica oculto e mantém o valor (`front/components/features/atleta/AtletaDialog.tsx:293-298`). Correção: só enviar a descrição com a caixa marcada, e testar essa sequência.
2. **E-mail vazio e unicidade** (CA5, `proposal.md:30-31`). A coluna é UNIQUE (`V1__Initial_schema_and_extensions.sql:25`, `V6__Add_atleta_physiological_fields.sql:18`), e não achei normalização de `""` para nulo. O segundo atleta com e-mail `""` deve falhar por violação de constraint (não testado). O defeito é anterior e a change reduz a exposição, mas vale registrá-lo.
3. **E2E ausente nos gates** (`tasks.md:3`). A change altera o payload entre front e API, e o `CLAUDE.md` do front pede E2E nesse caso. Acrescentar o spec ou registrar o motivo de não fazer.
4. **CA2 nos dois chamadores** (`tasks.md:7`). `CoachAthletesPage.test.tsx:61` troca o diálogo por mock. Garantir asserção do corpo do `PUT` em `CoachAthletesPage` e em `useCrud`. Em `useCrud.ts:71-79`, saem também o GET prévio e os defaults, e o caso "falha no GET anterior" (`useCrud.test.ts:33`) deixa de existir.
5. **Validação pós-deploy** (`tasks.md:11`). V1 não tem responsável nem prazo.

**Decisões conferidas no código**

| Decisão | Resultado |
|---|---|
| `updateEntity` sem estratégia de nulos sobrescreve campos (`AtletaMapper.java:24-25`) | sustenta |
| Diálogo e chamadores reenviam o registro inteiro (`AtletaDialog.tsx:73-89`, `CoachAthletesPage.tsx:278`, `useCrud.ts:71-81`) | sustenta |
| A conclusão do onboarding grava lesão sem evento (`OnboardingServiceImpl.java:316-320`) | sustenta |
| A regra limpa a descrição sem lesão ativa, logo a chamada precisa ser condicionada (`InjuryClearanceRule.java:42-53`, `AtletaServiceImpl.java:154`) | sustenta |
| A guarda pode sair: a liberação exige `Boolean.FALSE` explícito (`AtletaServiceImpl.java:149`) e a leitura já usa trava (`:144`) | sustenta |
| Obrigatoriedade só na criação (`AtletaInputDto.java:34-52`) | sustenta. O `POST` precisará acionar o grupo no controller (`AtletaController.java:56`) |
| `""` explícito continua gravado. A coerção para nulo vale só para enums (`JacksonConfig.java:37-38`) | sustenta |
| Os testes do comportamento antigo estão previstos (`AtletaServiceImplTest.java:254`, `AtletaMapperTest.java:90-97`) | sustenta |

Não conferi o conteúdo de `AtletaPorIdContratoTest`, e não executei nenhum teste.

VEREDITO: READY
