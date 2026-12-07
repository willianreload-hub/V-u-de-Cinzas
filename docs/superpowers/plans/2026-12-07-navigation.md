# Navegação global e aproximação a NPCs — Plano de implementação

> **Para agentes de implementação:** executar em linha, tarefa por tarefa, com revisão nos gates. Não usar subagentes. As etapas usam caixas de seleção para acompanhar o trabalho.

**Objetivo:** Fazer inimigos contornarem obstáculos por NavMesh e permitir que o jogador clique em qualquer NPC para caminhar até uma posição de interação, mantendo combate e controles atuais.

**Arquitetura:** O `WorldBuilder` será a fonte única dos dados de navegação, preparados uma vez por mundo. Cada `CombatActor` recebe um `NavigationAgent3D`, mas continua usando `MovementComponent` e `move_and_slide()`; `main.gd` decide destinos e estados de perseguição/leash. Um destino de NPC do jogador é cancelável por entrada manual, novo clique, morte ou falta de rota.

**Stack:** Godot 4.7.2, GDScript, GL Compatibility, `NavigationRegion3D`, `NavigationAgent3D`, testes `SceneTree` existentes.

**Especificação:** `docs/superpowers/specs/2026-12-07-navigation-missions-inventory-ux-design.md`

## Restrições globais

- Usar o NavMesh para inimigos e aproximação do jogador; movimento físico permanece em `CharacterBody3D`.
- Não recalcular bake por frame; registrar tempo e confirmar que a preparação não bloqueia continuamente o jogo.
- Preservar aggro, velocidade, alcance de ataque, leash, ataques e animações.
- WASD cancela autoaproximação; clique manual substitui o destino; clique em inimigo continua com o comportamento existente.
- Interação acontece até 4 m; uma rota inválida encerra a tentativa com aviso.
- Não navegar NPCs ambientais fora do escopo; não alterar saves nem balanceamento.
- Preservar os testes/saves existentes; testar pelo projeto `veu_de_cinzas/`.

---

## Mapa de arquivos

- `features/world/world_builder.gd`: construir/cobrir a superfície caminhável e expor conclusão/estado da navegação.
- `features/character/combat_actor.gd`: receber/configurar agente e obter o próximo ponto de caminho sem substituir o movimento físico.
- `features/world/main.gd`: destinos de IA, leash/retorno, clique no NPC, cancelamento manual e conclusão da aproximação.
- `features/character/game_input.gd`: diferenciar entrada de navegação e garantir que movimento manual emita cancelamento.
- `tests/test_environment.gd`: validar mapa preparado, caminho em torno de barreira e ausência de bake repetido.
- `tests/test_gameplay.gd`: regressões de combate, leash e controle manual.
- `tests/test_navigation.gd` (novo): cobertura isolada de agente, aproximação, cancelamentos e destino inacessível.
- `tools/run_tests.ps1`: incluir a nova suíte em exatamente um grupo.
- `progress.md`, `findings.md`, `task_plan.md`: evidência observada, tempo de preparo, resultados e estado da etapa.

## Tarefas

### Tarefa 1 — Definir e testar o contrato de navegação

**Arquivos:** criar `tests/test_navigation.gd`; ler `features/world/world_builder.gd`, `features/world/main.gd`, `features/character/movement_component.gd` e `tests/test_environment.gd`.

- [ ] Criar teste `SceneTree` que instancia `WorldBuilder`, aguarda o mapa de navegação estar sincronizado e verifica que a praça e uma área de missão têm caminho consultável.
- [ ] Acrescentar barreira simples no fixture e afirmar que caminho produzido não atravessa o volume da barreira.
- [ ] Executar `& ..\tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_navigation.gd`; confirmar falha inicial por contrato ausente.
- [ ] Registrar no teste os pontos de origem/destino, distância do caminho e uma tolerância geométrica explícita; não testar igualdade de floats.

### Tarefa 2 — Preparar NavMesh uma vez para o mapa

**Arquivos:** modificar `features/world/world_builder.gd`, `tests/test_environment.gd`, `tests/test_navigation.gd`.

- [ ] Identificar as superfícies/colisores sólidos caminháveis e os obstáculos já criados pelo builder; excluir decoração sem colisão e atores dinâmicos da geometria do bake.
- [ ] Substituir o polígono limitado à praça por bake único de `NavigationRegion3D` cobrindo regiões atualmente acessíveis; não habilitar bake dentro de `_process`/`_physics_process`.
- [ ] Expor sinal/flag explícito de prontidão para a cena aguardar o mapa antes de comandar atores. Se bake assíncrono for necessário, a cena espera o sinal uma vez.
- [ ] Usar as margens/agent radius compatíveis com cápsula dos atores; confirmar navegação por portões/ruínas e passagens sem criar atalhos através de casas/rochas.
- [ ] Rodar os testes de ambiente e navegação; medir uma única duração de preparação e guardar valor observado em `progress.md`.

### Tarefa 3 — Integrar caminho à movimentação dos atores

**Arquivos:** modificar `features/character/combat_actor.gd`, `features/world/main.gd`; testar `tests/test_navigation.gd`, `tests/test_gameplay.gd`.

- [ ] Adicionar agente de navegação configurável ao ator; atualizar destino apenas quando o destino lógico mudar, não a cada frame.
- [ ] Calcular direção horizontal até `get_next_path_position()` e passá-la a `desired_direction`; manter `MovementComponent.move_body`, gravidade, rotação e locomoção existentes.
- [ ] No `main.gd`, manter alvo de perseguição enquanto aggro/range continuarem válidos. Quando fora do leash, definir destino de volta como `spawn_position` e limpar aggro apenas ao retornar.
- [ ] Quando caminho terminar, falhar ou destino estiver fora da malha, zerar direção e encerrar a tentativa; não alternar destino a cada frame.
- [ ] Testar inimigo contornando a barreira, parando ao perder caminho, retornando ao spawn e ainda atacando no alcance original.

### Tarefa 4 — Clique para aproximar e interagir

**Arquivos:** modificar o input confirmado na Tarefa 1 e `features/world/main.gd`; testar `tests/test_navigation.gd`, `tests/test_gameplay.gd`.

- [ ] Ao receber clique no mundo, testar NPCs com consulta de física/área dedicada antes de tratar clique como movimento; ignorar UI e decoração e preservar seleção/ataque de inimigos.
- [ ] Calcular uma posição navegável de aproximação a até 4 m do NPC, não o centro ocupado pela cápsula do NPC; definir um alvo cancelável exclusivo do jogador.
- [ ] Ao chegar ao raio de interação, zerar direção, virar o jogador para o NPC e iniciar a conversa que hoje é aberta pelo `E`.
- [ ] Ligar WASD e clique de mundo a cancelamento/substituição do destino; não cancelar em input de UI. Cancelar também em morte/respawn.
- [ ] Se não houver destino válido, parar uma vez e exibir aviso claro; não deixar o agente repetir rota falha.
- [ ] Testar clique em NPC distante/próximo, cancelamento por WASD, substituição por novo clique, caminho sem rota e clique em inimigo mantendo o ataque atual.

### Tarefa 5 — Regressão e gate de navegação

**Arquivos:** atualizar `tools/run_tests.ps1`, `task_plan.md`, `findings.md`, `progress.md`.

- [ ] Colocar `test_navigation.gd` em apenas um grupo do runner e executar as suítes `test_navigation.gd`, `test_environment.gd` e `test_gameplay.gd` isoladamente.
- [ ] Executar `.\tools\run_tests.ps1 -MaxParallel 3` da raiz `veu_de_cinzas`; exigir exit 0 e nenhuma linha `SCRIPT ERROR`/`ERROR:`.
- [ ] Fazer captura de rota ao redor da barreira e do jogador chegando a NPC; conferir obstáculos listados na especificação.
- [ ] Registrar custo medido do bake, regiões testadas, comandos e total de checks; deixar saves/builds existentes intactos.

**Gate:** Aprovar a etapa só quando testes focados e regressão passarem, inimigos mantiverem comportamento de combate e a navegação do mapa for observável ao redor dos obstáculos.
