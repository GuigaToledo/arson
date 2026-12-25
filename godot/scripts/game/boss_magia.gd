extends RefCounted
## A assinatura visual de cada chefe: o formato e as cores das explosões, ondas e estouros dele.
## Só desenho (o dano continua em monster_p2 / boss_phases). Sem class_name: quem usa faz preload.

const Golpes := preload("res://scripts/world/golpes_fx.gd")

## chefe -> [forma, cor principal, cor de destaque]
const ESTILOS := {
	"rei_goblin": ["bombas", "ff8c22", "ffe27a"], "zugra_xama": ["almas", "ff9a3c", "ffe9a0"],
	"slime_rei": ["gosma", "63e04a", "d6ff9a"],
	"golem_ancestral": ["rocha", "a8865a", "58e0d0"], "dragao_pedra": ["rocha", "8d8478", "e8c478"],
	"colosso_da_memoria": ["rocha", "8a7aa6", "d2b8ff"], "gorr_ogro": ["rocha", "8c6a48", "d9b27a"],
	"brontar_gigante": ["rocha", "9a8f80", "ffd27a"], "polifemo": ["rocha", "a57b52", "ff5522"],
	"ogro_de_gelo_negro": ["gelo", "3c5a86", "9ad0ff"],
	"lich_mortecinza": ["almas", "8a45d8", "8dffb0"], "lamento_coroado": ["almas", "5a7ad8", "e6d27a"],
	"morwen_das_trevas": ["almas", "7a2a6e", "ff6ad0"],
	"capitao_korvo": ["sombra", "6b5a86", "c9a8ff"], "malakar_caido": ["sombra", "4a1c58", "ff3355"],
	"senhor_das_sombras": ["sombra", "301048", "b060ff"], "lamina_sem_rosto": ["sombra", "3a3a48", "e8e8f2"],
	"chefe_orc": ["laminas", "d86a22", "ffd9a0"], "lorde_orc": ["laminas", "e02a12", "ffb060"],
	"capitao_grumak": ["laminas", "7a9a3a", "e6ffb0"], "carrasco_etereo": ["laminas", "48c8c0", "e8ffff"],
	"guardiao_labirinto": ["laminas", "b08a3a", "fff0b0"], "minotauro_do_caos": ["laminas", "b83a86", "ffd0f0"],
	"guardiao_do_eco": ["laminas", "4a8ae0", "d0e8ff"],
	"matriarca_uivante": ["lua", "9ac4ff", "ffffff"], "fenrir_sombrio": ["lua", "7a5ad8", "ff4444"],
	"matriarca_ressonante": ["lua", "62d8c8", "e8fff8"], "lobo_da_entropia": ["lua", "d85a9a", "ffe0f0"],
	"rainha_aracnidea": ["acido", "b8c0a8", "ffffff"], "rainha_ankheg": ["acido", "a8d82a", "f2ff9a"],
	"dragao_verde": ["acido", "46c83a", "c8ff6a"],
	"morwen_carmesim": ["espinhos", "3f8a2c", "e0304a"],
	"dragao_rubro": ["meteoro", "ff4a1a", "ffd060"], "dragao_obsidiana": ["meteoro", "7a2a8a", "ff7a2a"],
	"ignarion": ["meteoro", "ff2a08", "ffee80"], "dragao_anciao": ["meteoro", "e8b020", "fff6c0"],
	"eco_primordial": ["meteoro", "28c8e8", "e0ffff"],
	"dragao_vendaval": ["raio", "5ab0ff", "f0fbff"],
	"dragao_glacial": ["gelo", "56b8ff", "eaffff"], "skoll_inverno": ["gelo", "8ab0ff", "ffffff"],
	"hrimnir_geleira": ["gelo", "3ad0e0", "e0ffff"], "jotun_picos": ["gelo", "7896d8", "f0f4ff"],
	"tita_do_gelo_eterno": ["gelo", "2a7ae0", "bfe8ff"], "senhor_da_nevasca": ["gelo", "a8c8e8", "ffffff"],
	"gigante_da_geleira": ["gelo", "4ae0c0", "e8fff8"], "serpe_do_inverno": ["gelo", "7a6ae8", "dcd8ff"],
	"azghul_caldeira": ["demonio", "ff3a10", "ffb030"], "vorash_arauto": ["demonio", "c01858", "ff8a60"],
	"arauto_sanguineo": ["demonio", "d00818", "ff6a6a"],
	"colosso_magma": ["magma", "ff5a08", "ffd040"], "forjador_das_erupcoes": ["magma", "ff8a10", "fff090"],
	"colosso_prismatico": ["cristal", "4ad8ff", "ff8ae8"], "rainha_cristalina": ["cristal", "b07aff", "e8ffff"],
	"relojoeiro_partido": ["relogio", "c89a3a", "fff0c0"], "vigia_dos_segundos": ["relogio", "5ac8a8", "e0fff0"],
	"guardiao_temporal": ["relogio", "6a8aff", "ffe08a"],
	"avatar_do_caos": ["caos", "ff3a8a", "40ffd0"], "omega_o_fim": ["caos", "e8e0ff", "ff2a3a"],
}

static func tem(mtype: String) -> bool:
	return ESTILOS.has(mtype)


## Explosão do chefe em `pos`, com raio em tiles. `leve` = um dos muitos estouros de um anel.
static func explodir(pai: Node, pos: Vector2, raio: float, mtype: String, leve := false) -> void:
	if ESTILOS.has(mtype):
		var e: Array = ESTILOS[mtype]
		Golpes.cena(pai, pos, 80.0 * raio, str(e[0]), Color(str(e[1])), Color(str(e[2])), leve)
