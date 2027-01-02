# Spec delta: athlete-activity-detail

## ADDED Requirements

### Requirement: Treinos recentes na Home

A Home do atleta SHALL listar até 3 atividades recentes, da mais nova para a mais antiga, e cada item MUST
abrir o detalhe da atividade. O card "Treino feito" SHALL oferecer o mesmo acesso.

#### Scenario: B1 — abrir pela lista
- **WHEN** o atleta toca um treino recente
- **THEN** o detalhe dessa atividade abre

#### Scenario: Sem atividades
- **WHEN** não há atividade na janela
- **THEN** a seção não é mostrada e o resto da Home não muda

### Requirement: Detalhe da atividade

O sistema SHALL mostrar ao atleta o detalhe da própria atividade: tipo ou nome da prova, data, fonte,
distância, tempo, pace, subida, FC, esforço, parciais por km, tempo em zonas, trajeto e análise. A leitura
MUST NOT ter limite de idade.

#### Scenario: Atividade completa
- **WHEN** o atleta abre uma corrida com parciais, zonas e GPS
- **THEN** todas as seções são preenchidas

#### Scenario: B4 — dado ausente
- **GIVEN** uma atividade sem GPS
- **THEN** só a seção Trajeto explica que não há mapa, e as demais funcionam

#### Scenario: Falha na análise ou no trajeto
- **WHEN** a busca da análise falha
- **THEN** a seção mostra o erro com nova tentativa, e resumo, parciais e zonas continuam na tela

#### Scenario: Falha no detalhe
- **WHEN** a busca do detalhe falha
- **THEN** a tela informa que o treino continua salvo e oferece tentar de novo

#### Scenario: B5 — atividade alheia
- **WHEN** o id é de outro atleta ou de outro tenant
- **THEN** a resposta é 404

### Requirement: Parciais por km

O sistema SHALL agrupar no backend as parciais gravadas em trechos de 1 km, repartindo na proporção da
distância a parcial que cruza a virada. A última linha SHALL trazer a distância que sobra. Distância e tempo
somados MUST ser iguais aos das parciais gravadas.

#### Scenario: B3 — 32 parciais em 15,452 km
- **WHEN** o atleta abre a atividade
- **THEN** há 15 linhas de 1 km e uma de 0,45 km, e os tempos somam o total das parciais

#### Scenario: Parcial que cruza o km
- **GIVEN** parciais de 0,8 km em 4:00 e 0,4 km em 2:00
- **THEN** a primeira linha é 1 km a 5:00/km e a segunda 0,2 km a 5:00/km

#### Scenario: Volta parada
- **GIVEN** uma parcial com distância zero e 1:30 de duração entre duas corridas
- **THEN** as parciais por km são mostradas e o 1:30 soma no km em curso

#### Scenario: Parciais incompletas
- **GIVEN** uma parcial sem distância
- **THEN** nenhuma linha é mostrada e a seção explica que as parciais não vieram completas

### Requirement: Resultado em Minhas provas

Prova concluída SHALL mostrar tempo, distância e pace. Com atividade vinculada, SHALL oferecer "Ver
atividade"; quando criada a partir dela, SHALL informar que foi registrada pelo treinador.

#### Scenario: B6 — prova com atividade
- **GIVEN** a São Silvestre confirmada pelo treinador
- **WHEN** o atleta abre Minhas provas
- **THEN** vê "Realizada", o tempo, a distância, o pace e "Ver atividade", que abre o detalhe

#### Scenario: Prova concluída sem atividade
- **GIVEN** uma prova concluída sem vínculo direto com atividade
- **THEN** o resultado aparece e "Ver atividade" não
