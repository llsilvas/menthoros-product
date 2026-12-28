## ADDED Requirements

### Requirement: Link de convite para o treinador
O sistema SHALL permitir que um treinador ou admin gere o link de convite de um atleta da própria assessoria sem
enviar e-mail, invalidando o convite aberto anterior.

#### Scenario: Geração do link
- **WHEN** o treinador gera o link de um atleta com e-mail e sem conta
- **THEN** o sistema devolve o link e a validade e não envia e-mail

### Requirement: Link não dá acesso sem a caixa de e-mail
No aceite de convite por link o sistema SHALL usar o e-mail do cadastro e SHALL permitir criar a senha somente
pelo e-mail enviado a ele.

#### Scenario: Terceiro tenta trocar o e-mail
- **WHEN** o aceite de um convite por link informa outro e-mail
- **THEN** é recusado e o convite continua válido

#### Scenario: Aceite por link
- **WHEN** o atleta aceita
- **THEN** a conta nasce sem senha e o e-mail de criar senha é enviado

### Requirement: Emissão não concorre com aceite
O sistema SHALL NOT vincular conta a partir de convite invalidado.

#### Scenario: Aceite em andamento
- **WHEN** há um aceite em andamento e o treinador gera novo link
- **THEN** a geração é recusada
