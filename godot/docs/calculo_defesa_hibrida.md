# Cálculo da Defesa Híbrida — Arson RPG

## Fórmula

```
defesa_hibrida = parte_fixa + min(m_max, def_total / kK)
```

### Parâmetros

| Parâmetro | Valor | Descrição |
|-----------|-------|-------------|
| `kK` | 3.5 | Constante de normalização da defesa |
| `m_max` | 0.7 | Teto máximo da parte proporcional |
| `kFlat` | 0.1 | Fator para parte fixa |
| `piso` | 0.1 | Teto mínimo do dano recebido |

### Cálculo Passo a Passo

1. **Parte Fixa**: `parte_fixa = def_total × kFlat`
2. **Parte Proporcional**: `parte_prop = min(m_max, def_total / kK)`
3. **Defesa Híbrida**: `defesa_hibrida = parte_fixa + parte_prop`
4. **Dano Recebido**: `dano = max(1, round(poder × U(0.75, 1.0) - defesa_hibrida))`
5. **Teto Mínimo**: `dano >= poder × piso`

### Exemplo

Para um ataque de 100 e defesa total de 50:
- Parte fixa: `50 × 0.1 = 5`
- Parte proporcional: `min(0.7, 50/3.5) = min(0.7, 14.29) = 0.7`
- Defesa híbrida: `5 + 0.7 = 5.7`
- Dano bruto: `100 × U(0.75, 1.0) = 75 a 100`
- Dano recebido: `max(1, dano_bruto - 5.7) = 69.3 a 94.3`
- Teto mínimo: `max(dano, 10)` → mínimo é 10

## Arquivos Envolvidos

- `scripts/game/balanceamento.gd` - Implementação
- `scripts/game/rules.gd` - Chamada via `mitigar()`
- `data/balanceamento.json` - Parâmetros configuráveis

## Decisão do Desenvolvedor

> **⚠️ PENDENTE:** Teto de defesa - Definir valor final `piso` (atual: 0.1)

Considerado: `piso = 0.1` mantém o equipamento útil em todos os níveis, evitando que equipes altas tornem dano irrelevante.