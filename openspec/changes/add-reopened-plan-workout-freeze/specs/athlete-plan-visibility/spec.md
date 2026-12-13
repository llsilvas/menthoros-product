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

#### Scenario: N7c' — treino movido marca as duas datas
- **Given** um plano reaberto e um treino aprovado movido pelo treinador de uma data para outra
- **When** o atleta consulta o plano
- **Then** a data de origem e a data de destino aparecem como em revisão
- **When** o treinador move o mesmo treino de novo
- **Then** a data de origem continua sendo a data aprovada

#### Scenario: N7m — volume semanal durante a revisão
- **Given** um plano reaberto e a distância de um treino alterada pelo treinador
- **When** o atleta consulta o plano
- **Then** o volume planejado exibido é o da última aprovação
- **When** o treinador aprova o plano
- **Then** o volume planejado exibido passa a ser o novo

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

## Requirement: Treino em revisão não vai ao dispositivo

O push ao dispositivo (evento de aprovação, edição ou retry) NÃO DEVE enviar treino em revisão, e NÃO
DEVE apagar do dispositivo a versão aprovada anterior.

#### Scenario: N7g — retry pendente durante a reabertura
- **Given** um treino com push pendente de retry, e o plano reaberto com esse treino editado
- **When** o scheduler de retry roda
- **Then** nada é enviado e o estado de sincronização não muda
- **And** a versão aprovada anterior continua no dispositivo
- **When** o treinador aprova o plano
- **Then** o conteúdo novo é enviado

#### Scenario: N7k — edição aprovada enquanto um envio está em andamento
- **Given** um push do treino já em andamento, com o conteúdo aprovado anterior
- **And** o treinador edita o treino e aprova o plano antes de o push terminar
- **When** o push em andamento termina com sucesso
- **Then** o treino NÃO fica marcado como sincronizado; fica aguardando reenvio, com o vínculo do
  evento preservado
- **When** o scheduler de retry roda
- **Then** a versão aprovada nova é enviada, atualizando o mesmo evento no dispositivo, sem duplicar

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

## Requirement: Análise do treino executado não revela prescrição em revisão

#### Scenario: N7l — análise de treino executado cujo planejado está em revisão
- **Given** um treino executado vinculado a um treino planejado em revisão
- **When** o atleta abre a análise do treino executado
- **Then** a análise mostra só os dados executados, sem comparação com a prescrição, e indica que a
  prescrição está em revisão
- **When** o treinador aprova o plano
- **Then** a análise volta a comparar com a prescrição aprovada

## Requirement: Treino em revisão fora da escrita do atleta

#### Scenario: N7j — escrita por ID e registro manual
- **Given** um treino em revisão
- **When** o atleta marca o treino como perdido por ID, ou registra manualmente um treino da mesma data e tipo
- **Then** a escrita por ID responde o mesmo 404 de ID inexistente, e o registro manual não vincula o treino
