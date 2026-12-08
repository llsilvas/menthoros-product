## ADDED Requirements

### Requirement: Aviso de versão nova

O app SHALL mostrar o aviso "Nova versão disponível. Atualizar recarrega a página.", com as ações
"Atualizar" e "Agora não", quando houver uma versão nova do service worker em espera ou ativada por
outra aba, e somente em rota autenticada. A primeira instalação do service worker SHALL NOT gerar
aviso.

#### Scenario: Versão nova em espera numa rota autenticada
- **WHEN** um service worker novo termina de instalar com outro já ativo e a aba está em rota autenticada
- **THEN** o aviso aparece, sem roubar o foco e sem bloquear a tela

#### Scenario: Aba de primeira visita
- **WHEN** a aba foi aberta antes de existir service worker ativo, nunca foi recarregada, e uma versão nova entra em espera
- **THEN** o aviso aparece nela como em qualquer outra aba

#### Scenario: Primeira instalação
- **WHEN** o service worker é instalado pela primeira vez
- **THEN** nenhum aviso aparece

#### Scenario: Rota pública, callback OIDC ou sessão em verificação
- **WHEN** há versão nova e a aba está em rota pública, no retorno do provedor de identidade ou verificando a sessão
- **THEN** o aviso não aparece e nenhum reload acontece
- **AND** ao entrar numa rota autenticada o aviso aparece

### Requirement: Atualização por aba, somente com clique

O app SHALL recarregar uma aba somente depois de um clique em "Atualizar" **nessa aba**, e somente
uma vez. O app SHALL NOT recarregar uma aba por causa de ação em outra aba, de evento do service
worker ou de falha de carregamento.

#### Scenario: Atualizar com versão em espera
- **WHEN** o usuário clica "Atualizar" numa aba com versão em espera
- **THEN** o app pede a ativação do service worker novo
- **AND** quando ele ativa, a aba recarrega uma única vez e passa a rodar a versão nova com a sessão ativa

#### Scenario: Outra aba atualizou
- **WHEN** a aba A clica "Atualizar" e a aba B está aberta com um campo preenchido
- **THEN** a aba B não recarrega, mantém o valor do campo e continua na versão antiga
- **AND** a aba B mostra o aviso, mesmo que tenha clicado "Agora não" antes

#### Scenario: Atualizar na aba que ficou para trás
- **WHEN** o usuário clica "Atualizar" numa aba cuja versão nova já foi ativada por outra aba
- **THEN** a aba recarrega direto e passa a rodar a versão nova

#### Scenario: Clique durante a ativação
- **WHEN** o usuário clica "Atualizar" enquanto o service worker novo está ativando a pedido de outra aba
- **THEN** a aba recarrega uma única vez quando a ativação termina

#### Scenario: Eventos repetidos
- **WHEN** o mesmo service worker é anunciado mais de uma vez ou emite eventos repetidos
- **THEN** a aba não recarrega mais de uma vez nem recarrega sem clique

#### Scenario: Login em andamento em outra aba
- **WHEN** a aba B está concluindo o retorno do provedor de identidade e a aba A clica "Atualizar"
- **THEN** a aba B conclui o login sem recarregar

### Requirement: Dispensa do aviso

O app SHALL esconder o aviso quando o usuário clica "Agora não", sem recarregar, e SHALL voltar a
mostrá-lo somente quando: outra versão nova entra em espera; a versão dispensada é ativada por
outra aba; a aba é recarregada com versão em espera; ou uma atualização pedida nessa aba falha.

#### Scenario: Agora não
- **WHEN** o usuário clica "Agora não"
- **THEN** o aviso some, a aba não recarrega e continua na versão em que estava

#### Scenario: Novo deploy depois de dispensar
- **WHEN** o aviso foi dispensado e outra versão nova entra em espera
- **THEN** o aviso reaparece

#### Scenario: Reload manual depois de dispensar
- **WHEN** o aviso foi dispensado e o usuário recarrega a aba com a versão ainda em espera
- **THEN** o aviso reaparece

### Requirement: Falha de atualização

O app SHALL informar o usuário quando o service worker novo não ativa em 15 segundos depois do
clique em "Atualizar", SHALL permitir nova tentativa e SHALL NOT recarregar a aba por uma ativação
que chegue depois desse prazo sem novo clique.

#### Scenario: Ativação não acontece
- **WHEN** passam 15 segundos do clique sem o service worker ativar
- **THEN** o aviso mostra "Não foi possível atualizar. Tente de novo." com "Atualizar" e "Agora não"
- **AND** a aba não recarrega

#### Scenario: Ativação tardia
- **WHEN** o service worker ativa depois de a falha ter sido informada
- **THEN** a aba não recarrega até um novo clique em "Atualizar"

### Requirement: Recuperação de aba incompatível

A tela de erro de render SHALL oferecer a ação "Recarregar a página", que recarrega a aba. A ação
SHALL funcionar sem depender do aviso de versão nova nem da rota autenticada. A tela de rota
inexistente SHALL NOT oferecer essa ação.

#### Scenario: Chunk antigo indisponível
- **WHEN** uma aba com a versão antiga, sob o service worker novo, tenta abrir uma tela cujo código não está mais disponível
- **THEN** a tela de erro aparece com "Recarregar a página"
- **AND** ao clicar, a aba carrega a versão nova e a tela abre

#### Scenario: Rota inexistente
- **WHEN** o usuário abre um endereço que não existe
- **THEN** a tela de erro não mostra "Recarregar a página"

### Requirement: Checagem periódica

O app SHALL consultar o servidor por versão nova a cada 60 minutos enquanto a aba estiver aberta, e
SHALL registrar o service worker somente no build de produção.

#### Scenario: Aba aberta o dia todo
- **WHEN** passam 60 minutos com a aba aberta
- **THEN** o app consulta o servidor por versão nova

#### Scenario: Build de desenvolvimento
- **WHEN** o app roda em desenvolvimento
- **THEN** nenhum service worker é registrado e o aviso nunca aparece
