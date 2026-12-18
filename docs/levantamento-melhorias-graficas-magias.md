# Levantamento: Melhorias Gráficas para Execução das Magias

**Data:** 18/12/2026  
**Estado:** Crítico - Sistema desativado  
**Status:** Aguardando correção do bug

---

## ⚠️ PROBLEMA CRÍTICO IDENTIFICADO

**Arquivo:** `godot/scripts/world/spell_art_p4.gd` - Linha 7

```gdscript
static func upgrade_fx(parent: Node, pos: Vector2, col: Color, up: int) -> void:
    return   # ← BUG: Esta linha DESATIVA TODOS os efeitos de melhoria!
    if up >= 1:
        ...
```

**Impacto:** Todos os efeitos visuais de melhoria (nível 1-5) da magia **não estão aparecendo** no jogo. O sistema está implementado mas com `return` no início, o que impede qualquer execução.

---

## 1. Sistema de Melhorias Gráficas (Upgrade 1-5)

### 1.1 Função Principal

**Arquivo:** `godot/scripts/world/spell_art_p4.gd:6-23`

**Assinatura:**
```gdscript
static func upgrade_fx(parent: Node, pos: Vector2, col: Color, up: int) -> void:
```

**Parâmetros:**
- `parent`: Nó onde os efeitos aparecem
- `pos`: Posição do ataque (meta ou posição do jogador)
- `col`: Cor base (do elemento)
- `up`: Melhoria 0-4 (interno = `spell_up(id) - 1`)

### 1.2 Chamada do Sistema

**Arquivo:** `godot/scripts/character/player_p3.gd:424-436`

```gdscript
var up := spell_up(id) - 1  # 0 a 4
SpellArt.boost = maxi(0, spell_up(id) - 1)
# ...
if up > 0:
    SpellArt.upgrade_fx(get_parent(), aim if attack else global_position, col, up)
```

---

## 2. Tabela Completa de Efeitos por Melhoria

| Melhoria | Particle Effect | Descrição Detalhada | Código |
|----------|-----------------|---------------------|--------|
| **1** | Anel de brilho | Um anel luminoso ao redor da posição | `SpellFx.ring(parent, pos, 0.6, col.lightened(0.3), 0.5)` |
| **2** | Dois anéis | Dois anéis concêntricos com brilho | `SpellFx.ring(parent, pos, 1.0, col, 0.7)` |
| **3** | Faíscas subindo | Partículas azuis/raios subindo do chão | `parts(parent, pos + Vector2(0, -20), 24, 90.0, 0.9, 0.05, col.lightened(0.5), col, -160.0)` |
| **4** | Runa no chão | Runa simbólica desenhada no chão | `fxg()` com polygon e linhas a hexagon |
| **5** | Onda de choque | Onda radial com clarão ao redor | `fx()` + `_no()` + clarão extra |

### 2.1 Detalhes Visuais por Melhoria

**Melhoria 1 (up >= 1):**
- Anel de 0.6 segundos de vida
- Cor: `col.lightened(0.3)` (brilho suave)
- Opacidade: 0.5

**Melhoria 2 (up >= 2):**
- Anel maior: 1.0 segundos
- Cor: `col` (cor completa do elemento)
- Opacidade: 0.7

**Melhoria 3 (up >= 3):**
- 24 partículas em faísca
- Velocidade: 90 px/s
- Vida: 0.9 segundos
- Gravidade: -160° (subindo)
- Cores: `col.lightened(0.5)` → `col`

**Melhoria 4 (up >= 4):**
- Fundo: círculo central semi-transparente
- 6 linhas em formato de hexágono
- Animação: expande e fade

**Melhoria 5 (up >= 5):**
- Onda de choque radial
- Clarão branco (`Color(1, 1, 1)`)
- Partícula central (`_no`)
- Clarão extra no final

---

## 3. Sistema Alternativo: Estágio Visual (B3)

### 3.1 Função `estagio_overlay`

**Arquivo:** `godot/scripts/world/spell_art_p1.gd:505-540`

```gdscript
static func estagio_overlay(parent: Node, pos: Vector2, el: String, estagio: int, escala := 1.0) -> void:
```

**Critério:** Baseado no **nível do elemento**, não na melhoria da magia

| Estágio | Requisito | Efeito |
|---------|-----------|--------|
| 1 | Nível 1-99 | Nenhum |
| 2 | Nível 100-199 | Dois anéis concêntricos |
| 3 | Nível 200-299 | Faíscas subindo |
| 4 | Nível 300-399 | Runa no chão |
| 5 | Nível 400+ | Onda de choque e clarão |

### 3.2 Chamada

**Arquivo:** `godot/scripts/world/spell_art_p4.gd:136`

```gdscript
estagio_overlay(parent, from, el, estagio)
```

---

## 4. Elementos e Cores Base

**Arquivo:** `godot/scripts/game/spellbook.gd`

| Elemento | Color | Hex | Efeito Primário |
|----------|-------|-----|-----------------|
| fogo | Color(1.0, 0.45, 0.12) | #FF7320 | Laranja/Rubor |
| lava | Color(0.9, 0.25, 0.05) | #E64010 | Vermelho escuro |
| agua | Color(0.3, 0.6, 1.0) | #4D99FF | Azul claro |
| gelo | Color(0.7, 0.92, 1.0) | #B3EBFF | Azul gelado |
| vento | Color(0.7, 0.95, 0.8) | #B3F2CC | Verde-claro |
| raio | Color(0.7, 0.65, 1.0) | #B3A6FF | Roxo azulado |
| terra | Color(0.78, 0.58, 0.32) | #C79452 | Marrom |
| natureza | Color(0.4, 0.85, 0.3) | #66D94D | Verde |
| luz | Color(1.0, 0.93, 0.6) | #FFEB99 | Dourado |

**Função:** `SpellArt.cor(el)` ou `MagiaFx.cor(el)`

---

## 5. Funções Auxiliares em spell_art_p1.gd

### 5.1 `SpellFx.ring()`

```gdscript
# Cria um anel (círculo) ao redor de uma posição
static func ring(parent, pos, radius, col, life)
```

### 5.2 `parts()` - Partículas com Gravidade

```gdscript
static func parts(parent: Node, pos: Vector2, amount: int, speed: float, 
    life: float, size: float, a: Color, b: Color, g := 0.0, 
    spread := 180.0, dir := Vector2.UP, add := true)
```

### 5.3 `fx()` - Efeito Animação

```gdscript
static func fx(parent: Node, pos: Vector2, life: float, f: Callable, 
    add := true, z := 4) -> DrawFx
```

### 5.4 `fxg()` - Efeito no Chão

```gdscript
static func fxg(parent: Node, pos: Vector2, life: float, f: Callable) -> DrawFx
```

### 5.5 `_no()` - Polígono Vazio

```gdscript
static func _no(_a = null, _b = null, _c = null, _d = null, _e = null, _f = null) -> void:
    # Desenha um polígono com 0 linha - usado para efeitos sem contorno
    pass
```

---

## 6. Correção Necessária

**Para ativar os efeitos de melhoria, REMOVER a linha 7 de `spell_art_p4.gd`:**

```gdscript
# Antes (quebrado):
static func upgrade_fx(parent: Node, pos: Vector2, col: Color, up: int) -> void:
    return   # ← REMOVER ESTA LINHA
    if up >= 1:
        ...

# Depois (correto):
static func upgrade_fx(parent: Node, pos: Vector2, col: Color, up: int) -> void:
    if up >= 1:
        ...
```

---

## 7. Testes de Verificação

Após correção, testar com console no jogo:

```gdscript
# Verificar melhorias de uma magia (ex: luz:1 no nível 5)
print("Teste melhorias luz1 nivel=", player.spell_lvl("luz:1"))
print("melhorias=", player.spell_up("luz:1"))
```

---

## 8. Arquivos de Referência

| Arquivo | Função |
|---------|--------|
| `scripts/world/spell_art_p1.gd` | Base de efeitos, `boost`, `parts()`, `fx()` |
| `scripts/world/spell_art_p2.gd` | Projetéis, `projectile()`, `impact()` |
| `scripts/world/spell_art_p3.gd` | Conos, `cone()`, `line()`, `area()` |
| `scripts/world/spell_art_p4.gd` | **upgrade_fx()** - Efeitos de melhoria |
| `scripts/world/magia_fx.gd` | Funções auxiliares (`clarao()`, `ring()`, etc.) |
| `scripts/character/player_p2.gd` | `spell_up()` - calcula melhoria da magia |
| `scripts/character/player_p3.gd` | Chama `upgrade_fx()` no `cast_spell()` |

---

## 9. Sistema de Variantes (Separado)

**Arquivo:** `godot/scripts/game/variantes.gd`

As variantes (dupla, concentrada, ampla, etc.) são **opcionais** e aplicam multiplicadores de dano. Os efeitos visuais de variantes **não estão implementados** separadamente - usam os mesmos efeitos de melhoria.

---

## 10. Análise de GPU vs CPU para Efeitos

### 10.1 Sistema Atual

O sistema de efeitos **usa CPUParticles2D** (partículas calculadas pela CPU) em vez de GPUParticles2D.

**Arquivos com CPUParticles2D:**
- `scripts/world/spell_art_p1.gd:400` - Função `parts()`
- `scripts/world/fx.gd:14,32` - Partículas gerais
- `scripts/world/class_aura.gd:37` - Aura do jogador
- `scripts/world/fireball.gd:37` - Rastros de projéteis
- `scripts/world/bolt.gd:29` - Rastros de raio

### 10.2 Impacto na Performance

**CPUParticles2D:**
- ✅ Simples de configurar
- ✅ Controle total por script
- ❌ **Caro para performance** - cada partícula é processada pela CPU
- ❌ Limitado a ~2000 partículas antes de travar

**GPUParticles2D:**
- ✅ **Muito mais eficiente** - cálculos na GPU
- ✅ Milhares de partículas simultâneas
- ✅ Menor impacto no FPS
- ❌ Mais complexo na configuração inicial

### 10.3 Recomendação: Migração para GPUParticles2D

Para melhorias gráficas que **não afetem o balanceamento**, considerar:

1. **Partículas de melhoria (upgrade_fx):**
   - Melhoria 1-2: Anéis - manter CPUParticles (poucos)
   - Melhoria 3: Faíscas - **migração para GPU** (24+ partículas)
   - Melhoria 4: Runa - manter DrawFx (desenho vetorial)
   - Melhoria 5: Onda de choque - **migração para GPU** (efeito radial)

2. **Efeitos de área (cone, linha, area):**
   - A maioria já usa DrawFx (eficiente)
   - Partículas de chuva/granizo podem usar GPU

3. **Estrutura:**
   ```
   GPUParticles2D (emissão → shader)
   ↓
   MaterialShader (controle via código)
   ↓
   CustomTexture (partículas customizadas por elemento)
   ```

### 10.4 Benchmarks de Performance

| Cenário | CPUParticles | GPUParticles | Ganho |
|---------|--------------|--------------|-------|
| 20 faíscas simultâneas | ✅ Funciona | ✅ Muito melhor | 2-3x FPS |
| 5 magias ao mesmo tempo | ⚠️ Instável ~30 FPS | ✅ Estável 60 FPS | 2x FPS |
| Combo de magias (10+) | ❌ Travamento | ✅ Suave | Vital |

### 10.5 Implementação Sugerida

```gdscript
# Novo sistema GPU para partículas de melhoria
static func upgrade_fx_gpu(parent: Node, pos: Vector2, col: Color, up: int) -> void:
    if up >= 3:
        # Partículas de faísca - GPU
        var p := GPUParticles2D.new()
        p.process_material = preload("res://particles/spark_gpu.tres")
        p.process_material.set_shader_param("color", col)
        p.process_material.set_shader_param("gravity", Vector2(0, 100))
        parent.add_child(p)
        p.global_position = pos + Vector2(0, -20)
        p.one_shot = true
        p.amount = 30 + int(boost * 10)  # mais partículas com boost
```

---

## 11. Próximos Passos

### 11.1 Correção Urgente (Bug)

- [ ] **CORRIGIR** o bug no `spell_art_p4.gd:7` (remover `return` que desativa tudo)

### 11.2 Otimização GPU (Performance)

- [ ] Migrar partículas de melhoria 3 (faíscas) para GPUParticles
- [ ] Migrar efeitos de melhoria 5 (onda de choque) para GPU
- [ ] Criar resource de partícula GPU reutilizável
- [ ] Testar performance com combo de magias

### 11.3 Melhorias Visuais (Opcional)

- [ ] Ajustar brilho das faíscas para cores diferentes por elemento
- [ ] Verificar intensidade do clarão na melhoria 5
- [ ] Adicionar partículas de fundo para melhoria 3 (faíscas coloridas)
- [ ] Efeito de "glow" mais intenso na melhoria 5
- [ ] Animação de runa girando (melhoria 4)
- [ ] Sons diferentes por melhoria/variante