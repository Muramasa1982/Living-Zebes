--!strict
-- What bodies are made of, and how each breaks, falls and bleeds.
export type Rgb = { number }
export type Matter = {
	-- How it falls: its bounce, how much of its speed the ground leaves it each update, its weight under a push, the planet's pull on it, and
	-- how fast the air lets it fall at most: a leaf slower than a stone, though both are pulled alike.
	bounce: number, slide: number, weight: number, fall: number, most: number,
	-- How big its pieces are, in pixels each, and how many at least and most.
	grain: number, few: number, many: number,
	-- How ragged its breaks are, and the colours of them, from the break inwards.
	rough: number, torn: { Rgb },
	-- What runs out of it, bright and dried, and how much.
	blood: { Rgb }?, wet: number,
	-- What else lies in it, by name (parti), and how many.
	holds: { string }, held: number,
	-- Whether it floats, glows from within as it is torn, and turns to ash.
	floats: boolean?, hot: boolean?, ash: boolean?,
	-- Whether what runs out of it is acid, and smokes on the ground.
	acid: boolean?,
}
-- Zebes pulls at 0.95 of what Earth does, and Samus falls by this in the game, each update: so does all that breaks here.
local PULL = 0.109375
local RED: { Rgb } = { { 0.78, 0.05, 0.06 }, { 0.46, 0.03, 0.06 } }
local ICHOR: { Rgb } = { { 0.66, 0.80, 0.14 }, { 0.38, 0.46, 0.08 } }
local OF: { [string]: Matter } = {
	carne = { bounce = 0.18, slide = 0.74, weight = 1.2, fall = PULL, most = 5.2, grain = 46, few = 5, many = 16, rough = 2.4, torn = { { 0.62, 0.04, 0.07 }, { 0.85, 0.22, 0.20 } }, blood = RED, wet = 1, holds = { "osso", "costola", "viscere", "osso" }, held = 3 },
	guscio = { bounce = 0.42, slide = 0.88, weight = 0.9, fall = PULL, most = 5.2, grain = 34, few = 5, many = 15, rough = 0.6, torn = { { 0.86, 0.72, 0.52 }, { 0.62, 0.20, 0.18 } }, blood = { { 0.80, 0.34, 0.12 }, { 0.36, 0.12, 0.06 } }, wet = 0.6, holds = { "viscere", "polpa" }, held = 2 },
	insetto = { bounce = 0.24, slide = 0.80, weight = 0.6, fall = PULL, most = 3.6, grain = 26, few = 5, many = 14, rough = 1.4, torn = { { 0.62, 0.78, 0.16 }, { 0.34, 0.44, 0.10 } }, blood = ICHOR, wet = 0.9, holds = { "zampa", "zampa", "polpaverde" }, held = 3 },
	gelatina = { bounce = 0.52, slide = 0.66, weight = 0.8, fall = PULL, most = 3.0, grain = 40, few = 5, many = 12, rough = 3.0, torn = { { 0.80, 0.98, 0.80 }, { 0.44, 0.84, 0.52 } }, blood = { { 0.40, 0.90, 0.48 }, { 0.12, 0.40, 0.22 } }, wet = 1.3, holds = { "nucleo", "nucleo", "nucleo" }, held = 3, floats = true },
	pianta = { bounce = 0.12, slide = 0.70, weight = 0.4, fall = PULL, most = 1.5, grain = 30, few = 6, many = 16, rough = 1.8, torn = { { 0.72, 0.90, 0.44 }, { 0.34, 0.56, 0.18 } }, blood = { { 0.52, 0.78, 0.22 }, { 0.20, 0.32, 0.08 } }, wet = 0.5, holds = { "foglia", "foglia", "foglia" }, held = 3, floats = true },
	pirata = { bounce = 0.30, slide = 0.80, weight = 1.1, fall = PULL, most = 5.2, grain = 62, few = 7, many = 18, rough = 1.2, torn = { { 0.55, 0.05, 0.10 }, { 0.80, 0.80, 0.86 } }, blood = { { 0.62, 0.05, 0.12 }, { 0.40, 0.03, 0.08 } }, wet = 1, holds = { "osso", "costola", "viscere", "piastra" }, held = 4 },
	macchina = { bounce = 0.36, slide = 0.86, weight = 1.5, fall = PULL, most = 5.2, grain = 44, few = 5, many = 16, rough = 0.4, torn = { { 1.0, 0.5, 0.0 }, { 0.22, 0.24, 0.30 } }, blood = { { 0.16, 0.14, 0.16 }, { 0.07, 0.06, 0.08 } }, wet = 0.4, holds = { "ingranaggio", "molla", "piastra", "ingranaggio" }, held = 4, hot = true },
	roccia = { bounce = 0.26, slide = 0.78, weight = 1.8, fall = PULL, most = 5.2, grain = 40, few = 6, many = 18, rough = 0.5, torn = { { 0.74, 0.70, 0.64 }, { 0.46, 0.42, 0.40 } }, wet = 0, holds = {}, held = 0 },
	spettro = { bounce = 0.05, slide = 0.90, weight = 0.3, fall = 0.03, most = 0.55, grain = 20, few = 8, many = 18, rough = 2.6, torn = { { 0.80, 0.86, 0.98 }, { 0.46, 0.52, 0.70 } }, wet = 0, holds = {}, held = 0, ash = true },
	fuoco = { bounce = 0.30, slide = 0.80, weight = 0.8, fall = PULL, most = 5.2, grain = 28, few = 5, many = 14, rough = 1.0, torn = { { 1.0, 0.6, 0.0 }, { 0.30, 0.10, 0.06 } }, blood = { { 1.0, 0.52, 0.10 }, { 0.16, 0.08, 0.07 } }, wet = 0.5, holds = {}, held = 0, hot = true },
	corazza = { bounce = 0.40, slide = 0.88, weight = 1.5, fall = PULL, most = 5.2, grain = 40, few = 5, many = 12, rough = 0.4, torn = { { 0.90, 0.86, 0.74 }, { 0.50, 0.16, 0.16 } }, blood = { { 0.80, 0.34, 0.12 }, { 0.36, 0.12, 0.06 } }, wet = 0.4, holds = { "scaglia", "viscere", "scaglia" }, held = 3 },
	spinoso = { bounce = 0.36, slide = 0.84, weight = 1.0, fall = PULL, most = 5.2, grain = 34, few = 5, many = 15, rough = 0.8, torn = { { 0.86, 0.72, 0.52 }, { 0.62, 0.20, 0.18 } }, blood = { { 0.70, 0.22, 0.16 }, { 0.34, 0.09, 0.07 } }, wet = 0.7, holds = { "spina", "spina", "viscere", "spina" }, held = 4 },
	pesce = { bounce = 0.28, slide = 0.78, weight = 0.9, fall = PULL, most = 4.6, grain = 38, few = 5, many = 14, rough = 1.2, torn = { { 0.92, 0.88, 0.76 }, { 0.60, 0.08, 0.10 } }, blood = RED, wet = 0.8, holds = { "lisca", "ingranaggio", "costola", "osso" }, held = 4 },
	alato = { bounce = 0.24, slide = 0.80, weight = 0.8, fall = PULL, most = 4.0, grain = 40, few = 6, many = 16, rough = 1.4, torn = { { 0.62, 0.78, 0.16 }, { 0.40, 0.10, 0.12 } }, blood = { { 0.74, 0.92, 0.18 }, { 0.34, 0.44, 0.08 } }, wet = 1.1, holds = { "ala", "ala", "zampa", "osso" }, held = 4, acid = true },
	corazzato = { bounce = 0.34, slide = 0.84, weight = 1.5, fall = PULL, most = 5.2, grain = 62, few = 7, many = 18, rough = 0.7, torn = { { 0.86, 0.88, 0.94 }, { 0.55, 0.05, 0.10 } }, blood = { { 0.62, 0.05, 0.12 }, { 0.40, 0.03, 0.08 } }, wet = 0.8, holds = { "piastra", "osso", "piastra", "costola", "molla" }, held = 5 },
	molle = { bounce = 0.10, slide = 0.62, weight = 0.6, fall = PULL, most = 1.8, grain = 34, few = 5, many = 12, rough = 2.2, torn = { { 0.70, 0.10, 0.14 }, { 0.90, 0.40, 0.38 } }, blood = RED, wet = 1.4, holds = { "viscere", "polpa" }, held = 2 },
	nocciolo = { bounce = 0.14, slide = 0.70, weight = 0.8, fall = PULL, most = 2.6, grain = 40, few = 6, many = 18, rough = 1.6, torn = { { 0.72, 0.90, 0.44 }, { 0.56, 0.40, 0.18 } }, blood = { { 0.52, 0.78, 0.22 }, { 0.20, 0.32, 0.08 } }, wet = 0.9, holds = { "scaglia", "foglia", "nucleo", "foglia" }, held = 4, floats = true },
}
-- One that died frozen breaks as ice does, whatever it was.
local ICE: Matter = { bounce = 0.44, slide = 0.95, weight = 1, fall = PULL, most = 5.2, grain = 30, few = 5, many = 16, rough = 0.4, torn = {}, wet = 0, holds = {}, held = 0 }
local NAMES = { "carne", "guscio", "insetto", "gelatina", "pianta", "pirata", "macchina", "roccia", "spettro", "fuoco", "corazza", "spinoso", "pesce", "alato", "corazzato", "nocciolo", "molle" }
local INDEX: { [string]: number } = {}
for i, name in NAMES do
	INDEX[name] = i
end
return { PULL = PULL, OF = OF, ICE = ICE, NAMES = NAMES, INDEX = INDEX }
