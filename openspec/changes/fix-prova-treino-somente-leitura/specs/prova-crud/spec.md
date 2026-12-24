# Spec delta: prova-crud

> Capability: o treino planejado `PROVA` é espelho do registro da Prova e não é editável como treino
> comum. "Treino da prova" = tipo `PROVA` **e** vínculo com uma Prova.
>
> **Change:** `fix-prova-treino-somente-leitura`. **Handoff:** HND-prova-treino-leitura-20261224 (A1 a A6).
> Q1, Q2 e Q4 decididas pelo fundador em 2026-12-24.

## ADDED Requirements

### Requirement: O treino da prova é somente leitura na API de treinos

A API de treinos planejados NÃO DEVE permitir editar, mover ou excluir o treino da prova, em qualquer
status de plano. A recusa DEVE acontecer antes de qualquer mutação.

#### Scenario: P1 — edição recusada
- **Given** o treino da prova em plano `AGUARDANDO_REVISAO`, reaberto ou `APROVADO`
- **When** o coach envia PATCH de qualquer campo, inclusive data ou tipo
- **Then** a API responde 422 com mensagem que aponta o cadastro da Prova
- **And** o treino, a Prova, os volumes e a versão aprovada capturada ficam inalterados

#### Scenario: P9 — sem edição parcial
- **Given** o treino da prova em qualquer status de plano
- **When** o coach envia PATCH só com etapas ou só com observação
- **Then** a API responde o mesmo 422 e nada muda

#### Scenario: P2 — exclusão recusada
- **Given** o treino da prova em plano `AGUARDANDO_REVISAO`, reaberto ou `APROVADO`
- **When** o coach tenta excluir o treino
- **Then** a API responde 422 com mensagem que orienta a cancelar a Prova
- **And** o treino, a Prova e os volumes ficam inalterados

#### Scenario: P6 — treino comum e PROVA sem vínculo
- **Given** um treino comum, ou um treino tipo `PROVA` sem Prova vinculada
- **When** o coach edita, move ou exclui
- **Then** valem as regras anteriores a esta change

### Requirement: As telas do treinador não oferecem edição do treino da prova

A revisão do plano e a semana vigente do perfil NÃO DEVEM oferecer editar, mover data ou excluir o treino
da prova, e DEVEM indicar que a edição acontece na Prova.

#### Scenario: P4 — card do treino da prova
- **Given** o treino da prova na revisão do plano ou na semana vigente, em revisão ou aprovado
- **When** o coach vê o card
- **Then** editar, mover data, excluir e o clique no corpo não estão disponíveis
- **And** o card mostra que o treino é editado pela Prova

#### Scenario: P4' — o perfil identifica o vínculo
- **Given** uma semana vigente com o treino da prova e outros treinos
- **When** o coach abre o perfil do atleta
- **Then** só o treino da prova traz o identificador da Prova

### Requirement: O treino da prova reflete a Prova

Salvar uma alteração na Prova DEVE atualizar o treino vinculado pendente ou perdido e o volume planejado
da semana.

#### Scenario: P5 — alteração da Prova
- **Given** uma Prova com treino pendente em semana com plano
- **When** data, distância, nome ou tempo objetivo da Prova muda
- **Then** o treino da prova reflete os novos valores
- **And** o volume planejado da semana é recalculado

#### Scenario: N3 — treino já realizado
- **Given** o treino da prova realizado
- **When** a Prova é alterada
- **Then** o treino não muda e não é enviado ao relógio

### Requirement: Caminho do treino para a Prova

O card do treino da prova ainda não realizado DEVE abrir a edição da Prova vinculada sem sair da tela.

#### Scenario: P7 — editar a Prova pelo card
- **Given** o card do treino da prova pendente
- **When** o coach aciona "Editar prova", altera a Prova e salva
- **Then** a edição abre já com aquela Prova
- **And** ao fechar o diálogo, o plano recarrega com o treino atualizado

### Requirement: A alteração da Prova chega ao relógio

Com o plano `APROVADO` e canal ativo, alterar a Prova sem trocar a data DEVE reenviar só o treino da prova,
depois do commit, atualizando o item existente no canal.

#### Scenario: P8 — reenvio
- **Given** um plano `APROVADO`, o treino da prova pendente com data futura e canal ativo
- **When** nome, distância ou tempo objetivo da Prova muda
- **Then** só o treino da prova é reenviado, com o mesmo identificador externo
- **And** o treino é marcado como editado após a aprovação, com registro do autor e sem motivo

#### Scenario: P8' — alteração feita pelo atleta
- **Given** o mesmo cenário, com o próprio atleta alterando a distância da Prova
- **When** a alteração é salva
- **Then** o treino é reenviado do mesmo modo e a Prova segue sinalizada para o "Ciente" do treinador

#### Scenario: N1 — alteração sem efeito no treino
- **When** só campos que o treino não copia são alterados na Prova
- **Then** nenhum envio é feito e nenhuma edição é registrada

#### Scenario: N2 — atleta sem canal
- **Given** um atleta sem conexão de canal
- **When** a Prova é alterada
- **Then** o treino é atualizado e nenhum envio é tentado

#### Scenario: N4 — envio em andamento
- **Given** o treino da prova com envio ao relógio em andamento
- **When** a Prova é alterada
- **Then** a Prova e o treino são salvos, sem segundo envio simultâneo
- **And** a versão nova é enviada na nova tentativa

#### Scenario: Prova de hoje com relógio
- **Given** a Prova é hoje no fuso do atleta e ele tem relógio
- **When** a Prova é alterada sem trocar a data
- **Then** o treino é atualizado no app e não é reenviado
