class_name EffectCatalog
extends RefCounted

## Catalogo completo de Guardas (positivas), Controles de Grupo e Efeitos
## Especiais (negativos) da pagina "Danos & Efeitos" do sistema "Son of
## History". Um unico enum (Kind) cobre as 3 listas pra virar UM dropdown so
## em AttackData/AbilityData — o grupo de cada entrada (qual das 3 listas ela
## veio) e' so metadado, consultavel via group_of()/describe().
##
## Regra geral do sistema (aplicar em qualquer lugar que use isto):
## negativos (CONTROLE_DE_GRUPO/EFEITO_ESPECIAL) NAO podem se acumular mais
## de 1 por alvo; positivos (GUARDA) podem ser aplicados quantas vezes quiser.
## Isso NAO esta sendo imposto automaticamente em combat.gd ainda (ver nota
## de pendencia no resumo) — e' so o dado/catalogo.
enum Group { GUARDA, CONTROLE_DE_GRUPO, EFEITO_ESPECIAL }

## "Tipo" da linha da tabela original — natureza do efeito, nao confundir com
## DamageType.Category (que e' sobre DANO, nao sobre este catalogo de efeitos).
enum Nature { FISICO, MENTAL, MENTAL_FISICO, INDEFINIDO }

enum Kind {
	## --- Guardas (20, positivas) ---
	SOBREVIDA, PURIFICACAO, ENERGIZACAO, SOBREMANA, REVIGOR, CAMUFLAGEM,
	RESISTENCIA_MAGICA, RESISTENCIA_FISICA, RESISTENCIA_ARCANA, INVISIBILIDADE,
	RESSURREICAO, REFORCO_FISICO, REGENERACAO, REFORCO_ARCANO, SOBREVIGOR,
	REFORCO_MAGICO, PROTECAO, CURA, ACELERACAO, ABENCOAR,

	## --- Controles de Grupo (26, negativos) ---
	TRAICAO, PESADELO, MUDEZ, CEGUEIRA, AFOGADO, RADIOATIVO, QUEIMADURA,
	EPIDEMIA, SURDEZ, ROUBO_DE_ENERGIA, CONGELADO, EXECUCAO_VERDADEIRA,
	EXECUCAO_FALSA, SEDUCAO, ROUBO_DE_VIDA, ROUBO_DE_VIGOR, SONHO, SUFOCADO,
	PROVOCAR, ENVENENADO, JUSTICA, IMPUREZA, PENETRACAO, PERFURACAO,
	AMALDICOAR, ROUBO_DE_RESISTENCIAS,

	## --- Efeitos Especiais (18, negativos) ---
	DESCARGA, INUTILIZACAO, SANGRAMENTO, LOUCURA, PRISAO, LENTIDAO, ANEMICO,
	EMBURRECIDO, AMEDRONTADO, ILUSORIO, ABALADO, NECROSE, ATORDOAMENTO,
	DESLEIXO, FRAQUEZA_ARCANA, FRAQUEZA_MAGICA, FRAQUEZA_FISICA, FLUTUAR,
}

const Loc := preload("res://common/loc.gd")
## name, group, nature, duration (texto livre, ex: "1d4 rodadas"), cd (texto
## livre, ex: "10+Nivel" ou "Nao Possui"), test (teste de resistencia, texto
## livre — guardas nao tem cd/teste porque sao auto-aplicadas, nao resistidas).
const DATA := {
	## ===== Guardas =====
	Kind.SOBREVIDA: {"name": "Sobrevida", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "1d4 rodadas", "cd": "", "test": ""},
	Kind.PURIFICACAO: {"name": "Purificacao", "group": Group.GUARDA, "nature": Nature.MENTAL_FISICO, "duration": "1 rodada", "cd": "", "test": ""},
	Kind.ENERGIZACAO: {"name": "Energizacao", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "2 rodadas", "cd": "", "test": ""},
	Kind.SOBREMANA: {"name": "Sobremana", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "1d4 rodadas", "cd": "", "test": ""},
	Kind.REVIGOR: {"name": "Revigor", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "2 rodadas", "cd": "", "test": ""},
	Kind.CAMUFLAGEM: {"name": "Camuflagem", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "1d4 rodadas", "cd": "", "test": ""},
	Kind.RESISTENCIA_MAGICA: {"name": "Resistencia Magica", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "1d10 rodadas", "cd": "", "test": ""},
	Kind.RESISTENCIA_FISICA: {"name": "Resistencia Fisica", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "1d10 rodadas", "cd": "", "test": ""},
	Kind.RESISTENCIA_ARCANA: {"name": "Resistencia Arcana", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "1d10 rodadas", "cd": "", "test": ""},
	Kind.INVISIBILIDADE: {"name": "Invisibilidade", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "1 rodada", "cd": "", "test": ""},
	Kind.RESSURREICAO: {"name": "Ressurreicao", "group": Group.GUARDA, "nature": Nature.MENTAL_FISICO, "duration": "1d20 rodadas", "cd": "", "test": ""},
	Kind.REFORCO_FISICO: {"name": "Reforco Fisico", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "1d8 rodadas", "cd": "", "test": ""},
	Kind.REGENERACAO: {"name": "Regeneracao", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "1 rodada", "cd": "", "test": ""},
	Kind.REFORCO_ARCANO: {"name": "Reforco Arcano", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "1d8 rodadas", "cd": "", "test": ""},
	Kind.SOBREVIGOR: {"name": "Sobrevigor", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "1d4 rodadas", "cd": "", "test": ""},
	Kind.REFORCO_MAGICO: {"name": "Reforco Magico", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "1d8 rodadas", "cd": "", "test": ""},
	Kind.PROTECAO: {"name": "Protecao", "group": Group.GUARDA, "nature": Nature.MENTAL_FISICO, "duration": "1d6 rodadas", "cd": "", "test": ""},
	Kind.CURA: {"name": "Cura", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "2 rodadas", "cd": "", "test": ""},
	Kind.ACELERACAO: {"name": "Aceleracao", "group": Group.GUARDA, "nature": Nature.FISICO, "duration": "1 rodada", "cd": "", "test": ""},
	Kind.ABENCOAR: {"name": "Abencoar", "group": Group.GUARDA, "nature": Nature.MENTAL_FISICO, "duration": "1d4 rodadas", "cd": "", "test": ""},

	## ===== Controles de Grupo =====
	Kind.TRAICAO: {"name": "Traicao", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.MENTAL, "duration": "1 rodada", "cd": "10+Nivel", "test": "Carisma"},
	Kind.PESADELO: {"name": "Pesadelo", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "1 rodada", "cd": "10+Nivel", "test": "Fortuna"},
	Kind.MUDEZ: {"name": "Mudez", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "Ate fim do combate", "cd": "Nao Possui", "test": "Necessario qualquer Guarda"},
	Kind.CEGUEIRA: {"name": "Cegueira", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "1d8 rodadas", "cd": "5+Nivel", "test": "Sentidos"},
	Kind.AFOGADO: {"name": "Afogado", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "1d4 rodadas", "cd": "15+Nivel", "test": "Magia+Pericia"},
	Kind.RADIOATIVO: {"name": "Radioativo", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "Ate fim do combate", "cd": "Nao Possui", "test": "Necessario qualquer Guarda"},
	Kind.QUEIMADURA: {"name": "Queimadura", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "1d4 rodadas", "cd": "5+Nivel", "test": "Magia+Conhecimento"},
	Kind.EPIDEMIA: {"name": "Epidemia", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.MENTAL_FISICO, "duration": "1d20 rodadas", "cd": "Nao Possui", "test": "Necessario Purificacao"},
	Kind.SURDEZ: {"name": "Surdez", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "1d8 rodadas", "cd": "5+Nivel", "test": "Sentidos"},
	Kind.ROUBO_DE_ENERGIA: {"name": "Roubo de Energia", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "Ataque Direto", "cd": "Nao Possui", "test": "Necessario Protecao"},
	Kind.CONGELADO: {"name": "Congelado", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "1d4 rodadas", "cd": "10+Nivel", "test": "Magia+Combate"},
	Kind.EXECUCAO_VERDADEIRA: {"name": "Execucao Verdadeira", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.MENTAL_FISICO, "duration": "1 rodada", "cd": "Nao Possui", "test": "Necessario Purificacao"},
	Kind.EXECUCAO_FALSA: {"name": "Execucao Falsa", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.MENTAL_FISICO, "duration": "1 rodada", "cd": "Classe de Esquiva Inimiga", "test": "Todos os atributos"},
	Kind.SEDUCAO: {"name": "Seducao", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.MENTAL, "duration": "1d4 rodadas", "cd": "Classe de Esquiva Inimiga", "test": "Carisma"},
	Kind.ROUBO_DE_VIDA: {"name": "Roubo de Vida", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "Ataque Direto", "cd": "Nao Possui", "test": "Necessario Protecao"},
	Kind.ROUBO_DE_VIGOR: {"name": "Roubo de Vigor", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "Ataque Direto", "cd": "Nao Possui", "test": "Necessario Protecao"},
	Kind.SONHO: {"name": "Sonho", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.MENTAL, "duration": "1 rodada", "cd": "10+Nivel", "test": "Fortuna"},
	Kind.SUFOCADO: {"name": "Sufocado", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "1d4 rodadas", "cd": "10+Nivel", "test": "Magia+Sentidos"},
	Kind.PROVOCAR: {"name": "Provocar", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.MENTAL, "duration": "Ate fim do combate", "cd": "Nao Possui", "test": "Necessario qualquer Guarda + Necessario Abater Conjurador"},
	Kind.ENVENENADO: {"name": "Envenenado", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "Ate fim do combate", "cd": "Nao Possui", "test": "Necessario qualquer Guarda"},
	Kind.JUSTICA: {"name": "Justica", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.MENTAL_FISICO, "duration": "1 rodada", "cd": "Nao Possui", "test": "Necessario Purificacao"},
	Kind.IMPUREZA: {"name": "Impureza", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.MENTAL_FISICO, "duration": "1 rodada", "cd": "Nao Possui", "test": "Necessario Purificacao"},
	Kind.PENETRACAO: {"name": "Penetracao", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "Ataque Direto", "cd": "Nao Possui", "test": "Necessario Purificacao"},
	Kind.PERFURACAO: {"name": "Perfuracao", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "Ataque Direto", "cd": "Nao Possui", "test": "Necessario Purificacao"},
	Kind.AMALDICOAR: {"name": "Amaldicoar", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.MENTAL_FISICO, "duration": "1d20 rodadas", "cd": "15+Nivel", "test": "Combate+Magia"},
	Kind.ROUBO_DE_RESISTENCIAS: {"name": "Roubo de Resistencias", "group": Group.CONTROLE_DE_GRUPO, "nature": Nature.FISICO, "duration": "Ataque Direto", "cd": "Nao Possui", "test": "Necessario Protecao + Necessario Purificacao"},

	## ===== Efeitos Especiais =====
	Kind.DESCARGA: {"name": "Descarga", "group": Group.EFEITO_ESPECIAL, "nature": Nature.FISICO, "duration": "1 rodada", "cd": "Nao Possui", "test": "Purificacao+Protecao"},
	Kind.INUTILIZACAO: {"name": "Inutilizacao", "group": Group.EFEITO_ESPECIAL, "nature": Nature.MENTAL_FISICO, "duration": "1d6 rodadas", "cd": "5+Nivel", "test": "Resistencia+Pericia"},
	Kind.SANGRAMENTO: {"name": "Sangramento", "group": Group.EFEITO_ESPECIAL, "nature": Nature.FISICO, "duration": "Ate fim do combate", "cd": "Nao Possui", "test": "Regeneracao+Purificacao"},
	Kind.LOUCURA: {"name": "Loucura", "group": Group.EFEITO_ESPECIAL, "nature": Nature.MENTAL, "duration": "Ate fim do combate", "cd": "10+Nivel", "test": "Conhecimento"},
	Kind.PRISAO: {"name": "Prisao", "group": Group.EFEITO_ESPECIAL, "nature": Nature.FISICO, "duration": "1d20 rodadas", "cd": "5+Nivel", "test": "Resistencia+Combate+Magia+Pericia"},
	Kind.LENTIDAO: {"name": "Lentidao", "group": Group.EFEITO_ESPECIAL, "nature": Nature.FISICO, "duration": "Ate fim do combate", "cd": "5+Nivel", "test": "Sentidos+Resistencia"},
	Kind.ANEMICO: {"name": "Anemico", "group": Group.EFEITO_ESPECIAL, "nature": Nature.FISICO, "duration": "1d6 rodadas", "cd": "15+Nivel", "test": "Conhecimento"},
	Kind.EMBURRECIDO: {"name": "Emburrecido", "group": Group.EFEITO_ESPECIAL, "nature": Nature.INDEFINIDO, "duration": "1d6 rodadas", "cd": "15+Nivel", "test": "Resistencia"},
	Kind.AMEDRONTADO: {"name": "Amedrontado", "group": Group.EFEITO_ESPECIAL, "nature": Nature.MENTAL, "duration": "1 rodada", "cd": "10+Nivel", "test": "Carisma"},
	Kind.ILUSORIO: {"name": "Ilusorio", "group": Group.EFEITO_ESPECIAL, "nature": Nature.MENTAL, "duration": "1 rodada", "cd": "15+Nivel", "test": "Sentidos+Carisma"},
	Kind.ABALADO: {"name": "Abalado", "group": Group.EFEITO_ESPECIAL, "nature": Nature.MENTAL, "duration": "1d6 rodadas", "cd": "15+Nivel", "test": "qualquer Guarda+Carisma"},
	Kind.NECROSE: {"name": "Necrose", "group": Group.EFEITO_ESPECIAL, "nature": Nature.FISICO, "duration": "Ate fim do combate", "cd": "15+Nivel", "test": "Resistencia+Fortuna"},
	Kind.ATORDOAMENTO: {"name": "Atordoamento", "group": Group.EFEITO_ESPECIAL, "nature": Nature.MENTAL_FISICO, "duration": "1d10 rodadas", "cd": "5+Nivel", "test": "Resistencia+Sentidos"},
	Kind.DESLEIXO: {"name": "Desleixo", "group": Group.EFEITO_ESPECIAL, "nature": Nature.MENTAL, "duration": "1d6 rodadas", "cd": "5+Nivel", "test": "Sentidos+Combate+Magia"},
	Kind.FRAQUEZA_ARCANA: {"name": "Fraqueza Arcana", "group": Group.EFEITO_ESPECIAL, "nature": Nature.FISICO, "duration": "1 rodada", "cd": "Nao Possui", "test": "qualquer Guarda"},
	Kind.FRAQUEZA_MAGICA: {"name": "Fraqueza Magica", "group": Group.EFEITO_ESPECIAL, "nature": Nature.FISICO, "duration": "1 rodada", "cd": "Nao Possui", "test": "qualquer Guarda"},
	Kind.FRAQUEZA_FISICA: {"name": "Fraqueza Fisica", "group": Group.EFEITO_ESPECIAL, "nature": Nature.FISICO, "duration": "1 rodada", "cd": "Nao Possui", "test": "qualquer Guarda"},
	Kind.FLUTUAR: {"name": "Flutuar", "group": Group.EFEITO_ESPECIAL, "nature": Nature.FISICO, "duration": "1 rodada", "cd": "10+Nivel", "test": "Resistencia+Magia"},
}

static func group_of(kind: Kind) -> Group:
	return DATA[kind]["group"]

static func is_positive(kind: Kind) -> bool:
	return group_of(kind) == Group.GUARDA

static func name_of(kind: Kind) -> String:
	return Loc.t(DATA[kind]["name"])

static func group_name(group: Group) -> String:
	match group:
		Group.GUARDA: return Loc.t("Guarda")
		Group.CONTROLE_DE_GRUPO: return Loc.t("Controle de Grupo")
		Group.EFEITO_ESPECIAL: return Loc.t("Efeito Especial")
		_: return "?"

static func nature_name(nature: Nature) -> String:
	match nature:
		Nature.FISICO: return Loc.t("Fisico")
		Nature.MENTAL: return Loc.t("Mental")
		Nature.MENTAL_FISICO: return Loc.t("Mental & Fisico")
		Nature.INDEFINIDO: return Loc.t("(sem tipo definido na fonte)")
		_: return "?"

## Texto de referencia completo pra quem esta criando conteudo (mostrado no
## campo effect_description em @tool das Resources que selecionam um Kind).
static func describe(kind: Kind) -> String:
	var d: Dictionary = DATA[kind]
	var lines := PackedStringArray()
	lines.append("%s (%s)" % [Loc.t(d["name"]), group_name(d["group"])])
	lines.append(Loc.t("Tipo: %s") % nature_name(d["nature"]))
	lines.append(Loc.t("Duracao: %s") % Loc.t(d["duration"]))
	if d["cd"] != "":
		lines.append(Loc.t("CD: %s") % Loc.t(d["cd"]))
	if d["test"] != "":
		lines.append(Loc.t("Teste de Resistencia: %s") % Loc.t(d["test"]))
	if is_positive(kind):
		lines.append(Loc.t("Guarda (positiva): pode ser aplicada varias vezes no mesmo alvo."))
	else:
		lines.append(Loc.t("Negativo: no maximo 1 aplicado por alvo ao mesmo tempo (regra geral do sistema)."))
	return "\n".join(lines)
