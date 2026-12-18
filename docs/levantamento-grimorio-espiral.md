# Levantamento: Grimório dos Cinco Pilares - Sistema de Upgrade

**Data:** 18/12/2026  
**Estado:** Preparação para implementação  
**Status:** Aguardando aprovação do usuário

---

## Sumário Executivo

O Grimório em Espiral substitui a árvore antiga de magias (SpellTree) por um HUD com cinco braços concêntricos representando os pilares: Fogo, Água, Vento, Natureza e Luz. O sistema já possui implementação parcial no `grimorio_espiral.gd` com:

- **Renderização SVG-like** com 5 espirais
- **Drag & drop** das runas para a barra de magias
- **Sistema de melhorias (upgrade)** 1-5 por magia
- **Sistema de variantes** a partir da melhoria 3

---

## 1. Arquitetura Atual de Magias

### 1.1 Sistema de Níveis por Elemento

**Arquivo:** `godot/scripts/character/player_p1.gd`

```gdscript
var niveis_el := {}  # {el: [lv, xp]} - nível e XP de cada elemento
```

- Cada elemento tem nível próprio (não há mais nível mágico único)
- O nível sobe usando magias do **mesmo elemento**
- Evolução desperta no nível 31 do elemento base (`Pilares.DESPERTA_EVOLUCAO = 31`)

### 1.2 Sistema de Melhorias (Spell Upgrades)

**Arquivo:** `godot/scripts/character/player_p2.gd` (linha 425-442)

```gdscript
func spell_up(id: String) -> int:
    # Retorna melhoria 1-5
    # Calcula: lv - req + 1, onde:
    # - lv = nível do elemento que a magia pertence
    # - req = tierReq (1, 6, 11, 16, 21, 26, 31, 36) para magias base
    #         MIX_REQ [26, 30] para misturas 7 e 8
    #         FUS_B (31) para summon fundido
```

### 1.3 Sistema de Variantes

**Arquivo:** `godot/scripts/game/variantes.gd`

| Tipo | Variantes | Efeito |
|------|-----------|--------|
| `single` | Dupla, Concentrada | Ataque 2 inimigos / +60% dano |
| `cc` | Ampla, Pesada | Área 50% maior / 70% mais dano |
| `cone` | Aberta, Focada | Cone mais largo / mais curto |
| `line` | Longa, Focada | Linha 35% mais comprida / mais curta |
| `area` | Tripla, Colossal | 3 explosões / 1 só, 45% maior |
| `shield` | Reforçado, Explosivo | +20% proteção / explode ao quebrar |

- Disponível a partir da **melhoria 3** (`Variantes.MELHORIA = 3`)
- Salvo em `player.variantes: Dictionary` (id -> variante)

---

## 2. Fluxo de Persistência

### 2.1 Estrutura de Save

**Arquivo:** `godot/scripts/character/player_p2.gd:181-220`

```gdscript
func save() -> void:
    # ...
    c.set_value("jogador", "pontos", pontos)        # portais de campo
    c.set_value("jogador", "barra", bar)              # 24 slots
    c.set_value("jogador", "variantes", variantes)   # variantes por magia
    c.set_value("jogador", "niveis_el", niveis_el)   # níveis por elemento
```

### 2.2 Carregamento

```gdscript
# Linha 74-88: carregamento de variantes
var vr = c.get_value("jogador", "variantes", {})
variantes = vr if vr is Dictionary else {}

# Linha 109-117: carregamento de níveis por elemento
var ne = c.get_value("jogador", "niveis_el", {})
niveis_el = {}  # inicializa vazio
for ek in ne:
    niveis_el[str(ek)] = [maxi(1, int(ne[ek][0])), float(ne[ek][1])]
```

### 2.3 Portais/Quest (problema identificado)

**Arquivo:** `godot/scripts/world/viagem.gd`

- `pontos` armazena áreas visitadas
- Portal de campo só libera se `player.pontos.has(area)`
- Fixado: `player_p2.gd:74-75` - lógica de reset removida

---

## 3. Grimório em Espiral - Estado Atual

### 3.1 Arquivos Chave

| Arquivo | Função |
|---------|--------|
| `grimorio_espiral.gd` | HUD principal do grimório |
| `spell_tree_p2.gd` | Classe base (herdada) |
| `spell_tree_p1.gd` | Funcionalidades de ícones |
| `pilares.gd` | Definição dos 5 pilares |
| `spellbook.gd` | Elementos, magias, FUSOES, SUMMON_FUSION |
| `primordiais.gd` | 10 primordiais por classe |

### 3.2 Estrutura de Cada Braço (Linha 82-118 em grimorio_espiral.gd)

```
1. 6 magias do elemento base (e1:1-6)
   ↓
2. 6 magias do elemento evoluído (e2:1-6) - só NÃO-LUZ
   ↓
3. Mistura 7 (alvo único)
   ↓
4. Mistura 8 (área)
   ↓
5. Summon fundido (fus:5)
   ↓
6. 3 Primordiais (prim:ruina, prim:ruptura, etc.)
   ↓
7. Magia central (lanca/voar/escudo/fenda/renasc)
```

### 3.3 Renderização (linha 239-311)

```gdscript
func _paint() -> void:
    # Fundo: céu escuro, estrelas, anéis dourados
    # Braços: trilha + parte acesa
    # Runas: círculos com ícones, selo de nível
    # Painel direito: detalhes da magia
```

### 3.4 Interação

```gdscript
func _gui_input(e: InputEvent) -> void:
    # Clique em runa → seleciona, mostra detalhes
    # Arrasta runa → solta em casa da barra
    # Clique em casa vazia com runa selecionada → coloca
```

---

## 4. Detalhamento por Arquivo

### 4.1 `pilares.gd` - Definição dos Pilares

```gdscript
PILIARES := {
    "fogo": {"base": "fogo", "evolucao": "lava", "prim": ["ruina", "ruptura", "ascensao"],
             "marcos": [71, 81, 91], "central": "lanca"},
    "agua": {"base": "agua", "evolucao": "gelo", "prim": ["eco", "transposicao", "dizimo"],
             "marcos": [71, 81, 91], "central": "fenda"},
    "vento": {"base": "vento", "evolucao": "raio", "prim": ["colapso", "caos", "aceleracao"],
              "marcos": [71, 81, 91], "central": "voar"},
    "natureza": {"base": "natureza", "evolucao": "terra", "prim": ["singularidade", "materia", "genese"],
                 "marcos": [71, 81, 91], "central": "escudo"},
    "luz": {"base": "luz", "evolucao": "", "prim": ["refracao", "morte", "silencio"],
            "marcos": [76, 86, 96], "central": "renasc"},
}
```

### 4.2 `primordiais.gd` - Magias Primordiais

| ID | Nome | Tipo | Mana | CD | Elemento |
|----|------|------|------|-----|----------|
| fenda | Fenda Dimensional | Espaço | 40 | 6 | Água |
| escudo | Escudo Primordial | Proteção | 90 | 40 | Todos |
| cata | Cataclismo Primordial | Área | 220 | 90 | Centro |
| voar | Voar | Mobilidade | 0 | 2 | Vento |
| refracao | Refração Infinita | Luz | 100 | 60 | Luz |
| morte | Domínio da Morte | Morte | 110 | 45 | Luz |
| silencio | Silêncio Absoluto | Anulação | 90 | 40 | Luz |
| ruina | Marca da Ruína | Entropia | 100 | 30 | Fogo |
| ruptura | Ruptura Temporal | Tempo | 120 | 50 | Fogo |
| ascensao | Ascensão Primordial | Invocação | 130 | 60 | Fogo |
| colapso | Colapso Primordial | Onda | 140 | 45 | Vento |
| caos | Caos Original | Caos | 110 | 40 | Vento |
| aceleracao | Aceleração Ancestral | Tempo | 100 | 90 | Vento |
| singularidade | Singularidade | Gravidade | 130 | 50 | Terra |
| materia | Lei da Matéria | Terreno | 110 | 45 | Terra |
| genese | Gênese | Drenagem | 120 | 45 | Terra |
| eco | Eco da Eternidade | Tempo | 120 | 90 | Água |
| transposicao | Transposição | Mobilidade | 80 | 25 | Água |
| dizimo | Dízimo da Morte | Drenagem | 100 | 30 | Água |
| lanca | Lança Solar | Fogo·linha | 160 | 60 | Fogo (nova) |
| renasc | Renascimento Primordial | Luz·grupo | 200 | 180 | Luz (nova) |

### 4.3 `spellbook.gd` - Elementos e Magias

#### Elementos

| Elemento | Cor | Efeito | Magias (6) |
|----------|-----|--------|------------|
| fogo | #ff7320 | queimadura | Bola de Fogo, Marca Ardente, Escudo de Chamas, Sopro de Chamas, Elemental de Fogo, Chuva de Fogo |
| lava | #e64010 | queimadura + atordoamento | Projétil de Lava, Poça de Lava, Escudo de Lava, Rio de Lava, Golem de Lava, Meteoro |
| agua | #4d99ff | não cura | Jato d'Água, Maré Sufocante, Escudo d'Água, Onda, Elemental de Água, Dilúvio |
| gelo | #b3ebff | congela + lentidão | Estilhaço de Gelo, Congelar, Armadura de Gelo, Rajada Glacial, Golem de Gelo, Nevasca |
| vento | #b3f2cc | afasta | Lâmina de Vento, Rajada, Escudo de Vento, Vendaval, Elemental de Vento, Tornado |
| raio | #b3a6ff | eletrizado/paralisia | Chain Lightning, Paralisia, Escudo Elétrico, Corrente Elétrica, Elemental de Raio, Tempestade de Raios |
| terra | #c79452 | atordoamento | Pedrada, Tremor, Pele de Pedra, Fenda, Golem de Terra, Terremoto |
| natureza | #66d94d | raízes com espinhos | Espinho, Raízes, Casca de Árvore, Trepadeiras, Guardião de Raízes, Chuva de Espinhos |
| luz | #ffeb99 | cura/proteção | Cura Maior, Bênção, Corrente de Luz, Círculo Sagrado, Espírito de Luz, Aura de Bravura, Véu de Luz, Ascensão |

### 4.4 `spells.gd` - Catálogo de Magias

**Formato ID:** `elemento:nível` (ex: `fogo:1`, `luz:2`) ou `fus:tipo@pilar` (ex: `fus:7@fogo`)

**Função principal:** `get_spell(id, classe)` → Dictionary com:
- `id`, `tier`, `nome`, `type`, `desc`, `mana`, `cd`, `color`, `els`, `curto`

### 4.5 `player_p1.gd` - Constantes

```gdscript
const BARRA := 24        # slots na barra
const STEP := 5          # XP por nível
const AWAKE := 31        # nível para despertar evolução
const MIX_REQ := [26, 30] # níveis para misturas 7 e 8
const FUS_REQ := {3: 30, 5: 31, 7: 26, 8: 30}  # requisitos
```

---

## 5. Pontos de Integração para Upgrade

### 5.1 Efeitos Visuais por Melhoria

**Arquivo:** `godot/scripts/world/spell_art_p4.gd`

| Melhoria | Efeito |
|----------|--------|
| 1 | Anel de brilho |
| 2 | Dois anéis |
| 3 | Faíscas subindo |
| 4 | Runa no chão |
| 5 | Onda de choque e clarão |

### 5.2 Sistema de Dano/ CURA

**Arquivo:** `godot/scripts/character/player_p2.gd:541-549`

```gdscript
func spell_power(s: Dictionary) -> float:
    var ml := magic_level(s)  # nível da magia
    var p := (s.base + s.perL * ml) * (1.0 + 0.02 * ml) * magic_mult(s)
    p *= 1.0 + 0.12 * (spell_up(sid) - 1)  # melhorias 1-5: +48% máximo
    return p
```

### 5.3 Sistema de Itens e Equipamento

**Arquivos relevantes:**
- `godot/scripts/game/item_db.gd` - IDs de itens
- `godot/scripts/game/equip_slot.gd` - Slots de equipamento
- `godot/scripts/game/item_series.gd` - Série de itens por elemento/nível

---

## 6. Arquivos Afetados (para Upgrade)

### 6.1 Dados de Magias
| Arquivo | Mudança | Risco |
|-----------|---------|-------|
| `game/spellbook.gd` | Manter (elementos, FUSOES, SUMMON_FUSION) | Baixo |
| `game/pilares.gd` | Manter (definição dos pilares) | Baixo |
| `game/primordiais.gd` | Manter (primordiais existentes) | Baixo |
| `game/spells.gd` | Manter (lógica de ID) | Baixo |
| `game/variantes.gd` | Manter (opções de variantes) | Baixo |

### 6.2 Persistência
| Arquivo | Atualidade | Risco |
|-----------|------------|-------|
| `player_p1.gd` | OK | Baixo |
| `player_p2.gd` | OK (melhorias de persistência aplicadas) | Baixo |

### 6.3 UI/HUD
| Arquivo | Status | Risco |
|-----------|--------|-------|
| `ui/grimorio_espiral.gd` | Implementado parcialmente | Médio |
| `ui/spell_tree_p1.gd` | Base compartilhada | Médio |
| `ui/spell_tree_p2.gd` | Base compartilhada | Médio |
| `ui/hud_spell_bar.gd` | Barra de magias (8 slots antigo → 24 slots novo) | Alto |

### 6.4 Sistema de Combate
| Arquivo | Risco |
|-----------|--------|
| `scripts/world/spell_art_p4.gd` | Médio (efeitos por melhoria) |
| `scripts/character/player_p3.gd` | Médio (boost de dano) |

---

## 7. Tarefas Pendentes para Implementação

### 7.1 Ajustes no Grimório em Espiral

- [ ] Verificar drag & drop completo com a barra (24 slots)
- [ ] Ajustar cálculo de `spell_req()` para fogueiras
- [ ] Implementar animação de "convergence" (Cataclismo)

### 7.2 Balanceamento (Marcação para validar)

**Balanceagem de Mana/CD:**
- [ ] `Lança Solar`: mana 160, cd 60, dano 60+10/nível
- [ ] `Renascimento Primordial`: mana 200, cd 180, cura 40+8/nível
- [ ] `Marca da Ruína`: mana 100, cd 30 (dano acumulado)
- [ ] Verificar `Escudo Primordial`: 90 mana, 40 cd (200% vida)

### 7.3 Persistência de Upgrade

- [ ] Garantir que `variantes` salva corretamente por magia
- [ ] Verificar que `niveis_el` persiste corretamente
- [ ] Testar carregamento de barra com 24 slots

---

## 8. Referências

- `docs/hud-magias-espiral.html` - Protótipo visual (fonte da verdade)
- `docs/magias.md` - Documentação de magias
- `docs/balanceamento_magias.csv` - APENAS para referência (tem erros)

---

## Próximos Passos

1. **Aguardar aprovação** do levantamento
2. **Testar** implementação atual do Grimório em Espiral
3. **Ajustar** eventuais bugs de persistência
4. **Validar** balanceamento de novas magias
5. **Preparar** reset de personagens salvos (quando autorizado)

---

> **Nota:** Este levantamento não implementa nenhuma mudança. Todas as decisões de design já estão fechadas conforme `prompt-grimorio-espiral.md`.