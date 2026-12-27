## ADDED Requirements

### Requirement: Edição preserva o que não foi enviado
Na atualização de atleta, o sistema SHALL preservar o valor atual de todo campo ausente, e SHALL liberar
lesão somente quando a liberação for enviada explicitamente. A única exceção à preservação é o dia do treino
longo que ficar fora dos dias enviados, que é limpo. Objetivo em branco SHALL ser recusado.

#### Scenario: Edição só do nome
- **WHEN** chega uma atualização só com o nome de um atleta com lesão ativa
- **THEN** os demais campos permanecem e a lesão continua ativa

#### Scenario: Formulário aberto antes do reporte
- **WHEN** o treinador salva outro campo num formulário aberto antes de a lesão ser registrada
- **THEN** a lesão permanece

#### Scenario: Descrição sem lesão ativa
- **WHEN** chega uma atualização sem os campos de lesão de um atleta sem lesão ativa com descrição gravada
- **THEN** a descrição e o histórico permanecem

#### Scenario: Liberação explícita
- **WHEN** o treinador desmarca a lesão e salva
- **THEN** ela é liberada, salvo quando há reporte não visto

#### Scenario: Dia longo fora dos dias
- **WHEN** a atualização muda os dias e o dia longo fica fora deles
- **THEN** o dia longo é limpo

#### Scenario: E-mail apagado
- **WHEN** o e-mail é enviado vazio
- **THEN** é gravado vazio
