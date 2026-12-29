# Padrão gráfico dos monstros (vale para todos)

Aprovado pelo dono em 27 e 28/12/2026, com o Goblin Xamã vermelho como modelo de qualidade.

## O que nunca pode mudar

1. **O monstro no jogo tem que ficar igual ao desenho.** O desenho é a meta, não um rascunho.
2. **Todo visual começa por uma referência escolhida pelo dono.** Nada desenhado de cabeça. Inspirado, nunca cópia literal (o projeto é público).
3. **A frente é uma coisa, as costas são outra.** Cada monstro tem um desenho próprio das costas: nuca, escápulas, coluna, parte de trás da roupa. Nunca aproveitar a pintura da frente atrás.
4. **Rosto legível.** Olhos, dentes e nariz se distinguem no tamanho em que aparecem no jogo. A cabeça é sempre gerada separada, em tamanho grande.
5. **Músculo e material se separam.** Pele, pano, couro, pelo e metal reconhecíveis, sem mancha lisa.
6. **Sem limite de resolução.** As folhas saem em 288 pontos por metro, que cobre o zoom máximo em 1080p.
7. **Raças têm a mesma cara.** Todos os goblins são da raça do Xamã: pele vermelha, orelhas compridas, olhos amarelos, dentes finos, couro, pelo e osso.
8. **A roupa combina com a classe, sempre.** Xamã usa máscara tribal, penas, ossos, totens e pintura no corpo; guerreiro usa armadura; lanceiro, couro reforçado; rei, coroa e manto; necromante, túnica e caveiras. Só pela roupa dá para saber o que o monstro faz.
9. **Arma na mão certa.** Lâmina maior virada para o lado do golpe; cabo na palma.

## Como se chega lá (ordem do processo)

Os programas ficam em `ferramentas/ia3d/`. Cada passo termina com uma foto conferida contra o desenho.

| Passo | O que faz | Programa |
|---|---|---|
| 1. Frente | Desenho de corpo inteiro, em pé, braços afastados, mãos vazias, fundo liso | `desenhos.py` |
| 2. Corpo | Forma 3D a partir do desenho | `gera.py`, `pinta.py` |
| 3. Cabeça | Cabeça recortada, gerada grande e trocada no corpo | `cabeca_hd.sh` |
| 4. Costas | Desenho próprio, na silhueta do corpo, com texto só do que se vê atrás | `costas_txt.py`, `desenha_costas.py` |
| 5. Forma das costas | O desenho das costas vira 3D e substitui a metade de trás | `alinha_costas.py`, `junta_atras.py` |
| 6. Pele única | Cabeça, corpo e costas fundidos numa malha fechada, sem emenda | `une.py` |
| 7. Lados | Lados repintados pelo mesmo gerador e encaixados no contorno | `repinta.py`, `alinha_lados.py` |
| 8. Pintura | Frente, costas e lados projetados em textura 4096 | `projeta_hd.py` |
| 9. Comparação | Desenho e quadros do jogo lado a lado, frente e costas | `quadro_hd.sh`, `compara_hd.py` |
| 10. Folhas | Oito direções, luz neutra, acabamento nítido | `folhas_hd.sh`, `nitido.py`, `vira_fhd.py` |

`corpo_hd.sh nome` faz os passos 4 a 8 em sequência. No jogo, as folhas `.fhd` são carregadas por `scripts/character/folha_hd.gd`, que compacta na placa de vídeo (um quarto da memória) e já cria as versões menores para o zoom distante.

## Conferência antes de publicar

- Frente e costas ao lado dos dois desenhos: rosto, músculos, roupa e cor batem.
- Contorno do desenho das costas e dos lados com 94% ou mais de coincidência com o corpo.
- Nada de rosto na nuca, barriga nas costas, chifre a mais, emenda aberta ou mancha lisa.
- Golpe: arma do lado certo, mãos fechadas no cabo.
- Se um item falhar, volta ao passo dele. Não se publica "quase igual".

## O que já derrubou a qualidade (não repetir)

- Pintar por vértice ou usar pouca área da textura: borra tudo.
- Luz azulada e tom de filme no render: lava as cores. Usar visão "Standard" e luz neutra.
- Limpador de ruído do render: apaga detalhe.
- Gerar o corpo inteiro de uma vez: o rosto perde os dentes.
- Projetar o desenho sem alinhar o contorno: aparece rosto fantasma no cabelo.
- Palavras de negação ou de rosto no texto das costas: o gerador desenha o que foi negado.

## Pé e sola (29/12/2026)
- Conferir sempre a pose do chute: o pé erguido aponta para a frente, com dedos ou garras à vista (limite em `ferramentas/tripo/animacoes.py`).
- A sola não aparece em nenhum desenho: rodar `ferramentas/ia3d/sola.py nome` depois do `tira_sombra.py`, para ela ter a pele do pé e não ficar lisa e escura.
