--!strict
-- What lies inside a body and comes out of it whole, drawn by hand: rows of letters, each a colour.
local INK: { [string]: { number } } = {
	k = { 0.16, 0.05, 0.07 }, w = { 0.96, 0.92, 0.80 }, b = { 0.78, 0.68, 0.50 }, d = { 0.48, 0.38, 0.28 },
	r = { 0.80, 0.12, 0.14 }, p = { 0.94, 0.46, 0.44 }, m = { 0.50, 0.05, 0.10 },
	g = { 0.50, 0.70, 0.14 }, y = { 0.80, 0.90, 0.36 }, n = { 0.20, 0.32, 0.08 },
	s = { 0.62, 0.68, 0.78 }, t = { 0.36, 0.40, 0.50 }, u = { 0.16, 0.18, 0.24 }, l = { 0.90, 0.94, 1.0 },
	o = { 0.72, 0.40, 0.16 },
}
local ROWS: { [string]: { string } } = {
	osso = { "ww....ww.", "wbwwwwwbw", ".wbbbbbd.", "wbddddbbd", "dd....dd." },
	costola = { "..wwww...", ".wb..bbw.", "wb.....bw", "wd......b", "d.......d" },
	viscere = { ".pp...pp.", "pprp.prrm", "prmrprm.m", ".mrrpm.pr", "..mm..mrm" },
	polpa = { ".ppp.", "prrrm", "prrmm", ".mmm." },
	polpaverde = { ".yy..", "yggg.", "yggnn", ".gnn." },
	zampa = { "kk.....", ".ook...", "...ook.", ".....ok", "......k" },
	nucleo = { ".prr.", "pwprm", "rprrm", "rrrmm", ".mmm." },
	foglia = { "...yg.", ".yggn.", "ygggn.", "ggnn..", "n....." },
	piastra = { "lsssst.", "stttttu", "sttuttu", ".uuuuuu" },
	ingranaggio = { ".s.s.s.", "sssssst", ".st.tt.", "ss...tt", ".st.tt.", "stttttu", ".t.u.u." },
	lisca = { "w.......w", "wb.w.w.wb", ".wwwwwww.", "wb.b.b.bd", "w.......d" },
	ala = { "..ggg....", ".gyyggg..", "gyygygggn", ".gggngnn.", "..nn.n..." },
	scaglia = { ".wbb.", "wbbbd", "bbddd", ".ddk." },
	spina = { "w.....", ".wb...", "..bbd.", "....dd" },
	molla = { "ls......", ".ts.ls..", "..ts.ts.", "...t..tu" },
}
local Parti = {}
function Parti.of(name: string): { { number } }
	local pixels = {}
	for y, row in ROWS[name] do
		for x = 1, #row do
			local ink = INK[string.sub(row, x, x)]
			if ink ~= nil then
				table.insert(pixels, { x, y, ink[1], ink[2], ink[3] })
			end
		end
	end
	return pixels
end
return Parti
