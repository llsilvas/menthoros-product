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
- **When** o scheduler de retry roda, depois da espera entre tentativas (entrega em 5 a 20 min)
- **Then** a versão aprovada nova é enviada, atualizando o mesmo evento no dispositivo, sem duplicar

#### Scenario: N7n — falha do envio antigo não esgota a revisão
- **Given** o cenário de `N7k`
- **When** o push em andamento falha na última tentativa permitida
- **Then** o treino não fica em erro permanente; fica aguardando reenvio, com as tentativas zeradas

#### Scenario: N7o — conflito no claim ou na marcação
- **Given** um push que começa ou termina enquanto outra escrita no treino é gravada
- **When** o claim ou a marcação do resultado encontra conflito de versão
- **Then** a operação é refeita uma vez e o treino não fica preso em sincronização
- **And** dois conflitos seguidos não interrompem o lote (limite declarado): no claim, o treino fica
  no estado gravado pela escrita concorrente; na marcação, fica em sincronização; nos dois casos, até
  o próximo evento de push

#### Scenario: N7p — revisão que tira o treino do dispositivo
- **Given** o cenário de `N7k`, com a revisão aprovada transformando o treino em descanso
- **When** o scheduler de retry processa o treino
- **Then** o evento antigo é removido do dispositivo

#### Scenario: N7q — treino em revisão preservado na reconciliação
- **Given** um plano com dois treinos no dispositivo, um deles em revisão e já transformado em descanso
- **When** o plano é reprocessado e os órfãos são reconciliados
- **Then** a versão aprovada do treino em revisão continua no dispositivo

#### Scenario: N7r — envio concorrente suspende a reconciliação
- **Given** um lote de push em que algum treino tem outro envio em andamento, esteja ele em revisão ou
  não
- **When** o lote termina
- **Then** nenhum evento é removido do dispositivo naquele lote

#### Scenario: N7s — envio concluído entre a carga do lote e o processamento do treino
- **Given** um lote de push que carregou um treino em revisão ainda sem vínculo com o dispositivo
- **And** um envio concorrente desse treino termina e grava o vínculo antes de o lote processá-lo
- **When** o lote reconcilia os órfãos
- **Then** o treino recém-enviado continua no dispositivo
