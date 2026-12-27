## ADDED Requirements

### Requirement: Link de convite para o treinador
O sistema SHALL permitir que um treinador ou admin gere o link de convite de um atleta da própria assessoria sem enviar e-mail, invalidando o convite aberto anterior.

#### Scenario: Geração do link
- **WHEN** o treinador gera o link de um atleta com e-mail e sem conta
- **THEN** o sistema devolve o link e a validade e não envia e-mail

#### Scenario: Atleta que não pode ser convidado
- **WHEN** o atleta já tem conta, não tem e-mail ou é de outra assessoria
- **THEN** o sistema recusa da mesma forma que o convite por e-mail

### Requirement: E-mail só é verificado quando o convite chegou por e-mail
O sistema SHALL criar a conta com e-mail não verificado e enviar a verificação quando o convite aceito não tiver sido enviado por e-mail.

#### Scenario: Aceite de link copiado
- **WHEN** o atleta aceita um convite gerado por link
- **THEN** a conta nasce com e-mail não verificado e a página informa o envio da verificação

#### Scenario: Aceite de convite por e-mail
- **WHEN** o atleta aceita com o mesmo e-mail um convite enviado por e-mail
- **THEN** a conta nasce verificada
