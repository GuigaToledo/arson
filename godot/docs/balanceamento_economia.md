# Balanceamento da Economia

## Visão Geral

O sistema econômico do jogo é baseado em progressão determinística para garantir consistência em jogos P2P.

## Curvas de Progressão

### Experiência (XP)

**Fórmula XP v2:**
```
XP_necessario(lvl) = 120 * (lvl - 1) ^ 2.5
```

**Curva acumulada (XP total para chegar ao nível):**
```
XP_total(lvl) = Σ(i=1 to lvl-1) [120 * (i - 1) ^ 2.5]
```

| Nível | XP de Nível | XP Total | Duração Estimada ( mobs de lvl equivalente ) |
|-------|-------------|----------|---------------------------------------------|
| 1     | 0           | 0        | -                                           |
| 10    | 16,200      | ~85,000  | 25-30 mobs                                  |
| 20    | 94,771      | ~650,000 | 80-100 mobs                                 |
| 50    | 675,000     | ~12,000,000 | 350-400 mobs                              |
| 100   | 5,395,000   | ~100,000,000 | 2,800-3,000 mobs                         |
| 200   | 62,500,000  | ~2,000,000,000 | 18,000 mobs                              |
| 500   | 1,100,000,000 | ~50,000,000,000 | 350,000 mobs                           |
| 800   | 11,250,000,000 | ~800,000,000,000 | 4,500,000 mobs                         |

### Ouro (Gold)

**Drop de ouro por morto:**
```
Gold_base = max(5, floor(ataque_do_mob * random(0.5, 1.2)))
Gold_nível = Gold_base * max(0.8, 1 + 0.015 * (player_level - mob_level))
```

**Drop de ouro por equipamento (valor destruição):**
- Itens de nível 1-50: 2-15% do valor de compra
- Itens de nível 51-150: 3-25% do valor de compra
- Itens de nível 151+: 5-40% do valor de compra

### Preços de Equipamentos

**Fórmula de preço base:**
```
Preco_base = (vida_base + defesa_base + mana_base + magia_base) * 15 * nivel
Bonus = multiplicador_set * (1 + 0.15 * (nivel / 25))
Preco_final = Preco_base * Bonus
```

| Nível | Preço Base (equipamento) | Exemplo |
|-------|--------------------------|---------|
| 10    | ~600 ouro               | Andarilho dos Ventos |
| 50    | ~30,000 ouro            | Equipamento médio |
| 100   | ~150,000 ouro           | Equipamento avançado |
| 250   | ~2,500,000 ouro         | Mestre Supremo |

## Rates de Drop

### Equipamentos

| Tipo de Drop | Chance Base | Comentários |
|--------------|-------------|-------------|
| Equipamento comum | 5% | Nível 1-25 |
| Equipamento raro | 2% | Nível 26-75 |
| Equipamento épico | 0.8% | Nível 76-150 |
| Equipamento lendário | 0.2% | Nível 151+ |
| Set completo | 0.05% | 4 peças do mesmo set |

### Recursos de Crafting

| Recurso | Mobtipo | Taxa de Drop |
|---------|---------|--------------|
| Frasco de Mana | Monstros mágicos | 45% |
| Minério comum | Monstros de terra | 35% |
| Minério precioso | Monstros avançados | 12% |
| Essência elementar | Monstros bosses | 8% |
|gemas_pratas | 5% | 2% |
| Esmeralda | 0.5% | 0.1% |

## Progressão de Economia

### Ciclo Básico
1. **Exploração** → Mata mobs, coleta ouro e equipamentos
2. **Desfecho** → Vende itens non-needed, compra upgrade de equipamento
3. **Reinvestimento** → Nova equipamento permite batalhas mais altas

### Ponto de Equilíbrio
- **Nível 25**: Primeiro equipamento completo (Andarilho)
- **Nível 50**: Equipamento raro disponível
- **Nível 100**: Equipamento épico viável
- **Nível 200**: Equipamento lendário alcançável

## Sistema de Subasta (Opcional)

Para servers online:
- Taxa fixa: 5% do valor de venda
- Taxa variável: 2-15% baseada no volume de negócios
- Limite diário: 500.000 ouro sem taxas adicionais

## Considerações Técnicas

### Determinismo P2P
Para garantir consistência em jogos P2P, todos os valores monetários são calculados deterministicamente:

```gdscript
func calcular_drop_gold(mob_level: int, player_level: int) -> int:
    var base = max(5, mob_level * 12)
    var rng = seed_random(mob_level * 1000 + player_level)
    var variacao = rng.randf_range(0.5, 1.2)
    var nivel_diff = player_level - mob_level
    var bonus = max(0.8, 1 + 0.015 * nivel_diff)
    return floor(base * variacao * bonus)

func calcular_preco_equipamento(set_data: Dictionary) -> int:
    var base = (set_data.vida_base + set_data.defesa_base + 
                set_data.mana_base + set_data.magia_base) * 15 * set_data.nivel
    var multiplicador = get_set_multiplicador(set_data.conjunto)
    var bonus = multiplicador * (1 + 0.15 * (set_data.nivel / 25.0))
    return floor(base * bonus)
```

## Análise de Balanceamento

### Pontos Fortes
- Progressão exponencial de XP permite long session
- Gold drop variável incentiva combate de nível similares
- Preços escalonados previnem inflation

### Riscos de Imbalance
- **Inflado de ouro**: Níveis altos podem gerar mais ouro do que gastam
- **Inflação de itens**: Taxas de drop altas no final podem tornar equipamentos baratos demais
- **Inflação de XP**: Níveis muito altos podem ter XP excessivamente alto

### Ajustes Recomendados
- Monitorar ratio ouro/gasto por equipamento a cada 50 níveis
- Ajustar rates de drop se média de ouro por sessão > 200% do gasto esperado
- Rebalancear preços se tempo médio para equipamento > 3-4 horas de sessão

## Equipamentos por Faixa de Preço

| Faixa de Preço | Equipamentos | Nível Recomendado |
|----------------|--------------|-------------------|
| 500-2.000 ouro | Andarilho, Arcanista | 10-15 |
| 2.000-15.000 ouro | Guardião, Cataclismo | 20-30 |
| 15.000-100.000 ouro | Sacerdote, Cavaleiro | 40-65 |
| 100.000-500.000 ouro | Druida, Mago das Chamas | 65-110 |
| 500.000+ ouro | Mestres e Supremos | 150+ |