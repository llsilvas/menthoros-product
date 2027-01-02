# Spec delta: coach-week-executed-volume

## ADDED Requirements

### Requirement: Atividade fora do plano aparece na semana

A semana vigente do perfil do atleta SHALL mostrar, no dia em que ocorreram, as atividades sem treino
planejado vinculado, com o acesso ao realizado. A ação "É uma prova?" SHALL aparecer só em atividade
conciliada, de 5 km ou mais, que ainda não é prova. Com conciliação pendente, o item SHALL oferecer
"Não era o treino do plano".

#### Scenario: T1 — atividade em dia sem treino
- **GIVEN** uma corrida de 31/12 sem planejado vinculado, na semana de 28/12 a 03/01
- **WHEN** o treinador abre o perfil
- **THEN** a corrida aparece entre os treinos de 30/12 e 02/01, marcada como "Não planejado", com distância, tempo, pace, FC, subida, esforço e fonte

#### Scenario: Atividade confirmada como prova
- **GIVEN** a corrida foi confirmada como prova
- **THEN** ela aparece com o nome da prova, "Prova" e "Realizada", com "Editar prova" e sem "É uma prova?"

#### Scenario: T13 — abaixo de 5 km
- **GIVEN** uma atividade fora do plano de 1,6 km
- **WHEN** o treinador abre a semana ou Treinos recentes
- **THEN** ela aparece como "Não planejado", conta no volume da semana dela e não mostra "É uma prova?"

#### Scenario: Limite do piso
- **GIVEN** duas atividades fora do plano, de 4,96 km e de 5,00 km
- **THEN** só a de 5,00 km mostra "É uma prova?"

#### Scenario: T14 — conciliação pendente
- **GIVEN** uma atividade `AMBIGUO` ou `PENDENTE` de 8 km na semana
- **WHEN** o treinador abre o perfil
- **THEN** ela conta no volume realizado como fora do plano, mostra "Conciliação pendente" e não mostra "É uma prova?"

#### Scenario: Falha ao resolver a conciliação
- **GIVEN** uma atividade com conciliação pendente
- **WHEN** a chamada de "Não era o treino do plano" falha
- **THEN** o item continua pendente e a tela informa o erro

#### Scenario: T15 — treinador resolve a conciliação pendente
- **GIVEN** uma atividade `AMBIGUO` de 8 km
- **WHEN** o treinador toca "Não era o treino do plano"
- **THEN** ela passa a "Não planejado" e mostra "É uma prova?", e o volume realizado não muda

#### Scenario: N4 — cancelada na origem
- **WHEN** a atividade está `CANCELADO`
- **THEN** ela não aparece na semana nem entra na soma

### Requirement: Volume realizado soma tudo que foi corrido

O volume realizado da semana SHALL somar as corridas vinculadas e as fora do plano, com as duas parcelas
visíveis. O volume planejado MUST NOT mudar por causa de atividade fora do plano.

#### Scenario: T2 — soma e arredondamento
- **GIVEN** 11,2 km planejados, 7,0 km vinculados e 15,452 km fora do plano
- **THEN** a tela mostra 22,5 km realizados de 11,2 km, 200% do plano, com 7,0 km no plano e 15,5 km fora dele

#### Scenario: N9 — semana sem volume planejado
- **GIVEN** 0 km planejados e 5 km realizados
- **THEN** a tela mostra 5,0 km realizados, sem percentual

#### Scenario: Plano de semana futura
- **GIVEN** o perfil mostra um plano que ainda não começou
- **THEN** o volume realizado não é mostrado

#### Scenario: Semana sem atividade fora do plano
- **GIVEN** todas as corridas da semana têm treino planejado vinculado
- **THEN** o realizado é a soma dos vinculados e a parcela fora do plano não é mostrada

### Requirement: Alerta de volume com lesão

O sistema SHALL alertar o treinador quando o atleta tem lesão ativa, ou liberada dentro da janela recente do
planner, e o volume realizado passa do planejado acima do limite configurado (padrão 20%). O alerta MUST NOT
ser exposto ao atleta nem alterar o plano.

#### Scenario: T8 — lesão recente acima do limite
- **GIVEN** lesão liberada há 15 dias e semana com 22,452 de 11,2 km
- **THEN** o alerta aparece com acesso à edição do próximo treino pendente

#### Scenario: T12 — lesão ativa sem evento registrado
- **GIVEN** atleta com lesão ativa no cadastro (`tb_atleta.tem_lesao = true`) e nenhum evento em `tb_injury_event`
- **AND** semana com realizado acima do limite
- **THEN** o alerta aparece com o motivo `INJURY_ACTIVE`, sem depender de evento de lesão

#### Scenario: Alerta permanece depois da prova
- **GIVEN** o alerta está visível
- **WHEN** o treinador confirma a corrida como prova
- **THEN** o alerta continua

#### Scenario: T17 — semana seguinte já gerada
- **GIVEN** o alerta da semana de hoje está ativo e o perfil já mostra o plano da semana seguinte
- **WHEN** o treinador abre o perfil
- **THEN** o alerta aparece e diz a que semana se refere

#### Scenario: T19 — depois da virada da semana
- **GIVEN** lesão ativa e a semana de 28/12 a 03/01 acima do limite, com a última atividade fora do plano em 31/12
- **WHEN** o treinador abre o perfil em 06/01
- **THEN** o alerta aparece e cita a semana de 28/12 a 03/01; em 07/01, não aparece mais

#### Scenario: As duas semanas acima do limite
- **WHEN** a semana de hoje e a anterior passam do limite
- **THEN** só o alerta da semana de hoje aparece

#### Scenario: Atleta sem plano na semana
- **GIVEN** lesão ativa, nenhum plano na semana de hoje e a semana anterior dentro do limite
- **THEN** não há alerta

#### Scenario: Limite exato
- **GIVEN** lesão ativa, 10,0 km planejados e 12,0 km realizados
- **THEN** não há alerta; com 12,1 km, há

#### Scenario: T9 — sem lesão
- **GIVEN** atleta sem lesão ativa nem liberada na janela
- **WHEN** a semana chega a 200% do plano
- **THEN** não há alerta de lesão

#### Scenario: Lesão fora da janela
- **GIVEN** lesão liberada há 31 dias, com janela de 30
- **THEN** não há alerta

#### Scenario: Sem treino editável
- **GIVEN** o alerta está visível e não há treino pendente editável na semana
- **THEN** o alerta aparece sem a ação de editar

### Requirement: Confirmar prova em Treinos recentes

O perfil do treinador SHALL oferecer a ação "É uma prova?" também em "Treinos recentes", com o mesmo dialog,
o mesmo endpoint e a mesma elegibilidade da semana, para atividades fora do plano dos últimos 7 dias.

#### Scenario: T11 — entrada em Treinos recentes
- **GIVEN** uma atividade fora do plano de 31/12 e o perfil aberto em 02/01
- **WHEN** o treinador olha "Treinos recentes"
- **THEN** o item mostra data, distância, duração, fonte e RPE, e traz "É uma prova?" e "Ver realizado"

#### Scenario: Item vinculado não pergunta
- **GIVEN** um treino recente com treino planejado vinculado
- **THEN** o item não mostra "É uma prova?" nem "Prova"

#### Scenario: Item já confirmado não pergunta
- **GIVEN** a atividade já confirmada como prova
- **THEN** o item mostra o nome da prova e "Prova", e não mostra "É uma prova?"

#### Scenario: Fora da janela de 7 dias
- **GIVEN** uma atividade fora do plano com 8 dias
- **THEN** ela não aparece em "Treinos recentes" e não há outra entrada para confirmá-la
