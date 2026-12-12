# Spec delta: athlete-plan-visibility

> Acrescenta à capability criada em `fix-athlete-visibility-predicate` o comportamento de plano
> reaberto, sob a opção `B` de `P-01` (fundador, 2026-12-11). "Plano reaberto" = `AGUARDANDO_REVISAO`
> com `motivo_reabertura` preenchido. "Treino em revisão" = treino de plano reaberto criado, editado
> ou movido pelo treinador depois da reabertura e ainda não re-aprovado. `N6` e `N7` são os do
> Engineering Handoff `HND-INI-04-20261210` §7.3; `N7a`–`N7e` são desta change.

## Requirement: Treino em revisão não é entregue ao atleta

Enquanto o plano reaberto não for re-aprovado, as superfícies do atleta NÃO DEVEM devolver o conteúdo
de um treino em revisão, nem aceitar escrita do atleta sobre ele. Os demais treinos do plano DEVEM
continuar visíveis.

#### Scenario: N6 — plano reaberto, sem treino alterado
- **Given** um plano reaberto por prova, sem escrita do treinador desde a reabertura
- **Then** todos os treinos continuam visíveis no treino do dia, na home e no plano
- **And** o plano do atleta informa que está em revisão

#### Scenario: N7 — treino editado durante a reabertura
- **Given** um plano reaberto e o treino de hoje editado pelo treinador depois da reabertura
- **When** o atleta consulta treino do dia, home e plano
- **Then** o treino do dia responde como dia sem treino
- **And** `proximoTreino` da home não é esse treino
- **And** o plano lista a data como em revisão, sem o conteúdo do treino
- **And** os outros treinos do plano continuam visíveis

#### Scenario: N7a — pular treino em revisão
- **Given** o treino de `N7`
- **When** o atleta envia o pulo
- **Then** a resposta é o erro de domínio de dia sem treino
- **And** `status_treino`, `motivo_pulo` e `pulado_em` permanecem inalterados

#### Scenario: N7c — treino criado ou movido durante a reabertura
- **Given** um plano reaberto e um treino criado, ou movido de data, pelo treinador depois da reabertura
- **Then** o treino é tratado como em `N7`

## Requirement: Re-aprovação publica a revisão inteira

Aprovar um plano reaberto DEVE tornar visíveis, de uma vez, todos os treinos que estavam em revisão.

#### Scenario: N7b — aprovação depois da edição
- **Given** o treino de `N7`
- **When** o treinador aprova o plano
- **Then** o treino editado é devolvido ao atleta com o conteúdo novo
- **And** nenhum treino do plano permanece em revisão

#### Scenario: N7e — segunda reabertura sem nova edição
- **Given** um plano reaberto, editado, aprovado e reaberto outra vez sem nova escrita
- **Then** nenhum treino do plano está em revisão

## Requirement: Edição em plano aprovado continua publicando na hora

O estado "em revisão" NÃO DEVE se aplicar a edição feita com o plano `APROVADO`.

#### Scenario: N7d — não regressão de `coach-approved-plan-edit`
- **Given** um plano `APROVADO`, não reaberto
- **When** o treinador edita um treino futuro
- **Then** o treino continua visível ao atleta com o conteúdo novo
- **And** o registro de edição pós-aprovação e o reenvio ao dispositivo acontecem como hoje

## Requirement: O treinador vê tudo

A resposta do plano para `TECNICO`/`ADMIN` NÃO DEVE omitir treino em revisão.

#### Scenario: Treinador consulta plano reaberto com treino em revisão
- **Given** o plano de `N7`
- **When** o treinador consulta o plano do atleta
- **Then** o treino editado vem com o conteúdo novo
