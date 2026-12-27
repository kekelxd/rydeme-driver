--!nonstrict
-- SPDX-License-Identifier: GPL-3.0-only
-- Viaturas do assalto: carros de policia parados perto do local, que perseguem assim que a fuga comeca.
-- Sao criadas uma de cada vez. Se o jogo cair nessa hora, duas vezes seguidas, a trava em disco as desliga.

local VehicleHelpers = require("vehicle_helpers")

local Viatura = {}

local VERSAO = "1" -- troque para tentar de novo depois de a trava desligar
local CARROS = {
    { nome = "stanierg2", modelo = "0xBF0A70C52349C98F", policia = 0x8BDE041C },
    { nome = "buffalo6", modelo = "0x006FB8715D528CAE", policia = 0x845C4327 },
}
local GUARDA = "0x905A787467808668" -- s_m_x_vc_policedispatch_00
local PISTOLA = 0x5875B5DC -- a que o jogo da aos policiais
Viatura.PONTARIA = 25 -- de 0 a 100: a policia persegue, mas nao fuzila
Viatura.LONGE_DE_VOCE = 120 -- metros: nenhuma viatura e criada mais perto que isto
local LONGE = 400 -- metros: ficou para tras, o jogo pode levar

local function nativo(nome, assinatura, ...)
    local ok, r, r2, r3 = pcall(vise.native.call, nome, assinatura, ...)
    if ok then
        return r, r2, r3
    end
    vise.log("rydecar: falha em " .. nome .. ": " .. tostring(r))
    return nil
end

local trava = tostring(vise.storage.get("viatura") or "")
local desligada = trava == "repetindo " .. VERSAO or trava == "desligada " .. VERSAO
local tentativa = if trava == "tentando " .. VERSAO then "repetindo " else "tentando "
if desligada then
    vise.storage.set("viatura", "desligada " .. VERSAO)
    vise.log("rydecar: viatura desligada, o jogo caiu duas vezes seguidas ao criar")
end

local lista = {} -- as viaturas da corrida
local v = nil -- a que esta sendo cuidada agora
local marca_s = 0 -- ha quanto tempo a trava esta gravada

local function existe(e)
    return e ~= nil and vise.native.handle_valid(e) and nativo("ENTITY::DOES_ENTITY_EXIST", "h->b", e) == true
end

local function vivo(e)
    return existe(e) and nativo("ENTITY::IS_ENTITY_DEAD", "h->b", e) ~= true
end

local function ir_para(etapa)
    v.etapa, v.s = etapa, 0
end

local function destravar()
    if not desligada then
        vise.storage.set("viatura", "ok " .. VERSAO)
        tentativa = "tentando "
    end
end

-- Devolve a viatura ao jogo: vira transito, com policiais comuns.
local function soltar_esta()
    if v.pedido ~= nil then
        nativo("VISE::_CREATE_RELEASE", "u32->", v.pedido)
    end
    for _, g in ipairs(v.guardas) do
        if existe(g) then
            nativo("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", g, false)
            nativo("ENTITY::SET_PED_AS_NO_LONGER_NEEDED", "buf->", buffer.fromstring(g))
        end
    end
    if existe(v.carro) then
        nativo("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", buffer.fromstring(v.carro))
    end
    table.remove(lista, table.find(lista, v))
    v = nil
    if #lista == 0 then
        destravar()
    end
end

function Viatura.soltar()
    while #lista > 0 do
        v = lista[#lista]
        soltar_esta()
    end
end

local function desistir(motivo)
    vise.log("rydecar: viatura nao criada: " .. motivo)
    soltar_esta()
end

function Viatura.quantas()
    return #lista
end

function Viatura.criando()
    for _, viatura in ipairs(lista) do
        if viatura.etapa ~= "parada" and viatura.etapa ~= "caca" then
            return true
        end
    end
    return false
end

-- Quantas sairam da perseguicao desde a ultima pergunta.
local sairam = 0

function Viatura.sairam()
    local n = sairam
    sairam = 0
    return n
end

-- `perseguindo`: reforco no meio da fuga, sai atras do jogador assim que fica pronto.
function Viatura.chamar(x, y, z, direcao, perseguindo)
    if desligada then
        return
    end
    table.insert(lista, {
        x = x, y = y, z = z, h = direcao,
        guardas = {}, perseguir = perseguindo == true, reforco = perseguindo == true, etapa = "aviso", s = 0,
        tipo = CARROS[#lista % #CARROS + 1],
    })
    if #lista == 1 then
        marca_s = 0
    end
    vise.storage.set("viatura", tentativa .. VERSAO)
end

function Viatura.perseguir()
    for _, viatura in ipairs(lista) do
        viatura.perseguir = true
    end
end

-- Os policiais que ja estao na perseguicao, para o assaltante ja saber em quem atirar.
function Viatura.policiais()
    local todos = {}
    for _, viatura in ipairs(lista) do
        if viatura.etapa == "caca" then
            for _, g in ipairs(viatura.guardas) do
                table.insert(todos, g)
            end
        end
    end
    return todos
end

local function acompanhar(limite_s)
    local estado, criado = nativo("VISE::_CREATE_RESULT", "u32->i32,h", v.pedido)
    if estado == 1 and v.s < limite_s then
        return nil
    end
    nativo("VISE::_CREATE_RELEASE", "u32->", v.pedido)
    v.pedido = nil
    return if estado == 2 and existe(criado) then criado else false
end

local function pedir(nome, modelo, x, y, z)
    local pedido = nativo(nome, "u64,v3,f32->u32", modelo, x, y, z, v.h)
    if type(pedido) == "number" and pedido ~= 0 then
        v.pedido = pedido
        return true
    end
    return false
end

local function atacar()
    local eu = nativo("PLAYER::PLAYER_PED_ID", "->h")
    for _, g in ipairs(v.guardas) do
        if vivo(g) then
            nativo("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", g, false)
            nativo("TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", g, eu, 0, 16, 0, 0)
        end
    end
end

local function onde(e)
    local x, y, z = nativo("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
    return if type(x) == "number" then x else nil, y, z
end

function Viatura.acalmar(policial)
    nativo("PED::SET_PED_ACCURACY", "h,i32->", policial, Viatura.PONTARIA)
    nativo("PED::SET_PED_COMBAT_ABILITY", "h,i32->", policial, 0)
end

local ETAPAS = {}

-- Tempo para a trava chegar ao disco antes da primeira chamada.
function ETAPAS.aviso()
    if marca_s > 1.5 then
        local jx, jy = onde(nativo("PLAYER::PLAYER_PED_ID", "->h"))
        if jx == nil or math.sqrt((v.x - jx) ^ 2 + (v.y - jy) ^ 2) < Viatura.LONGE_DE_VOCE then
            desistir("voce ja chegou perto") -- nao pode surgir na sua frente
            return
        end
        if pedir("VISE::_CREATE_VEHICLE_TRACKED", v.tipo.modelo, v.x, v.y, v.z + 0.5) then
            ir_para("carro")
        else
            desistir("carro recusado")
        end
    end
end

function ETAPAS.carro()
    local carro = acompanhar(8)
    if carro == nil then
        return
    elseif carro == false then
        desistir("o carro nao apareceu")
        return
    end
    v.carro = carro
    nativo("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", carro, true, true)
    ir_para("pintura")
end

function ETAPAS.pintura()
    if v.s > 0.2 then
        if not VehicleHelpers.apply_preset(v.carro, v.tipo.policia) then
            desistir("sem a versao da policia")
            return
        end
        ir_para("chamar_guarda")
    end
end

function ETAPAS.chamar_guarda()
    if #v.guardas == 2 then
        ir_para("parada")
        vise.log("rydecar: viatura pronta perto do assalto: " .. v.tipo.nome)
    elseif pedir("VISE::_CREATE_PED_TRACKED", GUARDA, v.x + 2.5, v.y + 2.5, v.z) then
        ir_para("guarda")
    else
        desistir("policial recusado")
    end
end

function ETAPAS.guarda()
    local g = acompanhar(8)
    if g == nil then
        return
    elseif g == false or not existe(v.carro) then
        desistir("o policial nao apareceu")
        return
    end
    nativo("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", g, true, true)
    nativo("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", g, true) -- parados ate a fuga comecar
    nativo("ENTITY::SET_ENTITY_VISIBLE", "h,b->", g, true)
    nativo("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", g, 255, false)
    nativo("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", g, v.carro, #v.guardas - 1) -- -1 dirige, 0 vai ao lado
    nativo("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", g, 61, true) -- atira de dentro do carro
    Viatura.acalmar(g)
    nativo("VISE::_GIVE_ITEM_TO_PED", "h,u32,i32->i32", g, PISTOLA, 1)
    table.insert(v.guardas, g)
    ir_para("chamar_guarda")
end

function ETAPAS.parada()
    if v.perseguir and v.s > 0.5 then
        for _, g in ipairs(v.guardas) do
            local municao = nativo("WEAPON::_GET_DEFAULT_AMMO_TYPE_FOR_WEAPON", "u32->u32", PISTOLA)
            if type(municao) == "number" and municao ~= 0 and existe(g) then
                nativo("WEAPON::SET_PED_AMMO_BY_TYPE", "h,u32,i32,u32->", g, municao, 200, 0)
            end
        end
        nativo("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", v.carro, true, true, false)
        nativo("VEHICLE::SET_VEHICLE_SIREN", "h,b->", v.carro, true)
        nativo("PED::SET_DRIVER_ABILITY", "h,f32->", v.guardas[1], 1)
        nativo("PED::SET_DRIVER_AGGRESSIVENESS", "h,f32->", v.guardas[1], 1)
        atacar()
        v.registro_s, v.total_s = 0, 0
        ir_para("caca")
        vise.log(if v.reforco then "rydecar: reforco em perseguicao" else "rydecar: viatura em perseguicao")
    end
end

function ETAPAS.caca(dt)
    v.registro_s += dt
    if v.registro_s < 5 then
        return
    end
    v.registro_s = 0
    v.total_s += 5
    if v.total_s == 5 then
        local todas = true
        for _, viatura in ipairs(lista) do
            todas = todas and viatura.etapa == "caca"
        end
        if todas then
            destravar() -- passaram por tudo sem cair
        end
    end
    local x, y = onde(v.carro)
    local jx, jy = onde(nativo("PLAYER::PLAYER_PED_ID", "->h"))
    if x == nil or jx == nil then
        return
    end
    local dist = math.sqrt((x - jx) ^ 2 + (y - jy) ^ 2)
    local andou = math.sqrt((x - (v.ux or v.x)) ^ 2 + (y - (v.uy or v.y)) ^ 2)
    v.ux, v.uy = x, y
    if v.total_s <= 30 then
        vise.log(string.format("rydecar: viatura %d a %.0f m, andou %.0f m em 5 s", table.find(lista, v), dist, andou))
    end
    if dist > LONGE or not vivo(v.guardas[1]) then
        vise.log("rydecar: viatura saiu da perseguicao")
        sairam += 1
        soltar_esta()
    elseif andou < 3 and dist > 30 then
        atacar() -- ficou parada: repete a ordem
    end
end

function Viatura.tick(dt)
    marca_s += dt
    local criando = false
    for _, viatura in ipairs(table.clone(lista)) do
        v = viatura
        local pronta = v.etapa == "parada" or v.etapa == "caca"
        if v.carro ~= nil and not existe(v.carro) then
            soltar_esta()
        elseif pronta or not criando then
            criando = criando or not pronta
            v.s += dt
            ETAPAS[v.etapa](dt)
        end
    end
    v = nil
end

return Viatura
