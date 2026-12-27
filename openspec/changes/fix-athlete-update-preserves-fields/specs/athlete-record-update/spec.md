## ADDED Requirements

### Requirement: Edição preserva o que não foi enviado
Na atualização de atleta, o sistema SHALL preservar o valor atual de todo campo ausente, e SHALL liberar
lesão somente quando a liberação for enviada explicitamente.

#### Scenario: Edição só do nome
- **WHEN** chega uma atualização só com o nome de um atleta com lesão ativa
- **THEN** os demais campos permanecem e a lesão continua ativa

#### Scenario: Formulário aberto antes do reporte
- **WHEN** o treinador salva outro campo num formulário aberto antes de a lesão ser registrada
- **THEN** a lesão permanece
