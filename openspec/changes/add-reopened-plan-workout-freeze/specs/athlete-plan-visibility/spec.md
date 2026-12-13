# Spec delta: athlete-plan-visibility

> Acrescenta à capability criada em `fix-athlete-visibility-predicate` o comportamento de plano
> reaberto, sob a opção `B` de `P-01` (fundador, 2026-12-11). "Plano reaberto" = `AGUARDANDO_REVISAO`
> com `motivo_reabertura` preenchido. "Treino em revisão" = treino de plano reaberto criado, editado
> ou movido pelo treinador depois da reabertura e ainda não re-aprovado. `N6` e `N7` são os do
> Engineering Handoff `HND-INI-04-20261210` §7.3; `N7a`–`N7j` são desta change. Push ao dispositivo
> (`N7g`, `N7k`) está em `add-reopened-plan-push-gate`; origem de treino movido, volume e análise
> (`N7c'`, `N7m`, `N7l`) em `add-reopened-plan-derived-views`.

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
- **Then** o treino do dia não é esse treino: responde como dia sem treino, ou com outro treino
  visível da mesma data, se houver
- **And** `proximoTreino` da home não é esse treino
- **And** o plano lista a data como em revisão, sem o conteúdo do treino
- **And** os outros treinos do plano continuam visíveis

#### Scenario: N7a — pular treino em revisão
- **Given** o treino de `N7`
- **When** o atleta envia o pulo
- **Then** se não há outro treino visível na data, a resposta é o erro de domínio de dia sem treino;
  se há, o pulo vale para o treino visível
- **And** `status_treino`, `motivo_pulo` e `pulado_em` do treino em revisão permanecem inalterados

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

#### Scenario: N7d — não regressão de `coach-editar-treino-aprovado`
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

## Requirement: Exclusão recusada em plano reaberto

O treinador NÃO DEVE excluir treino de plano reaberto; DEVE editar.

#### Scenario: N7f — exclusão em plano reaberto
- **Given** um plano reaberto
- **When** o treinador exclui um treino
- **Then** erro de domínio pedindo edição, e o treino permanece
- **And** em plano `AGUARDANDO_REVISAO` nunca aprovado a exclusão continua permitida

## Requirement: Edição e aprovação não deixam treino oculto em plano aprovado

#### Scenario: N7h — edição e aprovação concorrentes
- **Given** uma edição de treino e uma aprovação do mesmo plano reaberto, ao mesmo tempo
- **When** as duas terminam, em qualquer ordem
- **Then** nenhum treino do plano `APROVADO` está em revisão

## Requirement: Treino da prova acompanha a prova

#### Scenario: N7i — prova editada durante a reabertura
- **Given** um plano reaberto com treino `PROVA` vinculado
- **When** o atleta ou o treinador edita a prova sem mudar a data
- **Then** o treino `PROVA` é atualizado e continua visível ao atleta

#### Scenario: N7i' — treinador edita o treino `PROVA` e depois a prova é editada
- **Given** um plano reaberto com treino `PROVA` vinculado
- **When** o treinador edita o treino `PROVA`
- **Then** o treino NÃO entra em revisão e a edição aparece ao atleta
- **When** a prova é editada em seguida
- **Then** o treino `PROVA` é atualizado e continua visível ao atleta

#### Scenario: N7i'' — a exceção é do treino vinculado à prova
- **Given** um plano reaberto e um treino ainda sem marcador
- **When** o treinador converte um treino comum em `PROVA`, ou cria um treino `PROVA` sem prova vinculada
- **Then** o treino entra em revisão
- **When** o treinador converte o treino vinculado à prova em outro tipo
- **Then** o treino entra em revisão

## Requirement: Treino em revisão fora da escrita do atleta

#### Scenario: N7j — escrita por ID e registro manual
- **Given** um treino em revisão
- **When** o atleta marca o treino como perdido por ID, ou registra manualmente um treino da mesma data e tipo
- **Then** a escrita por ID responde o mesmo 404 de ID inexistente, com o mesmo corpo, e o registro manual não vincula o treino
