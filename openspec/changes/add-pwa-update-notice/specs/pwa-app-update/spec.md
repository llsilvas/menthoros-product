## ADDED Requirements

### Requirement: Aviso de versão nova

O app SHALL mostrar um aviso com o título "Nova versão disponível", a mensagem "Salve o que estiver
fazendo. A atualização recarregará esta página." e as ações "Agora não" e "Atualizar", nesta ordem, quando houver uma versão nova do service worker em espera ou ativada por
outra aba, e somente em rota autenticada. A primeira instalação do service worker SHALL NOT gerar
aviso. O aviso SHALL ser anunciado como status (sem interromper leitor de tela), SHALL NOT tomar o
foco e SHALL ter as duas ações alcançáveis por teclado.

#### Scenario: Versão nova em espera numa rota autenticada
- **WHEN** um service worker novo termina de instalar com outro já ativo e a aba está em rota autenticada
- **THEN** o aviso aparece com papel de status, sem tomar o foco e sem bloquear a tela
- **AND** "Agora não" e "Atualizar" recebem foco por teclado

#### Scenario: Ativação alheia durante o carregamento (exceção)
- **WHEN** outra aba conclui a ativação da versão nova durante a janela de carregamento e inicialização da aplicação nesta aba, do início da carga do documento até o app registrar o service worker
- **THEN** o app MAY não mostrar o aviso nesta aba até o próximo deploy ou reload
- **AND** a aba não recarrega sozinha, a recuperação pela tela de erro continua disponível e não há ciclo de erro e reload

#### Scenario: Diálogo modal aberto
- **WHEN** há um diálogo modal aberto e o aviso está visível
- **THEN** o foco continua preso ao diálogo e o aviso não é alcançável por teclado
- **AND** fechado o diálogo com o aviso ainda pendente, as duas ações voltam a receber foco

#### Scenario: Aba de primeira visita
- **WHEN** a aba foi aberta antes de existir service worker ativo, nunca foi recarregada, e uma versão nova entra em espera
- **THEN** o aviso aparece nela como em qualquer outra aba

#### Scenario: Primeira instalação
- **WHEN** o service worker é instalado pela primeira vez e ativa
- **THEN** nenhum aviso aparece, nem na instalação nem na ativação

#### Scenario: Rota pública, callback OIDC ou sessão em verificação
- **WHEN** há versão nova e a aba está em rota pública, no retorno do provedor de identidade ou verificando a sessão
- **THEN** o aviso não aparece e nenhum reload acontece
- **AND** ao entrar numa rota autenticada o aviso aparece

### Requirement: Atualização por aba, somente com clique

O app SHALL recarregar uma aba para atualizar a versão somente quando coexistirem uma intenção
explícita de atualização registrada nessa aba (um clique em "Atualizar" ainda dentro do prazo) e
uma condição verificável de ativação da versão nova. Eventos repetidos ou concorrentes SHALL NOT
causar um segundo reload. O único outro reload que o app faz é o do clique em "Recarregar a página"
da tela de erro, também na própria aba e uma vez por clique. O app SHALL NOT recarregar uma
aba por causa de ação em outra aba, de evento do service worker ou de falha de carregamento.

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

#### Scenario: Versão em espera substituída no momento do clique
- **WHEN** o usuário clica "Atualizar" logo depois de a versão em espera ser substituída por outra ainda em instalação
- **THEN** a aba não recarrega na versão antiga
- **AND** quando a versão mais nova termina de instalar, o app pede a ativação dela e a aba recarrega ao ativar

#### Scenario: Versão anterior termina de ativar depois de substituída
- **WHEN** uma versão já em ativação é substituída por outra mais nova em espera e então ativa
- **THEN** a aba recarrega somente se houve clique válido nela, e depois do reload mostra o aviso da versão mais nova

#### Scenario: Versão em espera descartada sem sucessora
- **WHEN** o usuário clica "Atualizar" e a versão em espera foi descartada sem que outra a substitua
- **THEN** a aba não recarrega e o aviso some

#### Scenario: Eventos repetidos
- **WHEN** o mesmo service worker é anunciado mais de uma vez ou emite eventos repetidos
- **THEN** a aba não recarrega mais de uma vez nem recarrega sem clique

#### Scenario: Troca do authorization code
- **WHEN** a aba está processando o retorno do provedor de identidade e trocando o authorization code
- **THEN** nem o aviso nem "Recarregar a página" estão na tela
- **AND** o mecanismo de atualização não recarrega, não navega e não altera a URL

#### Scenario: Login em andamento em outra aba
- **WHEN** a aba B está concluindo o retorno do provedor de identidade e a aba A clica "Atualizar"
- **THEN** a aba B conclui o login sem recarregar

### Requirement: Dispensa do aviso

O app SHALL esconder o aviso quando o usuário clica "Agora não", sem recarregar, e SHALL voltar a
mostrá-lo somente quando: outra versão nova entra em espera; uma versão nova é ativada sem clique
válido nessa aba (por outra aba, ou depois de vencido o prazo de um clique nela); a aba é
recarregada com versão em espera; ou uma atualização pedida nessa aba falha. O app SHALL esconder o
aviso sem recarregar quando, no clique em "Atualizar", a versão em espera tiver sido descartada sem
sucessora.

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
- **THEN** o aviso mostra "Não foi possível atualizar. Tente de novo." com "Agora não" e "Atualizar"
- **AND** a aba não recarrega

#### Scenario: Ativação tardia
- **WHEN** o service worker ativa depois de passados os 15 segundos, tenha a falha já sido informada ou não
- **THEN** a aba não recarrega até um novo clique em "Atualizar"

### Requirement: Recuperação de aba incompatível

A tela de erro de render SHALL oferecer a ação "Recarregar a página", que recarrega a aba, e SHALL
dizer que o que já foi salvo continua salvo. A ação
SHALL funcionar sem depender do aviso de versão nova nem da rota autenticada. A tela de erro SHALL
NOT recarregar a aba sem clique. A recuperação restabelece o app e SHALL NOT ser apresentada como
recuperação de dados não salvos. A tela de rota inexistente SHALL NOT oferecer essa ação.

#### Scenario: Chunk antigo indisponível
- **WHEN** uma aba com a versão antiga, sob o service worker novo, tenta abrir uma tela cujo código não está mais disponível
- **THEN** a tela de erro aparece com "Recarregar a página"
- **AND** ao clicar, a aba carrega a versão nova e a tela abre

#### Scenario: Falha que se repete
- **WHEN** o usuário clica "Recarregar a página" e a falha acontece de novo
- **THEN** a tela de erro reaparece e nenhum reload acontece sem novo clique

#### Scenario: Rota inexistente
- **WHEN** o usuário abre um endereço que não existe, seja pela rota coringa ou por erro 404 de rota
- **THEN** a tela de erro não mostra "Recarregar a página"

### Requirement: Checagem periódica

O app SHALL consultar o servidor por versão nova a cada 60 minutos, em intervalo fixo, enquanto a aba estiver aberta, e
SHALL registrar o service worker somente no build de produção.

#### Scenario: Aba aberta o dia todo
- **WHEN** passam 60 minutos com a aba aberta
- **THEN** o app consulta o servidor por versão nova

#### Scenario: Build de desenvolvimento
- **WHEN** o app roda em desenvolvimento
- **THEN** nenhum service worker é registrado e o aviso nunca aparece

### Requirement: Versão republicada após rollback

Uma versão republicada depois de um rollback SHALL chegar aos clientes pelo mesmo mecanismo de
qualquer versão nova: descoberta, aviso e atualização voluntária. O rollback SHALL NOT forçar reload.

#### Scenario: Rollback publicado
- **WHEN** a versão anterior é republicada depois de um rollback e a aba roda a versão revertida
- **THEN** a aba mostra o aviso de versão nova e só recarrega com clique em "Atualizar"
