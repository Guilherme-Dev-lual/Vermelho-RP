--!nonstrict
--[[
	Util — Vermelho RP
	Formatação e matemática auxiliar. Nada de regra de jogo aqui: só texto e
	números (regra do GameConfig continua valendo).
]]

local Util = {}

-- R$ 1.234 / R$ 1.234.567
function Util.formatMoney(value: number): string
	local n = math.floor(tonumber(value) or 0)
	local negative = n < 0
	n = math.abs(n)

	local s = tostring(n)
	local out = ""
	local count = 0
	for i = #s, 1, -1 do
		out = s:sub(i, i) .. out
		count += 1
		if count % 3 == 0 and i > 1 then
			out = "." .. out
		end
	end

	return (negative and "-R$ " or "R$ ") .. out
end

-- 01:05 / 12:34 / 1:02:03
function Util.formatTime(seconds: number): string
	local total = math.max(0, math.floor(tonumber(seconds) or 0))
	local h = math.floor(total / 3600)
	local m = math.floor((total % 3600) / 60)
	local s = total % 60

	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%02d:%02d", m, s)
end

-- 1,4 km / 320 m
function Util.formatDistance(studs: number): string
	local value = math.max(0, tonumber(studs) or 0)
	if value >= 1000 then
		return string.format("%.1f km", value / 1000)
	end
	return string.format("%d m", math.floor(value))
end

-- Estrelas de procurado: "★★★☆☆"
function Util.formatStars(stars: number, max: number, full: string, empty: string): string
	local s = math.clamp(math.floor(tonumber(stars) or 0), 0, max)
	local parts = {}
	for i = 1, max do
		table.insert(parts, i <= s and full or empty)
	end
	return table.concat(parts)
end

function Util.clamp(value: number, min: number, max: number): number
	return math.clamp(tonumber(value) or min, min, max)
end

function Util.round(value: number): number
	return math.floor((tonumber(value) or 0) + 0.5)
end

-- Distância horizontal (ignora Y) entre duas posições — mais justo para
-- checar se o jogador está "no ponto" (ele pode estar no telhado ou no chão).
function Util.distance2D(a: Vector3, b: Vector3): number
	return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
end

-- Trunca uma string para caber na UI
function Util.truncate(text: string, maxChars: number): string
	if #text <= maxChars then
		return text
	end
	return text:sub(1, maxChars - 1) .. "…"
end

return table.freeze(Util)
