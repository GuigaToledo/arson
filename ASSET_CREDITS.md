# Créditos de recursos externos

Gerado por `ferramentas/vf/baixar_texturas.py` a partir de `ferramentas/vf/fontes.json`.
Todo o resto do visual (personagens, monstros, objetos, magias) é gerado por código no projeto.

## Texturas de chão (godot/assets/vf/terreno)

| Arquivo | Recurso | Fonte | Licença | Uso |
| --- | --- | --- | --- | --- |
| `grama_a` | [Grass001](https://ambientcg.com/view?id=Grass001) | ambientCG | [CC0 1.0](https://docs.ambientcg.com/license/) | grama densa e escura (camada principal) |
| `grama_b` | [Grass004](https://ambientcg.com/view?id=Grass004) | ambientCG | [CC0 1.0](https://docs.ambientcg.com/license/) | grama clara (variação contra repetição) |
| `terra` | [Ground103](https://ambientcg.com/view?id=Ground103) | ambientCG | [CC0 1.0](https://docs.ambientcg.com/license/) | terra velha batida (estradas e acampamentos) |
| `areia` | [Ground054](https://ambientcg.com/view?id=Ground054) | ambientCG | [CC0 1.0](https://docs.ambientcg.com/license/) | areia/lama de praia |
| `calcamento` | [PavingStones138](https://ambientcg.com/view?id=PavingStones138) | ambientCG | [CC0 1.0](https://docs.ambientcg.com/license/) | calçamento velho com musgo (vila) |
| `floresta_a` | [Ground037](https://ambientcg.com/view?id=Ground037) | ambientCG | [CC0 1.0](https://docs.ambientcg.com/license/) | chão de floresta com musgo |
| `floresta_b` | [Ground020](https://ambientcg.com/view?id=Ground020) | ambientCG | [CC0 1.0](https://docs.ambientcg.com/license/) | chão de floresta com folhas (variação) |
| `rocha` | [Ground110](https://ambientcg.com/view?id=Ground110) | ambientCG | [CC0 1.0](https://docs.ambientcg.com/license/) | chão rochoso seco (morros, caverna) |
| `cemiterio` | [Ground106](https://ambientcg.com/view?id=Ground106) | ambientCG | [CC0 1.0](https://docs.ambientcg.com/license/) | lama com folhas (cemitério) |

ambientCG: "All ambientCG assets are provided under the Creative Commons CC0 1.0 Universal License"; crédito não é obrigatório, mas é dado aqui.

## Outros

- Texturas antigas em `godot/assets/textures/` (ambientCG CC0: Grass004, Ground037, Ground081, Ground054, PavingStones070, Rock030).
- Motor: Godot Engine (MIT). Rede: PeerJS (MIT).

## Cenário (godot/assets/objetos)

| Arquivo | Recurso | Fonte | Licença |
| --- | --- | --- | --- |
| `rochedo`, `rochedo2` | [boulder_01](https://polyhaven.com/a/boulder_01) | Poly Haven | CC0 |
| `estatua` | [gothic_statue](https://polyhaven.com/a/gothic_statue) | Poly Haven | CC0 |
| `pedra`, `pedra2`, `pedregulho` | montadas a partir de `rochedo` ([boulder_01](https://polyhaven.com/a/boulder_01)) | Poly Haven | CC0 |
| `rocha_*` (minérios) | `rochedo` ([boulder_01](https://polyhaven.com/a/boulder_01)) com os veios desenhados por código | Poly Haven | CC0 |
| `lampiao` (lanterna) | [Lantern_01](https://polyhaven.com/a/Lantern_01) | Poly Haven | CC0 |
| `portao_folha`, pedra de `muralha_*`, `torre_*`, `portao_arco_*`, casas, `poco`, `lapide*`, `portal_arco` e móveis de pedra | recortes de imagem gerada com FLUX.1 [schnell] | Black Forest Labs | Apache 2.0 (modelo) |

Feitos com `ferramentas/hunyuan/sprites_cenario.py` e `aplicar_cenario.py`.
