# Balanceamento de Equipamentos por Conjuntos

## Resumo Executivo

Este documento descreve os 25 conjuntos de equipamentos projetados para a Phase 1, organizados por nível de requisito e classe, baseados nas curvas de progressão definidas em `item_curva.gd`.

## Elementos e Classes

| Classe | Elemento 1 | Elemento 2 | Fusão Nível 31 |
|--------|-----------|-----------|----------------|
| Fogo   | Fogo      | Lava      | Fogo-Agua      |
| Água   | Água      | Gelo      | Fogo-Agua      |
| Vento  | Vento     | Raio      | Fogo-Vento     |
| Terra  | Natureza  | Terra     | Vento-Terra    |

## Progressão de Níveis

Os conjuntos estão distribuídos em 5 faixas de nível:
- **Levels 10-40**: 6 conjuntos (4 iniciativos + 2 intermediários)
- **Levels 45-85**: 6 conjuntos (4 intermediários + 2 avançados)
- **Levels 90-130**: 4 conjuntos (4 avançados)
- **Levels 140-190**: 4 conjuntos (4 de alto nível)
- **Levels 210-250**: 5 conjuntos (5 épicos)

## Fórmulas de Progressão

Baseado em `item_curva.gd`:
- **Vida**: [0, 0.38, 0.16, 0, 0.22, 0.05, 0.14, 0, 0, 0.05, 0.05, 0.05] × nível
- **Defesa**: [0.14, 0.27, 0.12, 0.08, 0.15, 0.08, 0.10, 0, 0.06, 0.05, 0.06, 0.06] × nível
- **Mana**: [0.43, 0, 0, 0.24, 0, 0, 0, 0, 0.28, 0.05, 0.14, 0.14] × nível
- **Magia**: [0.12, 0.08, 0.04, 0.08, 0.07, 0.02, 0.06, 0.33, 0.16, 0.04, 0.06, 0.06] × nível

## Conjuntos Definidos

### Conjuntos Iniciatórios (Níveis 10-30)

#### 1. Andarilho dos Ventos (Nível 10) - Classe Vento
- **Peças**: Capuz Aprendiz, Peitoral Couro, Botas Couro, Capa Viagem
- **Atributos Base** (nível 10): Vida 20, Defesa 2, Velocidade 2
- **Bônus 2 Peças**: +6 Velocidade
- **Efeito 4 Peças**: A esquiva recarrega na metade do tempo e solta uma explosão do seu elemento no ponto de partida.

#### 2. Arcanista (Nível 15) - Todas as Classes
- **Peças**: Chapéu Feiticeiro, Manto Estudioso, Luvas Couro, Capa Estelar
- **Atributos Base** (nível 15): Mana 35, Magia 3, Defesa 1
- **Bônus 2 Peças**: +3 Magia
- **Efeito 4 Peças**: Magias de alvo único ricocheteiam em até dois inimigos próximos, com metade do dano.

#### 3. Guardião (Nível 20) - Classe Terra
- **Peças**: Elmo Ferro, Ombreiras Ferro, Calça Tecido, Botas Ligeiras
- **Atributos Base** (nível 20): Vida 55, Defesa 6, Magia 1
- **Bônus 2 Peças**: +90 Vida, +5 Defesa
- **Efeito 4 Peças**: Erguer o escudo solta uma onda que fere e controla os inimigos em volta.

#### 4. Cataclismo (Nível 30) - Classe Fogo
- **Peças**: Diadema Arcano, Manto Místico, Ombreiras Pedra, Saia Lobo Infernal
- **Atributos Base** (nível 30): Mana 40, Magia 5, Vida 35, Defesa 3
- **Bônus 2 Peças**: +4 Magia
- **Efeito 4 Peças**: Magias em área ecoam: explodem de novo um instante depois, com metade do dano.

### Conjuntos Intermediários (Níveis 40-75)

#### 5. Sacerdote da Aurora (Nível 40) - Classe Água
- **Peças**: Túnica da Aurora, Calças Levedades, Pulseiras de Ouro, Sandálias Sagradas
- **Atributos Base**: Mana 65, Vida 45, Defesa 4, Magia 4
- **Bônus 2 Peças**: +50 Vida
- **Efeito 4 Peças**: Curas em área curam 30% a mais.

#### 6. Cavaleiro das Sombras (Nível 45) - Classe Vento
- **Peças**: Capacete das Sombras, Braçadeiras Sombrias, Peito da Neblina, Botas Silenciosas
- **Atributos Base**: Defesa 18, Velocidade 12, Vida 60
- **Bônus 2 Peças**: +8 Velocidade
- **Efeito 4 Peças**: Inimigos atingidos têm 20% de dano de ataque reduzido por 5s.

#### 7. Mago das Chamas (Nível 50) - Classe Fogo
- **Peças**: Capuz das Chamas, Manto Ardente, Braceletes Infernais, Sandálias de Fogo
- **Atributos Base**: Mana 80, Magia 8, Defesa 5
- **Bônus 2 Peças**: +6 Mana
- **Efeito 4 Peças**: Dano de fogo incendeia inimigos por 3s.

#### 8. Guardião das Profundezas (Nível 55) - Classe Terra
- **Peças**: Armadura das Profundezas, Escudo de Basalto, Calça de Granito, Botas de Lava
- **Atributos Base**: Defesa 25, Vida 85, Magia 3
- **Bônus 2 Peças**: +15 Defesa
- **Efeito 4 Peças**: Escudo reduz dano em 40% e reflete 25% de dano.

#### 9. Feiticeira do Tempo (Nível 60) - Todas
- **Peças**: Relógio Cósmico, Tunica Temporal, Pulseiras da Era, Calças do Fluxo
- **Atributos Base**: Mana 95, Velocidade 8, Defesa 6
- **Bônus 2 Peças**: +4 Velocidade
- **Efeito 4 Peças**: Redução de 30% no tempo de recarga de magias.

#### 10. Druida da Selva (Nível 65) - Classe Natureza
- **Peças**: Coroa da Selva, Veste da Flora, Bracelete da Vida, Sandálias da Natureza
- **Atributos Base**: Vida 75, Defesa 5, Mana 50
- **Bônus 2 Peças**: +40 Vida
- **Efeito 4 Peças**: Curas curam 50% mais e cura bônus ao usar magias de água.

### Conjuntos Avançados (Níveis 90-130)

#### 11. Arcanista Celestial (Nível 90) - Classe Luz
- **Peças**: Diadema Celestial, Manto Dorativo, Braceletes da Luz, Sandálias Angelicais
- **Atributos Base**: Mana 120, Magia 12, Defesa 8, Vida 70
- **Bônus 2 Peças**: +8 Magia
- **Efeito 4 Peças**: Dano puro ignora defesa e cura 20% do dano causado.

#### 12. Mestre das Elementais (Nível 95) - Todas
- **Peças**: Capuz Elemental, Armadura Primordial, Panturélhas de Elemento, Capa das Quatro Fases
- **Atributos Base**: Mana 110, Magia 10, Defesa 10, Vida 90
- **Bônus 2 Peças**: +5 em todos os atributos
- **Efeito 4 Peças**: Concede bônus de +15% para cada elemento da classe.

#### 13. Protetor da Montanha (Nível 100) - Classe Terra
- **Peças**: Capacete de Granito, Peitoral de Rocha, Calças de Granito, Botas de Pedra
- **Atributos Base**: Defesa 40, Vida 130, Magia 5
- **Bônus 2 Peças**: +20 Defesa
- **Efeito 4 Peças**: Escudo ganha 150% de absorção e dura 25s.

#### 14. Alquimista das Chamas (Nível 105) - Classe Fogo
- **Peças**: Luvas Alquímicas, Camisa Ardente, Calças de Cenário, Botas de Fogo
- **Atributos Base**: Mana 105, Magia 8, Defesa 7, Vida 80
- **Bônus 2 Peças**: +7 Mana
- **Efeito 4 Peças**: Elementais convocados ganham +40% vida e atacam mais rápido.

#### 15. Mestre da Tempestade (Nível 110) - Classe Vento
- **Peças**: Capacete da Tormenta, Manto Aéreo, Braceletes do Céu, Botas do Vento
- **Atributos Base**: Defesa 12, Velocidade 18, Mana 95, Magia 7
- **Bônus 2 Peças**: +10 Velocidade
- **Efeito 4 Peças**: Quando voa, dano aumenta 25% e recarga cai 20%.

#### 16. Sacerdote das Águas (Nível 115) - Classe Água
- **Peças**: Túnica das Águas, Calças do Abismo, Pulseira da Corrente, Botas das Marés
- **Atributos Base**: Mana 115, Vida 95, Defesa 8, Magia 6
- **Bônus 2 Peças**: +6 Magia
- **Efeito 4 Peças**: Curas curam 60% mais e dão +40% de resistência a dano de fogo.

### Conjuntos de Alto Nível (Níveis 140-190)

#### 17. Guardião Estelar (Nível 140) - Todas
- **Peças**: Armadura Estelar, Capacete Galáctico, Panturélhas Nebulosas, Botas Cósmicas
- **Atributos Base**: Defesa 55, Vida 165, Mana 130, Magia 15
- **Bônus 2 Peças**: +10 em todos os atributos
- **Efeito 4 Peças**: Imunidade a efeitos de controle por 3s a cada 30s.

#### 18. Mago Primordial (Nível 150) - Todas
- **Peças**: Diadema Primal, Manto das Profundezas, Braceletes Aniqua, Capa do Infinito
- **Atributos Base**: Mana 150, Magia 18, Defesa 12, Vida 110
- **Bônus 2 Peças**: +12 Magia
- **Efeito 4 Peças**: Primordiais ganham +30% dano e custo de mana -25%.

#### 19. Colosso de Terra (Nível 160) - Classe Terra
- **Peças**: Armadura de Montanha, Capacete de Pedra, Calças de Granito, Botas de Basalto
- **Atributos Base**: Defesa 70, Vida 200, Magia 8
- **Bônus 2 Peças**: +25 Defesa
- **Efeito 4 Peças**: Golpes recebidos curam 30% do dano em vida (máximo 15% HP).

#### 20. Fogo Celestial (Nível 170) - Classe Fogo
- **Peças**: Armadura Flamejante, Capacete Infernal, Braceletes Devoradores, Botas de Fogo
- **Atributos Base**: Mana 140, Magia 20, Defesa 15, Vida 120
- **Bônus 2 Peças**: +15 Magia
- **Efeito 4 Peças**: Queimadura causa dano crítico adicional de 50%.

#### 21. Ventus Máximo (Nível 180) - Classe Vento
- **Peças**: Armadura do Céu, Capacete da Tempestade, Braceletes do Vórtice, Botas da Tormenta
- **Atributos Base**: Defesa 10, Velocidade 25, Mana 135, Magia 12
- **Bônus 2 Peças**: +15 Velocidade
- **Efeito 4 Peças**: Quando ataca, gera uma rajada de vento que dana inimigos próximos.

#### 22. Sagrada das Águas (Nível 190) - Classe Água
- **Peças**: Armadura Aquática, Coroa das Profundezas, Pulseira da Maré, Botas dos Oceanos
- **Atributos Base**: Mana 145, Vida 135, Defesa 12, Magia 14
- **Bônus 2 Peças**: +10 Mana
- **Efeito 4 Peças**: Cura líquida aumenta em 100% e dura 20% mais tempo.

### Conjuntos Épicos (Níveis 210-250)

#### 23. Armadura dos Deuses (Nível 210) - Classe Luz
- **Peças**: Armadura Celestial, Capacete da Salvação, Braceletes da Graça, Botas da Benção
- **Atributos Base**: Defesa 65, Vida 180, Mana 180, Magia 22
- **Bônus 2 Peças**: +15 em todos os atributos
- **Efeito 4 Peças**: Cada cura dá um escudo que absorve dano = 50% da cura.

#### 24. Guardião das 4 Elementas (Nível 230) - Todas
- **Peças**: Armadura Elemental, Capacete das 4 Cavernas, Braceletes Primordiais, Botas do Elemento
- **Atributos Base**: Defesa 75, Vida 200, Mana 160, Magia 20
- **Bônus 2 Peças**: +20 em todos os atributos
- **Efeito 4 Peças**: Cada elemento da classe fornece +10% dano e +5% defesa adicional.

#### 25. Mestre Supremo (Nível 250) - Todas
- **Peças**: Armadura da Eternidade, Capacete da Verdade, Braceletes do Infinito, Botas da Ascensão
- **Atributos Base**: Defesa 100, Vida 250, Mana 220, Magia 30
- **Bônus 2 Peças**: +25 em todos os atributos
- **Efeito 4 Peças**: Todos os bônus de conjunto ativos simultaneamente. +20% em todas as estatísticas.

## Drop Rates e Obtenção

| Faixa de Nível | Fonte Principal | Chance de Drop | Recompensas de Missão |
|----------------|-----------------|----------------|----------------------|
| 10-30         | Chefes menores | 15%            | 1 peça por missão |
| 40-75         | Chefes médios  | 25%            | 2 peças por missão |
| 90-130        | Chefes grandes | 35%            | 3 peças por missão |
| 140-190       | Chefes épicos  | 45%            | 4 peças por missão |
| 210-250       | Chefes mágicos | 60%            | Conjunto completo |

## Balanceamento por Classe

### Classe Fogo (fogo/lava)
- Foco: Dano altura, queimadura
- Conjuntos recomendados: 1, 3, 7, 10, 20, 25

### Classe Água (água/gelo)
- Foco: Cura, controle, resistência a fogo
- Conjuntos recomendados: 2, 6, 9, 16, 22, 25

### Classe Vento (vento/raio)
- Foco: Velocidade, dano a distância
- Conjuntos recomendados: 1, 5, 6, 15, 21, 25

### Classe Terra (natureza/terra)
- Foco: Defesa, vida, escudos
- Conjuntos recomendados: 3, 4, 8, 13, 19, 24