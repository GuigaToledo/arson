# Cálculo da Diferença de Nível — Arson RPG

## Fórmula Contínua (v2)

Substitui o degrau x2/x5 por uma curva contínua mais suave.

### Para o Jogador (monstro vs jogador)

```
Se d <= 0:  multiplo = max(0.5, 1 + 0.02 × d)
Se d > 0:   multiplo = max(0.25, 1 / (1 + 0.035 × d))
```

Onde:
- `d = nível_monstro - nível_jogador` (pode ser negativo)
- `d <= 0`: jogador é mais forte (dano recebido menor, XP ganho maior)
- `d > 0`: monstro é mais forte (dano recebido maior, XP ganho menor)

### Para o Monstro (jogador vs monstro)

```
multi_dano_monstro = 
  Se d <= 0:  max(0.5, 1 + 0.02 × d)
  Se d > 0:   min(4.0, 1 + 0.07 × d^1.1)
```

### Para XP de Monstro

```
multi_xp_monstro = multi_bonus_nivel(d)
```

## Tabela de Valores

| Diferença (d) | Dano Recebido | XP Ganho | Dano Monstro |
|---------------|---------------|----------|--------------|
| -50 (50 abaixo) | 0.0 (mín: 0.5) | 0.0 | 0.5× |
| -30 | 0.4 | 0.4 | 0.5× |
| -20 | 0.6 | 0.6 | 0.5× |
| -10 | 0.8 | 0.8 | 0.8× |
| -5 | 0.9 | 0.9 | 0.9× |
| 0 (mesmo nível) | 1.0 | 1.0 | 1.0× |
| +5 | 0.85 | 0.85 | 1.24× |
| +10 | 0.73 | 0.73 | 1.44× |
| +20 | 0.59 | 0.59 | 1.77× |
| +30 | 0.50 | 0.50 | 2.17× |
| +50 | 0.40 | 0.40 | 3.16× |

## Justificativa

1. **Evita grind crescente inviável**: Monstro 30 níveis acima ainda causa dano razoável
2. **Incentiva caça responsável**: Jogador 20 níveis acima não é invulnerável
3. **XP não explode**: Diferença negativa limita multiplicador a 0.5 mínimo
4. **Dano monstro limitado**: Máximo 4× evita que monstros de alto nível sejam imbatíveis

## Arquivos Envolvidos

- `scripts/game/balanceamento.gd` - Implementação
- `scripts/game/rules.gd` - Chamadas via `nivel_dano_recebido()`, `nivel_xp()`
- `data/balanceamento.json` - Parâmetros configuráveis

## Decisão do Desenvolvedor

> **⚠️ PENDENTE:** Ajustar multiplicador de XP para evitar incentivo a caça excessiva?

Proposta: Manter curva atual, mas monitorar se jogadores ficam "grudando" em zonas de XP ótimo.