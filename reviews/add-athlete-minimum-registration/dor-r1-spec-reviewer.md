---
seq: 2
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 1
reviewer: spec-reviewer
verdict: NOT READY
spec_hash: 2d77c04d769069ee3b35ff854485342e1851d12f4d372f9147e74525862c6bfe
spec_files: proposal.md=82cd4f1852da design.md=d7d7574f0bfa specs/athlete-minimum-registration/spec.md=596e891e9aa0
commit: 47751fe8
date: 2026-12-27
---
**DoR `add-athlete-minimum-registration` (47751fe8): NOT READY.** Há dois Major, ambos no D6 (conflito). Não li `menthoros-product/reviews/` e não editei nada.

Caminhos abreviados: a spec é `menthoros-product/openspec/changes/add-athlete-minimum-registration/`; `BE` é `apps/menthoros-backend/src/main/java/br/com/menthoros/backend/`; `FE` é `apps/menthoros-front/src/`.

## Major

**M1. Segunda conclusão gera 409 falso** (`design.md:78-84`, `design.md:106-109`, `specs/.../spec.md:45-46`)
- `athlete_base` é gravada só quando vazia, e nada a limpa ou renova ao concluir.
- A primeira conclusão altera os próprios dados do atleta (`BE/services/onboarding/impl/OnboardingServiceImpl.java:305-312`). A `version` atual passa a diferir da base.
- Cenário: o atleta conclui, reabre `/athlete/onboarding` e conclui de novo sem ninguém ter editado nada. Recebe `REGISTRATION_CHANGED`, e a tela de conflito não tem diferença do treinador para mostrar.
- O fluxo é alcançável: `proposal.md:66-68`, e D8 cobre explicitamente o onboarding `COMPLETO`.
- Fix: definir o ciclo de vida da base (limpar ou regravar na conclusão) e criar o critério "segunda conclusão sem edição alheia não conflita".

**M2. Rascunho sem base do atleta deixa a edição do treinador ser sobrescrita em silêncio** (`design.md:52`, `design.md:78-80`, `design.md:89-90`)
- A tela mostra os valores do rascunho e só usa `current-data` no que falta. Mesmo assim envia a `version` atual como "a que o atleta viu".
- Cenário: o treinador salva o rascunho como proxy (objetivo X) e depois muda o objetivo do atleta para Y. O atleta abre, vê X, e o salvamento grava como base a `version` de Y. Ao concluir não há conflito, e X sobrescreve Y. Isso viola o CA6.
- O `salvarRascunho` atual é compartilhado entre coach e atleta e regrava todos os campos (`OnboardingServiceImpl.java:207-246`).
- O mesmo vale para rascunho anterior à migration. O primeiro salvamento preenche a base, então a "confirmação uma vez" de `design.md:89-90` não acontece.
- A spec também não diz se o salvamento do proxy grava `athlete_base`.
- Fix: definir quem grava a base, o que acontece com rascunho existente sem base (conflito, ou a tela parte dos valores atuais) e cobrir o caso com teste.

## Minor
1. `design.md:108-110`: não diz se valor anterior nulo conta como divergência. Lido ao pé da letra, todo atleta mínimo que conclui gera aviso. Explicitar que só diverge de valor gravado (CA8 e `spec.md:65` sugerem isso).
2. `design.md:52` diz que o `GET /onboarding` não muda, mas `design.md:55-56` manda o rascunho não devolver nível para `ATLETA`.
3. D3 cria nascimento, sexo, peso, altura, `athlete_base` e `coach_divergences` (com o texto do objetivo) no rascunho. A exclusão só anula os textos de lesão (`BE/services/impl/InjuryClearanceServiceImpl.java:183-187`). Declarar a retenção ou anular os campos novos.
4. `BE/services/prompt/PlanoTreinoPromptBuilder.java:497`: se o treinador preencher objetivo e dias sem nascimento (Q7), a idade entra como "null" no prompt. O risco de `proposal.md:160` só cita a FC máxima. Tratar na varredura da tarefa 1.2.
5. `tasks.md`: os itens 3.x não nomeiam teste para segunda conclusão nem para rascunho do proxy. Os itens 5.5 e 5.4 estão fora de ordem.

## Decisões conferidas no código
| Premissa | Resultado |
|---|---|
| D1: a carteira e a geração podem usar a pendência; hoje a geração falha um campo por vez (`PlanGenerationContextLoader.java:233-253`) | sustenta |
| D2: e-mail, `objetivo`, nível e dias no contrato atual; `idade` é `int` (`AtletaOutputDto.java:28`); `Integer` nulo não quebra o `EvalPiiRedactor` (`:38-40`) | sustenta |
| D3: `V127` é a última migration; a entidade tem `nullable = false` em `objetivo` (`Atleta.java:59`) | sustenta |
| D5: a conclusão copia nulos e exige só a marca (`OnboardingServiceImpl.java:292-312`) | sustenta |
| D5: rota do atleta e rota do proxy existem (`FE/App.tsx:131,155`) | sustenta |
| D6: o 409 atual compara `updatedAt` com o último salvamento (`:296-303`) | sustenta |
| D6: o desenho novo atende o CA6 sem falso positivo | **não sustenta** (M1, M2) |
| D9: o convite tem `sentAt`, `expiresAt` e invalidação do anterior (`AthleteInviteServiceImpl.java:136-164`) | sustenta |
| D10: o perfil do coach já lê a linha de onboarding (`CoachAthleteProfileServiceImpl.java:226-228`) | sustenta |
| Dependência: não implementada (`AtletaServiceImpl.java:138`), mas sequenciada em `tasks.md:3` | sustenta |

**Não conferido:** o `NOT NULL` de `objetivo` em produção, os contadores de produção, o N+1 da carteira e o fluxo real de convite no Keycloak.

VEREDITO: NOT READY
