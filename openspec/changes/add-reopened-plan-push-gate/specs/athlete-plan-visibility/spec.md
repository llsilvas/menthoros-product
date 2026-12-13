# Spec delta: athlete-plan-visibility

> Acrescenta o push ao dispositivo ao comportamento de plano reaberto criado em
> `add-reopened-plan-workout-freeze`. "Treino em revisão" tem a definição daquela change.

## Requirement: Treino em revisão não vai ao dispositivo

O push ao dispositivo (evento de aprovação, edição ou retry) NÃO DEVE enviar treino em revisão, NÃO
DEVE apagar do dispositivo a versão aprovada anterior, e DEVE entregar a versão aprovada depois da
re-aprovação, mesmo que um envio anterior estivesse em andamento.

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

#### Scenario: N7n — falha do envio antigo não esgota a revisão
- **Given** o cenário de `N7k`
- **When** o push em andamento falha na última tentativa permitida
- **Then** o treino não fica em erro permanente; fica aguardando reenvio, com as tentativas zeradas

#### Scenario: N7o — conflito na marcação
- **Given** um push que termina enquanto outra escrita no treino é gravada
- **When** a marcação do resultado encontra conflito de versão
- **Then** a marcação é refeita e o treino não fica preso em sincronização

#### Scenario: N7p — revisão que tira o treino do dispositivo
- **Given** o cenário de `N7k`, com a revisão aprovada transformando o treino em descanso
- **When** o scheduler de retry processa o treino
- **Then** o evento antigo é removido do dispositivo
