---
seq: 21
change: add-athlete-minimum-registration
gate: qa
kind: review
round: 1
reviewer: security-reviewer
verdict: não informado
commit: 96df55b
date: 2026-12-28
---
# Revisão de segurança — add-athlete-minimum-registration (backend, d041b35...HEAD)

Base dos caminhos: /Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-add-athlete-minimum-registration/src/main/java/br/com/menthoros/backend/

Resultado: 0 Critical, 1 Important, 3 Minor. Revisão por leitura de código; não executei build nem testes.

## Critical

Nenhum achado.

## Important

### I1. A conclusão do onboarding apaga o histórico de lesão e a data da última lesão
`services/onboarding/impl/OnboardingServiceImpl.java:467-472`

A condição nova acrescenta só `perfil.getTemLesao() != null`. Com a resposta preenchida, os quatro campos são copiados mesmo que os outros três venham nulos. `historicoLesoes` e `dataUltimaLesao` são opcionais no `AtletaOnboardingInputDto` (linhas 41-48).

Cenário:
1. Atleta pendente tem lesão registrada e depois liberada pelo treinador (`PUT` com `temLesao=false`). O `InjuryClearanceRule` grava `dataUltimaLesao = hoje` e a linha `<data> — liberada` em `historicoLesoes`.
2. O atleta conclui o onboarding respondendo `temLesao=false` (ou `true`), sem data nem histórico.
3. Como `primeiraConclusao` é verdadeira e `atleta.temLesao` é falso, `dataUltimaLesao` e `historicoLesoes` viram `null`.

Impacto: perda de dado de saúde sem trilha. `dataUltimaLesao` abre a janela de `RETURN_TO_TRAINING` no `InjuryPolicyResolver`, e os dois campos entram no prompt do plano (`services/prompt/AlertasPromptFormatter.java:325-336`). O atleta recém-liberado pode receber carga como se nunca tivesse se lesionado. Contraria o CA10 ("A conclusão não apaga objetivo, dias, volume nem dados de lesão gravados").

A atribuição incondicional já existia antes do diff; a change promete corrigi-la e não corrigiu nesse ramo. O teste `naoSobrescreveLesaoAtiva` (`OnboardingServiceTest`, cerca da linha 826) cobre só o atleta com lesão ativa, que nem entra no `if`.

Correção: copiar campo a campo, só quando informado.

```java
if (primeiraConclusao && perfil.getTemLesao() != null && !Boolean.TRUE.equals(atleta.getTemLesao())) {
    atleta.setTemLesao(perfil.getTemLesao());
    if (perfil.getDescricaoLesao() != null && !perfil.getDescricaoLesao().isBlank()) atleta.setDescricaoLesao(perfil.getDescricaoLesao());
    if (perfil.getDataUltimaLesao() != null) atleta.setDataUltimaLesao(perfil.getDataUltimaLesao());
    if (perfil.getHistoricoLesoes() != null && !perfil.getHistoricoLesoes().isBlank()) atleta.setHistoricoLesoes(perfil.getHistoricoLesoes());
}
```

Vale decidir se o histórico informado pelo atleta deve ser acrescentado ao gravado, em vez de substituí-lo, e se uma data mais antiga pode sobrescrever uma mais recente. Acrescentar teste: atleta sem lesão ativa, com histórico e data gravados, conclui sem informá-los.

## Minor

### M1. A liberação não registra quem liberou
`services/impl/AtletaServiceImpl.java:183-201`

A liberação é uma declaração de saúde do treinador (`temLesao=false` libera para treino). Grava só `registration_completed_at`, sem autor; o único log (linha 195) sai no caso de substituição de lesão ativa, também sem autor. Depois de um incidente não há como apurar quem liberou pela aplicação (não verifiquei se o log de acesso ou a auditoria da entidade cobrem isso).

Correção: `log.info` estruturado em toda liberação, com atletaId, tenant, `sub` do chamador e o booleano `temLesao`, sem o texto da lesão. Coluna de autor só se o produto pedir.

### M2. O `PUT` aceita e-mail vazio e desfaz a obrigatoriedade do cadastro
`dto/input/AtletaInputDto.java:58-62`

`@NotBlank` vale só no `OnCreate`. No `PUT`, `""` passa por `@Email`, e o `updateEntity` (que ignora apenas `null`) grava o vazio. Como o e-mail é único entre assessorias, o segundo atleta salvo com `""` recebe 409, inclusive em outro tenant. O comportamento do `PUT` é anterior ao diff; o que muda é a regra de e-mail obrigatório.

Correção: `@Pattern(regexp = "(?s).*\\S.*")` no e-mail, sem grupo, como já é feito em `objetivo`. Ausente continua aceito.

### M3. O atleta pode concluir de novo e sobrescrever a edição posterior do treinador (risco já aceito)
`services/onboarding/impl/OnboardingServiceImpl.java:447-463`

Sem a recusa por `updatedAt`, um segundo `POST .../onboarding/concluir` reaplica o rascunho antigo sobre objetivo, dias e volume, e pode zerar `diaPreferidoLongo`. Os campos de lesão ficam protegidos por `primeiraConclusao`. Está nas notas da task 1.6 (o 409 chega com `add-athlete-self-completion`).

Ação: nenhuma nesta change, desde que as duas sigam para produção na mesma promoção (DEC-11). Se isso mudar, recusar a segunda conclusão aqui.

## Verificado sem achado

- Tenant e IDOR na liberação: `@PreAuthorize(TECNICO/ADMIN)`, `@RequireTenant(0)` e `findByIdAndTenantIdForUpdate` no serviço (`AtletaController.java:60-80`, `AtletaServiceImpl.java:185-188`). Inativo responde 404, então não há regravação de texto de lesão após a anonimização por essa rota.
- Onboarding: `POST` e `concluir` restritos a `hasRole('ATLETA')`, com `chamadorEhCoach=false` fixo, o que força a checagem de posse mesmo para quem também é treinador. `preenchidoPorCoach` vem do servidor. Os `GET` não mudaram.
- Mass assignment: `requiresOnboarding` e `registrationCompletedAt` não existem no DTO de entrada; `createAtleta` força `true`.
- Consulta nova da carteira (`findAtletaIdsComOnboardingConcluido`) filtra por tenant e só recebe ids do próprio roster.
- Caches: a liberação invalida `atletas`, `atletas-list` e `metadados-atleta` com chave por tenant; o `PUT` e a conclusão do onboarding também. Não há `@Cacheable` na carteira.
- Validação da liberação: `temLesao` obrigatório, descrição obrigatória quando `true`, limite de 1000 caracteres, `@Valid` no controller. O handler de 400 devolve só campo e mensagem, sem o valor rejeitado.
- Exposição: mensagens de `CadastroPendenteException` e da liberação contêm só rótulos de campos; os logs novos não levam texto de saúde.
- Lote: o motivo da recusa não carrega PII e a checagem roda antes das demais validações.
- Migration V129: sem SQL dinâmico; o `DELETE` é restrito a rascunhos do treinador não concluídos, conforme DEC-21 (irreversível, documentado).
- Segredos, CORS, headers e JWT: o diff não toca.
