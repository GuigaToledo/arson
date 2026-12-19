# Arson

MMORPG 2D isométrico (Godot 4) para Windows. Todos os jogadores ficam no mesmo mundo.

**Baixar:** https://guigatoledo.github.io/arson/ (instale uma vez; o jogo se atualiza sozinho)

As versões de navegador e Android foram removidas em 19/12/2026 (continuam no histórico do git).

**Versão 3D antiga (congelada):** https://guigatoledo.github.io/arson/3d/

## Nova versão (Godot 4, 2D isométrico) — em construção

**Status:** Sprites de monstros 84% concluídos (42 de 50 sprites gerados via Hunyuan 3D)
**Balanceamento:** Defesa híbrida implementada, XP até nível 500, curva de diferença de nível contínua

### Progresso Atual (04/12/2026)

#### ✅ Concluído

1. **Balanceamento Centralizado:**
   - `scripts/game/balanceamento.gd` - Fórmulas centralizadas (XP até 500, defesa híbrida, diferença de nível contínua)
   - `scripts/game/rules.gd` atualizado com `xp_to_reach_extended()` e integração completa com Balanceamento
   - `data/balanceamento.json` com parâmetros XP pós-250, defesa híbrida e elementos
   - **Testes de regressão headless PASSANDO** (9/9 testes ✅)

2. **Documentação:**
   - `docs/calculo_defesa_hibrida.md` - Fórmula completa com exemplos
   - `docs/calculo_diferenca_de_nivel.md` - Tabela de valores e justificativa
   - `docs/pendencias_resolvidas.md` atualizado
   - `docs/plano_implementacao_futura.md` - Plano detalhado de implementação

3. **Extensão de Equipamentos até nível 500:**
   - `scripts/equipment/item_curva.gd` - Vida: `30 + 6L + 0.002L²`
   - `scripts/equipment/item_series.gd` - QUANTOS: 25 → 50
   - `scripts/game/mochilas.gd` - QUANTAS: 25 → 50
   - `scripts/equipment/aneis.gd` - QUANTOS: 25 → 50
   - `scripts/equipment/amuletos.gd` - QUANTOS: 25 → 50

4. **Pipeline Hunyuan:**
   - Correções de sprite compartilhado validadas
   - Plano de geração dos 10 sprites restantes criado
   - `hunyuan_pipeline_status.json` atualizado

#### 🔄 Pendentes

1. **Sprites 3D restantes (10 monstros):**
   - boneco, basilisco, polifemo, colosso_magma, brontar_gigante
   - malakar_caido, guardiao_labirinto, gargula_pedra, hrimnir_geleira, ignarion

2. **Extensão niveis_zonas.json:**
   - nível 500 (pendente - aguardando organização do mapa conforme instrução do usuário)

3. **Sistema de categorias de monstros:**
   - Adicionar campo `categoria` a `data/monstros.json`
   - Implementar spawn aleatório por categoria
- A versão antiga (3D, Three.js) continua na raiz do site.

## Créditos
Modelos 3D e animações: **KayKit** por Kay Lousberg (www.kaylousberg.com), licença CC0 (domínio público). Licença em `models/LICENSE-KayKit-CC0.txt`.
Motor 3D: Three.js (MIT). Rede: PeerJS (MIT).
Texturas do chão: **ambientCG** (Grass004, Ground037, Ground081, Ground054, PavingStones070, Rock030), licença CC0.
