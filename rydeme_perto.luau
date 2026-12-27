--!nonstrict
-- SPDX-License-Identifier: GPL-3.0-only
-- A lista de pessoas do mundo. Cada pedido custa uns 40 ms com a rua cheia, entao e raro.
-- Nao troque por VEHICLE::GET_CLOSEST_VEHICLE: ela derrubou o jogo em 26/12/2026.

local Perto = {}

local function nativo(nome, assinatura, ...)
    local ok, r, r2, r3 = pcall(vise.native.call, nome, assinatura, ...)
    if ok then
        return r, r2, r3
    end
    vise.log("rydecar: falha em " .. nome .. ": " .. tostring(r))
    return nil
end

-- A lista completa, com o tempo que ela custou no registro.
function Perto.lista()
    local antes = vise.perf.now_ms()
    local total = tonumber(nativo("VISE::_POOL_SNAPSHOT", "i32->i32", 0)) or 0
    vise.log(string.format("rydecar: lista completa: %d pessoas, %.0f ms", total, vise.perf.now_ms() - antes))
    return total
end

return Perto
