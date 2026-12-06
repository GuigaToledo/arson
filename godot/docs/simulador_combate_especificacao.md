# Especificação do Simulador de Combate

## Visão Geral

O simulador de combate é um sistema determinístico que replica precisamente os cálculos de dano em tempo real, permitindo testes balanceados e previsão de resultados.

## Arquitetura

### Componentes Principais

```
┌─────────────────────────────────────────────────────────────┐
│                    SIMULADOR DE COMBATE                     │
├─────────────────────────────────────────────────────────────┤
│  INPUT  │  PROCESSAMENTO  │  CÁLCULOS  │  OUTPUT            │
└─────────────────────────────────────────────────────────────┘
```

### Estrutura de Dados

```gdscript
class SpellData:
    nome: String
    nivel: int              # Nível da magia
    tipo: SpellType         # Single, Area, Fused, Primordial
    elemento: ElementType   # fogo, agua, etc.
    poder_base: float       # Dano base
    custo_mana: int
    tempo_recarga: float
   alcance: float
    area: float             # Raio da área (0 = single target)

class CombatEntity:
    id: String
    tipo: EntityType        # Player, Monster, Summon
    nivel: int
    elemento: ElementType
    vida_atual: int
    vida_maxima: int
    defesa: int
    ataque: int
    magia: int
    speed: float
    mana_atual: int
    mana_maxima: int
    estado: List<StatusEffect>
    buffs: List<Buff>
    cooldowns: Dictionary  # spell_name -> time_remaining
```

## Fórmulas de Cálculo

### Dano Base de Magia

```gdscript
func calcular_dano_base(esp?: SpellData, entidade: CombatEntity) -> float:
    var base = esp.poder_base
    var nivel_factor = 1.0 + (esp.nivel - 1) * 0.08
    var magia_factor = 0.7 + (entidade.magia * 0.006)
    var rng = seed_random(entidade.id + esp.nome)  # DETERMINISTICO
    var variacao = rng.randf_range(0.75, 1.0)
    
    return base * nivel_factor * magia_factor * variacao
```

### Dano de Defesa Híbrida

```gdscript
func calcular_defesa_hibrida(esp?: SpellData, defesa_alvo: int, 
                              nivel_diferenca: int, elemento_atacante: ElementType,
                              elemento_alvo: ElementType) -> float:
    # Fator de nível
    var nivel_factor: float
    if nivel_diferenca <= 0:
        nivel_factor = max(0.5, 1 + 0.02 * nivel_diferenca)
    else:
        nivel_factor = min(4.0, 1 + 0.07 * pow(nivel_diferenca, 1.1))
    
    # Multiplicador elementar
    var elemento_mult = calcular_multiplicador_elemento(
        elemento_atacante, elemento_alvo)
    
    # Defesa física vs mágica
    var tipo_ataque = esp?.tipo ?? AttackType.Physical  # Player attack fallback
    var defesa_final = 0.0
    
    if tipo_ataque == AttackType.Physical:
        defesa_final = defesa_alvo * 0.85
    else:
        defesa_final = defesa_alvo * 0.65
    
    # Cap mecânico
    var cap_absoluto = defesa_alvo * 0.3
    var mitigacao_proporcional = defesa_final * 0.25
    
    defesa_final = min(cap_absoluto, mitigacao_proporcional) + (defesa_alvo * 0.08)
    
    return defesa_final * nivel_factor * elemento_mult
```

### Multiplicador Elemental

```gdscript
func calcular_multiplicador_elemento(elemento_atacante: ElementType,
                                      elemento_alvo: ElementType) -> float:
    if elemento_atacante == elemento_alvo:
        return 1.5  # Same element bonus
    
    # Tabela de weakneses e resistencias
    match (elemento_atacante, elemento_alvo):
        (Element.FIRE, Element.WATER): return 0.55  # Water resists fire
        (Element.WATER, Element.FIRE): return 1.4   # Fire weak vs water
        (Element.WIND, Element.EARTH): return 0.55  # Earth resists wind
        (Element.EARTH, Element.WIND): return 1.4   # Wind weak vs earth
        (Element.LIGHT, Element.FIRE): return 0.55  # Light resists fire
        (Element.FIRE, Element.LIGHT): return 1.4   # Light weak vs fire
        _: return 1.0
    return 1.0
```

### Dano Final

```gdscript
func calcular_dano_final(dano_anticipado: float, defesa: float,
                          entidade_atacante: CombatEntity,
                          entidade_alvo: CombatEntity,
                          spell: SpellData? = null) -> int:
    var rng = seed_random(entidade_atacante.id + entidade_alvo.id + 
                           Time.get_ticks_msec())
    var variacao = rng.randf_range(0.75, 1.0)
    
    var dano_bruto = dano_anticipado * variacao
    var dano_aprimorado = max(1, round(dano_bruto - defesa))
    
    # Aplicar bônus de nível diferencial
    var nivel_diff = entidade_atacante.nivel - entidade_alvo.nivel
    
    if nivel_diff > 0:
        var mult_dano = max(0.25, 1 / (1 + 0.035 * nivel_diff))
        dano_aprimorado = floor(dano_aprimorado * mult_dano)
    
    # Aplicar crítico (se houver)
    if entidade_atacante.buffs.has("CRIT_BOOST"):
        dano_aprimorado = floor(dano_aprimorado * 1.35)
    
    return dano_aprimorado
```

## Estrutura de Combate

### Turnos

1. **Iniciação**: Ordenado por speed (mais alto primeiro)
2. **Executar ação**: Análise de alvo e dano
3. **Aplicar efeitos**: Status, buffs, mana
4. **Fim de turno**: Renovar buffs, recarregar cooldowns

### Sistema de Prioridade

```gdscript
func ordenar_prioridade(entidades: Array) -> Array:
    entidades.sort_custom(func(a, b): return a.speed > b.speed)
    return entidades
```

## Dados de Teste Predefinidos

### Casos de Batalha Simples

```json
{
  "test_1": {
    "descricao": "Player lvl 10 vs Mob lvl 10",
    "player": {
      "nivel": 10,
      "vida": 120,
      "defesa": 8,
      "ataque": 15,
      "magia": 22,
      "speed": 6
    },
    "mob": {
      "nivel": 10,
      "vida": 80,
      "defesa": 6,
      "ataque": 14,
      "magia": 10,
      "speed": 4
    },
    "magia": "Fogo Básico",
    "esperado": "Dano 18-24, vida mob 56-64"
  }
}
```

## Validação de Determinismo

### Seeds de Teste

```gdscript
# Teste 1: Mesmo combate, 10 execuções
func test_determinismo() -> bool:
    var seed_original = SeedManager.get_seed()
    var resultados = []
    
    for i in range(10):
        SeedManager.set_seed(12345)  # Seed fixo
        var resultado = executar_combate(test_data)
        resultados.append(resultado)
    
    SeedManager.set_seed(seed_original)
    
    # Todos os resultados devem ser idênticos
    for r in resultados:
        if r != resultados[0]:
            return false
    return true
```

## Formato de Output

### Relatório de Combate

```json
{
  "combate_id": "sim_20261204_001",
  "timestamp": 1701686400,
  "turnos": [
    {
      "turno": 1,
      "acoes": [
        {
          "ator": "Player",
          "acao": "Fogo Básico",
          "alvo": "Mob",
          "dano": 22,
          "vida_resultante": 58
        }
      ]
    }
  ],
  "vencedor": "Player",
  "duracao_turnos": 3,
  "dano_total": {"Player": 66, "Mob": 0},
  "deterministic": true
}
```

## Integração com Balanceamento

### CSV de Output

```
turno,ator,acao,alvo,dano_causado,vida_antes,vida_dps,buff_applies,critico
1,Player,Fogo Básico,Mob,22,80,58,,false
1,Mob,Ataque Físico,Player,14,120,106,,false
2,Player,Fogo Básico,Mob,19,58,39,,false
...
```

## Considerações Técnicas

### Performance
- Cache de cálculos: `dicionario_cache[(entity_id, spell_name)] = dano_calculado`
- Pre-cálculo de XP para níveis 1-800 em array estático
- Seeds determinísticos baseados em hash de dados

### Precisão
- Todos os valores monetários e de dano usam `floor()` ou `round()` consistentemente
- RNG seed é sempre: `hash(entidade_id + action_id + timestamp)`
- Não há variação de fome ou stamina em combate

### Extensibilidade
- Novos elementos adicionados via dictionary de multiplicadores
- Novas classes via herança de CombatEntity
- Novas magias via SpellData + sistema de tipos