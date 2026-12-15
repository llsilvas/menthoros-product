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

#### Scenario: N7c'' — origem preservada quando a prova substitui o treino movido
- **Given** um plano reaberto e um treino aprovado movido do dia A para o dia B
- **When** uma prova é inserida em B no lugar dele, e depois cancelada ou movida, antes da aprovação
- **Then** o dia A continua aparecendo como em revisão

#### Scenario: N7c3 — treino criado na reabertura não gera origem
- **Given** um plano reaberto e um treino criado pelo treinador depois da reabertura
- **When** o treinador move esse treino de dia
- **Then** só o dia de destino aparece como em revisão; nenhum dia de origem

#### Scenario: D1-sel — selo em dia com outro treino visível
- **Given** um dia com um treino aprovado visível que é origem ou destino de outro treino em revisão
- **When** o atleta consulta o plano
- **Then** o dia mostra o selo de revisão junto do treino visível

## Requirement: Volumes do plano mostram o que está publicado

Enquanto o plano estiver em revisão, os volumes planejado e alvo exibidos ao atleta NÃO DEVEM refletir
escrita oculta, e DEVEM refletir escrita publicada.

#### Scenario: N7m — volume semanal durante a revisão
- **Given** um plano reaberto e a distância de um treino alterada pelo treinador
- **When** o atleta consulta o plano
- **Then** os volumes planejado e alvo exibidos são os da última aprovação
- **When** o treinador aprova o plano
- **Then** os volumes exibidos passam a ser os novos

#### Scenario: N7m'' — edição oculta substituída por prova
- **Given** um plano reaberto, a distância de um treino aumentada pelo treinador (oculta) e uma prova inserida na data desse treino, substituindo-o
- **When** o atleta consulta o plano
- **Then** o volume planejado exibido é o total publicado: o aprovado menos o treino removido mais a prova

#### Scenario: N7m3 — prova que entra, sai ou muda de distância move planejado e alvo juntos
- **Given** um plano aprovado, reaberto, com um treino em revisão por edição de distância
- **When** uma prova é inserida na semana, removida ou tem a distância alterada
- **Then** o volume planejado e o volume alvo gravados ficam iguais
- **And** o atleta vê planejado e alvo iguais entre si, sem a edição de distância em revisão

#### Scenario: N7m3b — treino pendente removido pela inserção da prova
- **Given** um plano reaberto com um treino aprovado e editado em revisão no dia da prova
- **When** a prova é inserida no lugar dele
- **Then** os volumes exibidos ao atleta não incluem a distância editada que saiu junto com o treino
- **And** depois da aprovação, planejado e alvo coincidem

#### Scenario: N7m' — escrita publicada entra no volume aprovado
- **Given** um plano aprovado com um treino editado pelo treinador (publicado na hora)
- **And** o plano é reaberto por prova, com o treino `PROVA` inserido
- **When** o atleta consulta o plano
- **Then** o volume planejado exibido inclui a edição publicada e o treino `PROVA`
- **And** o volume alvo exibido também inclui a edição publicada e a prova (o alvo é igual ao planejado)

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
