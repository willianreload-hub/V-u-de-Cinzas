# Dialogue Manager para conversas com NPCs — Design

## Objetivo

Substituir as falas cíclicas e efêmeras dos NPCs por conversas legíveis e ramificadas, com contexto da campanha, mantendo intactos os sistemas existentes de serviços, missões, recompensas e saves.

## Contexto atual

- Projeto Godot 4.7.2.
- `features/world/main.gd::_talk()` escolhe a próxima fala de uma lista estática, acrescenta um resumo opcional de contrato/serviço e chama `hud.show_notice()`.
- Os seis NPCs estão definidos em `features/progression/game_catalog.tres`: Vigia Iara, Mestra Vael, Boticária Suri, Zelador Corvo, Batedor Orin e Faroleiro Mael.
- NPCs de serviço abrem painéis já existentes por `hud.open_service()`.
- Missões, estado de campanha e persistência pertencem a `CampaignState`.

## Dependência

- Dialogue Manager v4.2.0, de Nathan Hoad, distribuído sob MIT.
- Requer Godot 4.6+; compatível com o Godot 4.7.2 do projeto.
- Instalar sob `addons/dialogue_manager/` e ativar em Project Settings/plugin, seguindo o conteúdo da distribuição oficial.
- Preservar licença e créditos do addon.
- Referências: [Godot Asset Store](https://store.godotengine.org/asset/nathanhoad/dialogue-manager/) · [repositório/documentação](https://github.com/nathanhoad/godot_dialogue_manager) · [Getting Started v4](https://dialogue.nathanhoad.net/v4.x/getting-started).

## Arquitetura proposta

1. Cada NPC terá um arquivo `.dialogue` próprio, mantido em uma pasta dedicada de conteúdo de diálogo.
2. A interação atual (`E`) continuará selecionando o NPC mais próximo e respeitando a checagem de vida/distância.
3. `main.gd` iniciará o recurso e o nó inicial com `DialogueManager.show_dialogue_balloon(dialogue_resource, "start")`, usando a API documentada do addon.
4. O balão será integrado à identidade visual do HUD atual, com avanço de fala e opções de resposta acessíveis por teclado/controle já suportado.
5. As conversas poderão consultar contexto derivado do estado atual (contrato ativo, progresso, recompensa/contrato já reclamado) para variar falas e oferecer próximos passos narrativos.
6. As escolhas, nesta primeira versão, alteram apenas a rota/conteúdo do diálogo. Não alteram diretamente relações, inventário, recompensas, estado de missão, atributos ou saves.
7. Opções de serviço encaminharão para os painéis atuais. Contratos e recompensas continuam sendo aceitos/reclamados pelas APIs já existentes e com suas proteções atuais.

## Conteúdo narrativo

- Expandir as conversas dos seis NPCs, preservando suas funções e vozes: Iara (guardiã/contratos), Vael (treino), Suri (poções), Corvo (bênçãos), Orin (vale) e Mael (costa).
- Incluir saudação/retorno, respostas escolhidas pelo jogador, variações condicionais de campanha e um encerramento/saída claro.
- Usar lore já presente no jogo (juramento, ruínas, vale, cripta, ecos e farol); não introduzir fatos que contradigam o catálogo ou objetivos existentes.
- Evitar diálogos que prometam mudança de campanha/recompensa quando a escolha é apenas narrativa.

## Falhas e ciclo de vida

- Se o recurso do diálogo não estiver disponível ou iniciar com erro, não travar movimento nem interação com serviços; registrar erro de desenvolvimento e apresentar fallback legível com o nome/linha do NPC.
- Uma única conversa pode estar aberta por vez. Interagir de novo não deve iniciar uma segunda instância; `Esc` fecha diálogo antes de fechar painéis de jogo.
- Pausar/fechar o balão não altera persistência.

## Testes e critérios de aceite

- Plugin instalado, habilitado, licença mantida e editor/headless sem erro de importação.
- Todos os seis recursos `.dialogue` carregam e fazem parse; os nós/labels iniciais existem.
- Testes verificam seleção do NPC, abertura da conversa e que a camada de diálogo não substitui nem duplica a chamada dos serviços.
- Conversas contextuais refletem ao menos estados ativo, progresso/pendente e concluído de contrato/quest aplicáveis, sem mutar a campanha por escolha.
- Teste de interação repetida/fechamento comprova uma única conversa ativa e retorno normal aos controles.
- Regressão completa das suítes existentes, sem `SCRIPT ERROR`/`ERROR:`; smoke test do jogo após integração.
- Nenhum save real é apagado, migrado ou sobrescrito; nenhum build existente é substituído.

## Fora do escopo

- Escolhas com consequência persistente, sistema de afinidade/reputação, dublagem, retratos novos, tradução multilíngue e co-op.
- Reescrever/alterar lógica de missões, recompensas, serviços ou esquema de save.
- Atualizar o addon além da versão 4.2.0 durante esta integração.
