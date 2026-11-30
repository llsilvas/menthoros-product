## ADDED Requirements

### Requirement: Gatilhos de proposta de replanejamento

O `ReplanejamentoTriggerService` SHALL avaliar, no encerramento de cada semana, os gatilhos: desvio acumulado acima do limite configurado dentro de uma janela de semanas; lesão registrada; mudança de data ou de meta da prova-alvo.

O gatilho por resultado de prova-teste SHALL entrar somente depois de `add-running-field-tests`, que cria a fonte desse resultado.

Um gatilho acionado SHALL produzir uma proposta de nova versão da temporada como `SugestaoCoach` de um tipo novo em `TipoSugestao`, com a evidência que a originou, as semanas afetadas e os valores propostos calculados pelo motor.

Toda a avaliação SHALL ficar atrás de `season-plan.replanning.enabled` (no épico, `macrociclo.replanejamento.enabled`; default `false`).

A proposta SHALL alterar apenas semanas futuras e SHALL NOT ser aplicada sem decisão do coach.

O desfecho da proposta (aceita, editada, rejeitada) SHALL ser registrado.

#### Scenario: Desvio acumulado
- **WHEN** o atleta fica abaixo do alvo por três semanas consecutivas, acumulando desvio acima do limite
- **THEN** uma proposta de replanejamento é criada com as semanas futuras recalculadas

#### Scenario: Desvio em semana isolada
- **WHEN** o atleta fica abaixo do alvo em uma única semana, dentro do limite acumulado
- **THEN** nenhuma proposta é criada

#### Scenario: Prova-teste realizada (depende de `add-running-field-tests`)
- **WHEN** o resultado de uma prova-teste é registrado
- **THEN** uma proposta é criada com zonas e alvos recalculados a partir do novo resultado

#### Scenario: Mudança de data da prova
- **WHEN** o coach altera a data da prova-alvo
- **THEN** uma proposta é criada com as fases redistribuídas para a nova janela

#### Scenario: Coach rejeita a proposta
- **WHEN** o coach rejeita a proposta de replanejamento
- **THEN** a temporada permanece na versão atual e o desfecho `REJEITADA` é registrado

#### Scenario: Semanas passadas preservadas
- **WHEN** uma proposta de replanejamento é aceita na semana 9 de 18
- **THEN** as semanas 1 a 8 permanecem com os valores da versão anterior
