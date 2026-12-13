# Spec delta: athlete-plan-visibility

> Acrescenta ao comportamento de plano reaberto de `add-reopened-plan-workout-freeze` as superfícies
> derivadas: dia de origem de treino movido, volumes do plano e análise do treino executado.
> "Treino em revisão" tem a definição daquela change.

## Requirement: Treino movido marca as duas datas

#### Scenario: N7c' — treino movido marca as duas datas
- **Given** um plano reaberto e um treino aprovado movido pelo treinador de uma data para outra
- **When** o atleta consulta o plano
- **Then** a data de origem e a data de destino aparecem como em revisão
- **When** o treinador move o mesmo treino de novo
- **Then** a data de origem continua sendo a data aprovada

## Requirement: Volumes do plano mostram o que está publicado

Enquanto o plano estiver em revisão, os volumes planejado e alvo exibidos ao atleta NÃO DEVEM refletir
escrita oculta, e DEVEM refletir escrita publicada.

#### Scenario: N7m — volume semanal durante a revisão
- **Given** um plano reaberto e a distância de um treino alterada pelo treinador
- **When** o atleta consulta o plano
- **Then** os volumes planejado e alvo exibidos são os da última aprovação
- **When** o treinador aprova o plano
- **Then** os volumes exibidos passam a ser os novos

#### Scenario: N7m' — escrita publicada entra no volume aprovado
- **Given** um plano aprovado com um treino editado pelo treinador (publicado na hora)
- **And** o plano é reaberto por prova, com o treino `PROVA` inserido
- **When** o atleta consulta o plano
- **Then** os volumes exibidos incluem a edição publicada e o treino `PROVA`

## Requirement: Análise do treino executado não revela prescrição em revisão

#### Scenario: N7l — análise de treino executado cujo planejado está em revisão
- **Given** um treino executado vinculado a um treino planejado em revisão
- **When** o atleta abre a análise do treino executado
- **Then** a análise mostra só os dados executados, sem comparação com a prescrição, e indica que a
  prescrição está em revisão
- **When** o treinador aprova o plano
- **Then** a análise volta a comparar com a prescrição aprovada

#### Scenario: N7l' — narrativa gerada durante a revisão
- **Given** um treino executado vinculado a um treino planejado em revisão
- **When** a narrativa da análise é gerada
- **Then** ela não usa a prescrição em revisão
