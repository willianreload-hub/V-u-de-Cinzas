# Design: navegação, missões e interface de itens

## Objetivo

Corrigir inimigos que ficam presos em obstáculos, permitir que um clique em qualquer NPC aproxime o personagem automaticamente, tornar o NPC da missão ativa fácil de identificar e entregar missões concluídas com confirmação. Refinar a legibilidade e o espaço ocupado pela mochila, habilidades e painéis sem mudar regras de combate, economia ou progressão.

## Estado atual observado

- `CombatActor` usa `CharacterBody3D.move_and_slide()`, mas `main.gd::_update_enemy_ai()` aponta diretamente para o jogador ou para o spawn. Não há navegação global para inimigos.
- `WorldBuilder` tem colisores estáticos e um `NavigationRegion3D` com um único polígono limitado à praça.
- `GameInput` emite cliques no mundo; `main.gd::_world_click()` atualmente só reconhece inimigos e inicia ataque.
- NPCs são `Node3D` sem alvo de clique/interação no mundo. `E` conversa apenas com o NPC mais próximo dentro de 4 m.
- As oito missões principais identificam o interlocutor por texto (`speaker`). O painel já mostra descrição, progresso e recompensa; seu botão atual resgata sem visitar NPC.
- O estado de campanha já protege a reivindicação e avança a cadeia. O save não deve ganhar estado paralelo de UI.
- `InventoryPanel` já colore raridade e desativa equipamento de outra classe, mas usa cores/ícones genéricos; clique direito ainda não tem menu contextual. As ações existentes são equipar, melhorar e registrar/consumir.
- `GameHUD` abre painéis numa gaveta direita fixa de 472 px, com conteúdo vertical rolável.

## Decisões aprovadas

1. Clique em qualquer NPC inicia aproximação automática; o indicador de missão é adicional ao destaque de interação.
2. Ao alcançar o NPC, abrir a conversa. Para missão concluída, mostrar ação explícita **Entregar missão** e exigir confirmação antes de conceder a recompensa.
3. Usar NavMesh e `NavigationAgent3D` como navegação global para inimigos e movimento até NPCs. WASD ou novo clique cancela a aproximação; ausência de rota encerra a tentativa com aviso.
4. Executar em três etapas: navegação; missões/interação; mochila/habilidades/painéis.
5. Não alterar combate, equilíbrio, recompensas, regras de classe, conteúdo das missões nem formato dos saves sem necessidade demonstrada.
6. O comando **Seguir missão** inicia a autoquest: desloca ao campo/objetivo e habilita combate automático. Ao completar o objetivo, interrompe combate e retorna ao NPC responsável; a recompensa continua aguardando confirmação explícita na conversa.
7. Cancelar a conversa/autoquest durante o retorno não concede recompensa e não deve reabrir a conversa em loop.
8. Nomes de NPCs e inimigos devem permanecer legíveis sobre o cenário: tipografia maior, contraste/contorno e dimensões de placa adequados; exibir NPCs próximos e destacar o responsável pela missão por forma/texto além de cor.

## Arquitetura e comportamento

### 1. Navegação do mundo e interação por clique

- Cobrir as áreas caminháveis relevantes do mapa com dados de navegação derivados das superfícies caminháveis e dos obstáculos sólidos existentes.
- Usar `NavigationAgent3D` para calcular caminhos; atores continuam movendo-se por `CharacterBody3D`/`move_and_slide()`, usando o próximo ponto válido do caminho como direção.
- Gerar/carregar os dados de navegação uma única vez durante preparação da cena (ou usar dados pré-gerados se o bake medido em runtime exceder o orçamento). Nunca recalcular o bake por frame.
- Inimigos preservam aggro, velocidade, alcance de ataque e leash: perseguem pelo caminho; ao exceder o leash, retornam ao spawn pelo caminho. Sem caminho válido, param e não alternam indefinidamente entre destinos.
- Adicionar alvo de clique não bloqueante para cada NPC. Clique no NPC inicia percurso até uma posição de interação segura, a até 4 m, e abre a conversa ao chegar. Clique manual em outra posição substitui o destino; WASD cancela o piloto automático.
- Preservar clique em inimigos como seleção/ataque existente. Raycasts de interação não devem selecionar geometria decorativa ou painéis da interface.
- Medir tempo de preparação da navegação, confirmar que o bake não bloqueia continuamente o jogo e inspecionar rotas ao redor das casas, árvores, rochas, portões e outros obstáculos que interceptam os caminhos atuais.

### 2. Marcadores e entrega de missões

- Dar a cada missão principal um identificador estável do NPC responsável, separado do texto narrativo de `speaker`.
- Derivar o marcador exclusivamente da missão ativa e do estado persistido:
  - objetivo em andamento: marcador de missão ativa no NPC responsável;
  - objetivo completo e recompensa não reivindicada: estado visual de **pronta para entrega**;
  - missão reivindicada ou cadeia concluída: remover o estado de entrega daquela missão e atualizar o próximo NPC quando aplicável.
- O indicador de interação permanece disponível em qualquer NPC; o marcador de missão tem forma/cor/texto distintos e acessíveis, não apenas diferença de cor.
- NPCs próximos mantêm nome/cargo legíveis sem depender de estar a poucos metros; o responsável pela missão recebe um marcador maior e distinto. Placas dos inimigos aumentam legibilidade sem revelar todos os nomes a longa distância.
- Clique no NPC funciona com ou sem missão. Se for o NPC da missão, o diálogo inclui resumo do objetivo/progresso e recompensa; quando elegível, apresenta **Entregar missão**. A confirmação usa a operação de reivindicação já existente, com proteção contra duplicidade.
- O painel da missão mantém título, descrição, progresso, destino/recomendação e detalhamento da recompensa (ouro, selos e XP), com estado visual de missão em andamento/concluída/entregue. O comando de missão concluída leva ao NPC responsável em vez de resgatar diretamente.
- Preservar objetivos, recompensas e transições da cadeia atual. Não conceder recompensa só por aproximação ou abertura do diálogo.

### 3. Mochila, habilidades e densidade dos menus

- Direção visual da referência aprovada pelo usuário: HUD e inventário de fantasia sombria, com molduras de metal escuro trabalhado, rebites, cantos ornamentados, filetes metálicos e painéis translúcidos. Criar uma família original de molduras para o Véu de Cinzas, sem copiar imagens/arquivos de NightsCrow; usar recursos escaláveis (por exemplo, SVG/StyleBoxTexture com margens de 9-slice) para não deformar cantos e ornamentos.
- A janela do inventário tem fileira lateral de filtros, grade de itens à direita e ficha do item selecionado à esquerda, com moeda/capacidade no cabeçalho ou rodapé. Sobrepõe o mundo com translucidez controlada; não deve ocupar a tela inteira.
- Manter clique esquerdo para selecionar item e exibir detalhes. Aplicar cores semânticas com rótulo/ícone além da cor:
  - item incompatível com a classe: vermelho, não equipável;
  - raridade: cores de raridade atuais;
  - equipado e itens de progressão importantes: destaque consistente sem competir com o estado de incompatibilidade.
- Clique direito num item abre menu contextual com apenas ações existentes e válidas para aquela instância: equipar quando permitido, melhorar quando elegível e registrar/consumir quando permitido. Não criar retirada/unequip, descarte, venda ou mutação nova. A ação contextual respeita as mesmas condições e APIs dos botões atuais.
- Criar pictogramas SVG locais distintos para as seis habilidades (três por classe), escolhidos por tipo/efeito. Manter fallback existente se o ícone faltar. Não usar geração ou assets externos.
- Refletir a mesma família de molduras nos demais painéis: janelas menores, translúcidas e ornamentadas, preservando seus comandos e fechando/alternando sem bloquear desnecessariamente o campo de jogo.
- A grade/filtros representam somente itens e categorias suportados pelo modelo atual. Não criar inventário de materiais, tipos de item, slots ou economia novos para imitar o screenshot.
- Manter rolagem, foco e ações acessíveis; adaptar a janela à resolução sem cortar detalhes, tooltips ou botões.
- Não alterar diálogo, conteúdo de outras telas ou funcionalidade de atalhos fora do que for necessário à navegação do painel.

## Etapas e critérios de aceite

### Etapa A — Navegação

- Testes cobrem rota em torno de uma barreira, retorno pelo caminho ao spawn após leash, chegada a NPC por clique, cancelamento por WASD/novo clique e ausência de rota.
- Inimigos mantêm ataque, alcance, aggro, leash e animações existentes.
- Bake/preparação ocorre no máximo uma vez por mundo e seu custo de tempo/memória é registrado.

### Etapa B — Missões

- Testes cobrem associação missão↔NPC, estados de marcador, fluxo de interação, exibição de recompensa, confirmação, reivindicação única e avanço para a próxima missão.
- Testes cobrem autoquest do deslocamento ao objetivo, combate, interrupção no progresso completo, retorno ao NPC e abertura de conversa, inclusive cancelamento sem reivindicar ou reabrir em loop.
- A aproximação/open-dialogue não concede a recompensa. Missões e recompensas atuais e saves existentes continuam compatíveis.

### Etapa C — Mochila e UI

- Testes cobrem estado vermelho de incompatibilidade, cores de raridade, itens equipados, ações de contexto válidas/bloqueadas e fallback de ícones.
- Capturas verificam janela de inventário e demais painéis em 1280×800 e 960×600, sem clipping ou sobreposição; avaliar leitura com teclado e mouse.

### Gate final

- Rodar testes focados a cada etapa e regressão completa ao final; zero falhas, `SCRIPT ERROR` ou `ERROR:`.
- Capturar evidência visual dos estados relevantes: inimigo contornando obstáculo, NPC da missão ativa, missão pronta para entrega, conversa/recompensa, item incompatível e gaveta compacta.
- Não sobrescrever saves, backups ou builds. Atualizar `task_plan.md`, `findings.md` e `progress.md` com resultados observados.

## Fora de escopo

- Alterar atributos, ataques, velocidade, drop, economia, objetivos ou recompensas.
- Adicionar descarte/venda de itens, novas habilidades, novas missões ou mudanças no formato do save.
- Navegação de NPCs ambientais que não participam da interação ou revisão artística do mapa.
- Co-op/rede, serviços online, assets pagos ou dependências externas.
