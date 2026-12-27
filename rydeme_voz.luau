-- SPDX-License-Identifier: GPL-3.0-only
-- Ao entrar, o passageiro cumprimenta e o protagonista responde; ao descer, os dois se despedem.
-- Sao as vozes do proprio jogo.

local Voz = {}

local FALAR = "AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE"
local FALANDO = "AUDIO::_GET_PLAYING_SPEECH_CONTEXT"
local ULTIMA = "AUDIO::_GET_LAST_PLAYED_SPEECH_FOR_PED"

local PERSONAGENS = { [0x072B3FF4] = "jason", [0xD058819F] = "lucia" }
-- Reserva, se o jogo nao disser quem e: o modelo do personagem.
local PROTAGONISTAS = {
    ["0xFBF1DAE41545B75D"] = "jason", -- player_story000_01
    ["0x6B13B6B43F959856"] = "lucia", -- player_story000_00
}
local avisado = {}
local function nativo(nome, assinatura, ...)
    local ok, r = pcall(vise.native.call, nome, assinatura, ...)
    if ok then
        return r
    end
    if not avisado[nome] then
        avisado[nome] = true
        vise.log("rydeme voz: " .. nome .. " recusada: " .. tostring(r))
    end
    return nil
end

local function valido(e)
    return e ~= nil and vise.native.handle_valid(e) and nativo("ENTITY::DOES_ENTITY_EXIST", "h->b", e) == true
end

local function modelo(e)
    return nativo("ENTITY::GET_ENTITY_MODEL", "h->u64", e)
end

local function contexto(nome, ped)
    local c = nativo(nome, "h->u32", ped)
    return if type(c) == "number" then c else 0
end

-- O jogo mostra a fala em andamento com o codigo ja misturado (hash completo), mas o pedido
-- usa o codigo antes da mistura final. Conferido no jogo com tres falas.
local function misturar(h)
    h = bit32.band(h + bit32.lshift(h, 3), 0xFFFFFFFF)
    h = bit32.bxor(h, bit32.rshift(h, 11))
    return bit32.band(h + bit32.lshift(h, 15), 0xFFFFFFFF)
end

-- Restos da versao que tentava aprender a fala do nome com o motorista do Rydeme.
for _, chave in ipairs({ "fala_jason", "fala_lucia", "fala_modelo", "fala_modelo_jason", "fala_modelo_lucia",
    "nome_jason", "nome_lucia", "ouvidas_jason", "ouvidas_lucia", "voz_muda", "versao_fala" }) do
    if vise.storage.get(chave) ~= nil then
        vise.storage.set(chave, nil)
    end
end

local quem_era = nil
function Voz.protagonista()
    local eu = nativo("PLAYER::PLAYER_PED_ID", "->h")
    if eu == nil or not vise.native.handle_valid(eu) then
        return nil, nil
    end
    local codigo = nativo("PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", 0)
    local m = modelo(eu)
    local quem = PERSONAGENS[codigo] or PROTAGONISTAS[m]
    if m ~= quem_era then
        quem_era = m
        vise.log(string.format("rydeme voz: voce esta com %s (codigo %s, modelo %s)", tostring(quem), tostring(codigo), tostring(m)))
    end
    return quem, eu
end

-- Mesmo formato que os scripts do jogo usam para pedir uma fala.
-- O campo 0x14 fica em zero: com qualquer outro valor o jogo recusa todas.
local function pedir_fala(ped, codigo)
    local b = buffer.create(0x60)
    buffer.writeu32(b, 0x10, codigo)
    buffer.writei32(b, 0x18, -1) -- variacao sorteada pelo jogo
    buffer.writeu32(b, 0x1C, 0xA7D938A5)
    buffer.writeu32(b, 0x24, 4)
    buffer.writeu32(b, 0x28, 2)
    buffer.writeu32(b, 0x40, 2)
    buffer.writeu32(b, 0x44, 0x00010101)
    return nativo(FALAR, "h,buf->b", ped, b)
end

local OLA, OLA_AMIGO = 0x9C023ECA, 0x9123729A -- "generic_greet" e "greet_friendly"
local OBRIGADO, TCHAU = 0x697B520F, 0x9AE2B3FC -- "thanks_friendly" e "goodbye_response"
local XINGAR = 0xA2BF3AD2
-- A despedida do protagonista: nomes deduzidos do padrao do jogo. Se ele recusar, agradece.
local TCHAU_MEU, TCHAU_MEU_2 = 0x10C5479D, 0xCBFD51DA -- "goodbye_friendly" e "goodbye"
local fila = {} -- quem ainda vai falar, na ordem

function Voz.encerrar()
    fila = {}
end

function Voz.falando()
    return #fila > 0
end

-- O passageiro cumprimenta e o protagonista responde.
function Voz.cumprimentar(ped)
    local quem, eu = Voz.protagonista()
    local falas = if math.random() < 0.5 then { OLA, OLA_AMIGO } else { OLA_AMIGO, OLA }
    fila = { { ped = ped, falas = falas, papel = "passageiro", espera = 0.6, vez = 0, volta = 1 } }
    if quem ~= nil then
        table.insert(fila, { ped = eu, falas = { OLA_AMIGO, OLA }, papel = quem, espera = 0.4, vez = 0, volta = 1 })
    end
end

-- Ao descer: agradece ou da tchau se a viagem foi boa, so da tchau se foi mais ou menos e
-- reclama se foi ruim, e ai o protagonista fica quieto.
function Voz.despedir(ped, nota)
    local quem, eu = Voz.protagonista()
    local falas = { TCHAU, OBRIGADO }
    if nota < 3 then
        falas = { XINGAR, TCHAU }
    elseif nota >= 4.5 and math.random() < 0.65 then
        falas = { OBRIGADO, TCHAU }
    end
    fila = { { ped = ped, falas = falas, papel = "passageiro", espera = 0.2, vez = 0, volta = 2 } }
    if quem ~= nil and nota >= 3 then
        table.insert(fila, { ped = eu, falas = { TCHAU_MEU, TCHAU_MEU_2, OBRIGADO }, papel = quem, espera = 0.3, vez = 0, volta = 2 })
    end
end

function Voz.tick(dt)
    local f = fila[1]
    if f == nil then
        return
    end
    if not valido(f.ped) then
        table.remove(fila, 1)
        return
    end
    local agora = contexto(FALANDO, f.ped)
    if f.falando then
        f.limite -= dt
        if agora == 0 or f.limite <= 0 then
            table.remove(fila, 1)
        end
        return
    end
    f.espera -= dt
    if f.pedida ~= nil then
        local codigo = misturar(f.pedida)
        if agora == codigo or (f.espera <= 0 and contexto(ULTIMA, f.ped) == codigo) then
            f.falando = true
            f.limite = 5
            vise.log(string.format("rydeme voz: %s falou 0x%08X", f.papel, f.pedida))
            return
        end
    end
    if f.espera > 0 then
        return
    end
    f.pedida = nil
    -- Outra fala do proprio jogo em andamento: espera acabar para nao falar por cima.
    if agora ~= 0 and (f.ocupado or 0) < 5 then
        f.ocupado = (f.ocupado or 0) + dt
        return
    end
    f.vez += 1
    if f.vez > #f.falas then
        if f.volta >= 2 then
            vise.log(string.format("rydeme voz: %s ficou mudo, modelo %s", f.papel, tostring(modelo(f.ped))))
            table.remove(fila, 1)
            return
        end
        f.vez, f.volta, f.espera = 0, 2, 1 -- a voz de quem acabou de nascer pode ainda estar carregando
        return
    end
    f.pedida = f.falas[f.vez]
    local r = pedir_fala(f.ped, f.pedida)
    f.espera = if r == true then 1.2 else 0.2
    vise.log(string.format("rydeme voz: %s, pediu 0x%08X, resposta %s", f.papel, f.pedida, tostring(r)))
end

return Voz
