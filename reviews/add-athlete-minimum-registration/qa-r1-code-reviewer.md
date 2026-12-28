---
seq: 20
change: add-athlete-minimum-registration
gate: qa
kind: review
round: 1
reviewer: code-reviewer
verdict: não informado
commit: 96df55b
date: 2026-12-28
---
# Revisão — add-athlete-minimum-registration (backend, `d041b35...HEAD`)

**Resultado:** nenhum Critical, 2 Important, 6 Minor. Revisão estática: não rodei `./mvnw verify` nem os testes.

Raiz dos caminhos: `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-add-athlete-minimum-registration`. Abreviações: `main/` = `src/main/java/br/com/menthoros/backend/`, `test/` = `src/test/java/br/com/menthoros/backend/`.

## Critical

Nenhum.

## Important

### I1. CA7 não tem teste: o encerramento pela edição e pela conclusão pode sumir com tudo verde
`main/services/impl/AtletaServiceImpl.java:172` e `main/services/onboarding/impl/OnboardingServiceImpl.java:333`

São os dois caminhos que tiram o atleta da pendência sem a liberação manual.
- `OnboardingServiceTest` injeta `mock(CadastroAtletaService.class)` inline no construtor e nunca o verifica.
- `AtletaServiceImplTest` só verifica `encerrarSePronto(atleta, true)`, que é a liberação (`test/services/impl/AtletaServiceImplTest.java`, `liberacaoSemLesaoPreservaLesaoAtiva`). Não há `verify(..., false)` para o `PUT`.
- `CadastroMinimoConsumidoresIT.liberacaoContraConclusao` conclui depois de a liberação já ter gravado `registration_completed_at`, então não exercita a linha 333.
- `CadastroAtletaServiceTest` testa o método isolado, não a fiação.

Cenário: alguém remove a linha 333 ou a 172. Todo atleta que completar o onboarding (ou tiver o cadastro completado depois) fica bloqueado para geração, e a suíte não acusa. A task 1.3 pede "testes de service por caminho e ordem".

**Correção:** um IT com o serviço real para as duas ordens: (a) sete campos preenchidos, depois `concluirOnboarding(..., false, ...)`; (b) conclusão primeiro, depois o `updateAtleta` que completa o conjunto. Assertar `registrationCompletedAt` não nulo nas duas. Incluir o CA8: apagar o dia longo depois e conferir que o atleta não volta a pendente.

### I2. Reconcluir o onboarding reverte edições do treinador (depende de subir junto com a próxima change)
`main/services/onboarding/impl/OnboardingServiceImpl.java:301-319`

A recusa por `updatedAt` saiu e a conclusão de um perfil já `COMPLETO` continua aceita.

Cenário:
1. O atleta conclui com objetivo "10 km" e dias SEG/QUA.
2. O treinador muda pelo `PUT` para "meia maratona", dias TER/QUI/SAB e dia longo SAB.
3. Um novo `POST .../onboarding/concluir`, sem resalvar o rascunho (reenvio, aba antiga, clique repetido), regrava "10 km" e SEG/QUA e anula o dia longo.

Isso contraria o D4 ("depois da conclusão, a edição do treinador vale como qualquer outra"). O `tasks.md` (nota 1.6) aceita que o atleta possa concluir de novo até o 409 de `add-athlete-self-completion`, mas não registra a perda das edições. Vale também para perfis `COMPLETO` antigos preenchidos pelo treinador, que a V129 preserva.

**Correção:** aplicar objetivo, dias e volume só quando `primeiraConclusao`, ou recusar a reconclusão já nesta change. Se ficar como está, tratar DEC-11 como gate explícito da promoção `develop -> main`.

## Minor

### M1. Recusa esperada por cadastro pendente é logada como ERROR
`main/services/impl/PlanoServiceImpl.java:165`

`CadastroPendenteException` estende `DomainRuleViolationException` e cai no catch que chama `falhar(...)`, ou seja, `log.error`. O D3 e o `BatchPlanProcessor` a tratam como resultado de negócio. Um lote com N pendentes gera N linhas de ERROR, o que polui alerta.
**Correção:** um `catch (CadastroPendenteException e) { throw e; }` antes, ou log em `info`.

### M2. JavaDoc do contrato ainda descreve o 409 removido
`main/services/onboarding/OnboardingService.java:78-80`, `:119-128` e `:143`

A interface promete `DomainConflictException` quando o `Atleta` foi editado depois do rascunho e o acesso de `TECNICO`/`ADMIN` como proxy. Nenhum dos dois vale mais na escrita.
**Correção:** reescrever o trecho conforme DEC-17 e DEC-20. O parâmetro `chamadorEhCoach` de `salvarRascunho` e `concluirOnboarding` agora é sempre `false` em produção (`main/controller/OnboardingController.java:64-65,109`); removê-lo fecha a possibilidade de um chamador futuro pular a checagem de posse.

### M3. O teste de corrida usa o caminho de treinador, que deixou de existir
`test/services/CadastroMinimoConsumidoresIT.java:176`

`concluirOnboarding(..., true, ...)` pula `validarPosseOuCoach`. No caminho de produção (`false`), o `Atleta` já entra no contexto antes da trava, e é essa a razão do `lockRow` + `refresh`. O teste passaria mesmo se o `refresh` fosse removido para o chamador atleta.
**Correção:** rodar a conclusão com `false` e o principal do atleta configurado.

### M4. CA11 (403 para `TECNICO`/`ADMIN`) é verificado só por reflexão
`test/controller/OnboardingControllerTest.java:150`

O teste compara o texto do `@PreAuthorize` e não prova que a cadeia de segurança responde 403.
**Correção:** seguir o padrão de `AtletaControllerLiberacaoTest` (`AuthWebMvcTestConfig` com `tecnicoJwt()` e `adminJwt()`) para o `POST` de rascunho e o de conclusão.

### M5. Liberação sem lesão não deixa rastro de log
`main/services/impl/AtletaServiceImpl.java:185-201`

É uma decisão do treinador com efeito de saúde ("não há lesão"), e só há log quando substitui uma lesão ativa. `registration_completed_at` não distingue liberação de onboarding.
**Correção:** `log.info("Atleta liberado para treino: atletaId={}, temLesao={}", ...)`, sem a descrição.

### M6. Dia longo anulado pela conclusão vira "SABADO" no prompt
`main/services/prompt/PlanoTreinoPromptBuilder.java:470-471` (código anterior), alcançado agora por `OnboardingServiceImpl.java:312-315`

Atleta anterior à regra (não bloqueado) conclui com dias SEG/QUA tendo dia longo SAB: o campo é anulado e o prompt informa "SABADO" como dia preferido, fora dos dias disponíveis. O `PUT` já tinha esse efeito.
**Correção:** quando nulo, escrever "Não definido", como em `MetricasPromptFormatter.java:96`.

## Conferido sem achado

- **Multi-tenant:** a query nova tem predicado de tenant; `release` tem `@RequireTenant` e usa `findByIdAndTenantIdForUpdate`; o lote continua setando e limpando o `TenantContext` em cada subtask.
- **Carteira:** uma consulta de onboarding para todos os pendentes; `@BatchSize` cobre os dias disponíveis.
- **Lote:** a recusa não incrementa `falhasConsecutivas` e o motivo chega ao treinador (CA5); acontece antes de qualquer chamada ao modelo.
- **Migration V129:** número livre na base conferida; o `DELETE` cai em cascata em `tb_dias_disponiveis_onboarding` (V65), a única FK encontrada para a tabela.
- **Liberação:** pendente com campo faltando não grava nada; `false` não remove lesão ativa; a descrição cabe na coluna (1000).
- **Outros:** não achei outro escritor dos sete campos que devesse chamar `encerrarSePronto`, nem outra criação de `Atleta` a partir de entrada do usuário.
