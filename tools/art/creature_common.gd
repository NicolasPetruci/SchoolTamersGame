extends RefCounted
## As criaturas que já lutavam e a alfa da Provação (Story 9.4).

const ART := {
	## Fera Vermelha: juba alta e presa curva; a fêmea não tem juba.
	"fera_vermelha": {"glow": ["y", "Y"], "cut": 11, "m": [
		"..........r..r..",
		".....OO..rRrrRr.",
		"....OOOOORRRRRR.",
		"..r.OOOOORRRyoR.",
		".r..OOOOORRRRRRr",
		"r..RROOOORRRhh..",
		"r.RRRRRRRRRR.h..",
		".rRRRRRRRRRT....",
		"..RRRRRRRRTT....",
		"..RR.RR..RR.RR..",
		"..hh.hh..hh.hh..",
	], "f": {
		4: ".........r....r.", 5: ".........rr..rr.", 6: ".........RRRRRR.",
		7: "..........RRyoR.", 8: "r........RRRRRRr", 9: "r..RRRRRRRRRTT..",
		10: "rrRRRRRRRRRR....",
	}},
	## Lobo Sombrio: corcunda com espinhos e cabeça baixa; a fêmea tem cauda alta.
	"lobo_sombrio": {"glow": ["R", "y"], "cut": 11, "m": [
		".....P..P.......",
		"....PP.PP.P.....",
		"...PppPppPpP....",
		"..pppppppppp.p.p",
		"k.pppppppppppppp",
		"kkpppppppppppRpp",
		".kpppppppppppppN",
		"..ppNNNNNppNhNh.",
		"..pp.pp..pp.pp..",
		"..p...p..p...p..",
		"..N...N..N...N..",
	], "f": {
		3: "k...............", 4: "kk..............", 5: ".kk..P...P......",
		6: "..k.PpppPpp.....", 7: "..kppppppppp.p.p", 8: "..pppppppppppppp",
		9: "..pppppppppppRpp",
	}},
	## Slime Verde: gota com bico; a fêmea tem dois caroços redondos.
	"slime": {"glow": ["L", "h"], "cut": 12, "m": [
		".......G........",
		"......GlG.......",
		".....GlLlG......",
		"....GlLLllG.....",
		"...GlhlllllG....",
		"..GllhlllollGo..",
		"..GlllllloollG..",
		".GllllllllllllG.",
		".GGllllllllllGG.",
		"..gGGGGGGGGGGg..",
	], "f": {
		5: "................", 6: "...GG.....GG....", 7: "..GlhG...GlLG...",
		8: "..GllGGGGGllG...", 9: "..GllhlllollG...",
	}},
	## Tubarão Alfa: corpo alto, barbatana grande e dentes; a fêmea, barbatana
	## curvada dupla.
	"tubarao_alfa": {"glow": ["y", "Y"], "cut": 11, "m": [
		"......b.........",
		"......bb........",
		"b....bBBb.......",
		"bb..bBBBBb......",
		".bbbBBBBBBBBB...",
		".bBBBBBBBBByoBB.",
		"..BBBBBBBBBBBBBB",
		".bBBBBBBBBBhhhhh",
		"bb.hhhhhhhhRoRoR",
		"b...hhhhhhhhRRR.",
		".....bb.hhhhh...",
		".....b...bb.....",
	], "f": {
		3: "....b...b.......", 4: "b...bb..bb......", 5: "bb..bBb.bBb.....",
		6: ".b.bBBBbBBBb....", 13: "....bbb..bb.....",
	}},
}
