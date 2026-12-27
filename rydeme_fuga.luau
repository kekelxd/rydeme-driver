--!nonstrict
-- SPDX-License-Identifier: GPL-3.0-only
-- Assaltantes do modo Babydriver: o modelo pronto do jogo, arma, mascara
-- e os tiros na policia que encostar no carro.

local Perto = require("rydeme_perto")

local Fuga = {}

Fuga.AJUSTE = {
    VIDA = 4, -- vezes a vida normal, para aguentar o tiroteio
    PONTARIA = 85, -- de 0 a 100; 100 nunca erra
    PERTO = 45, -- metros: policial mais perto do carro que isto leva tiro
    LONGE = 65, -- e para de levar quando passa disto
}

-- Modelos do proprio jogo que participam de assaltos e crimes de rua. O primeiro de cada lista
-- ja foi visto em corrida e e a reserva quando o jogo nao cria o sorteado.
local MODELOS = {
    loja = {
        { "ie_smgrb_robbers_m_00", "0x7EBCA5597624F4F0" },
        { "ie_smgrb_m_00", "0x35378E080459456F" },
        { "ie_stick_m_00", "0x16B498393AD7410C" },
        { "ie_stick_f_00", "0xDA68475276CC1FA5" },
        { "ie_flrob_m_00", "0xFBBC7F220FCBA690" },
        { "ie_flrob_m_01", "0xA5B9A5C87728CCF3" },
        { "ie_driby_m_00", "0xD4A5CF32F5DA6CF6" },
        { "ie_driby_m_01", "0xEA416DF78323BC4E" },
        { "ie_gange_m_00", "0x43824AC80C07459E" },
        { "ie_gange_m_01", "0x44AFA1663D7F14B7" },
        { "ie_gange_m_02", "0x909B55A2813E2660" },
        { "ie_gange_m_03", "0x35BF247557B3778B" },
    },
    banco = {
        { "ie_smgrb_robbers_m_00", "0x7EBCA5597624F4F0" },
        { "m_rob_bank_m_00", "0xFDD3EDB2259CCADC" },
        { "m_rob_bank_f_00", "0x91FC276E16A9DFFE" },
        { "m_rob_veh_m_00", "0x610648FA50CBB5FC" },
        { "ie_bnkrg_m_00", "0x1A38F51C9BFA7127" },
        { "ie_bnkrg_m_01", "0xD14B0DB73B728FF9" },
    },
}
local usados = {} -- os ultimos sorteados, para nao repetir

-- Devolve nome e modelo. `reserva` pede o que sempre funcionou.
function Fuga.sortear_modelo(banco, reserva)
    local lista = if banco then MODELOS.banco else MODELOS.loja
    if reserva then
        return lista[1][1], lista[1][2]
    end
    local livres = {}
    for _, m in ipairs(lista) do
        if not table.find(usados, m[1]) then
            table.insert(livres, m)
        end
    end
    local m = livres[math.random(#livres)]
    table.insert(usados, m[1])
    if #usados > 4 then
        table.remove(usados, 1)
    end
    return m[1], m[2]
end

local PISTOLAS = { 0x5875B5DC, 0x362C337E, 0xA0F6D6A7 } -- Klose K17, Girardi ES9, Scorpio Nipper .38
local SUBMETRALHADORAS = { 0x241C85A2, 0x42A2194A, 0x9B877501 } -- Wortham W-10, Schlamm DW-9, Vom Feuer VF5

-- Mascaras de esqui do guarda-roupa do jogo (e bandanas no fim), as discretas primeiro.
local MASCARAS_HOMEM = { 0xFF542E8D, 0xEE948D0E, 0x1113520B, 0xE05B6C78, 0x6EBE21F1, 0xBD62256E, 0xE8FFF6CB }
local MASCARAS_MULHER = { 0x39189A55, 0x4A623CE8, 0xA726766F, 0x44F79A15, 0x21D9D3DE, 0xF7F13D0F }
local ESTADO_PADRAO = "0x44E21C90"
local NINGUEM = string.rep("\0", 16)

local function nativo(nome, assinatura, ...)
    local ok, r, r2, r3 = pcall(vise.native.call, nome, assinatura, ...)
    if ok then
        return r, r2, r3
    end
    vise.log("rydecar: falha em " .. nome .. ": " .. tostring(r))
    return nil
end

local function existe(ped)
    return ped ~= nil and vise.native.handle_valid(ped) and nativo("ENTITY::DOES_ENTITY_EXIST", "h->b", ped) == true
end

local function largar_mascara(kit)
    if kit.colecao ~= nil then
        nativo("MISC::_RELEASE_OUTFIT_COLLECTION", "u32->", kit.colecao)
        kit.colecao = nil
    end
end

-- ============================================================================
-- Mascara: roupa de verdade, tirada do guarda-roupa do jogo
-- ============================================================================

local function colecao_do(ped)
    local c = nativo("MISC::_REQUEST_OUTFIT_COLLECTION", "->u32")
    if type(c) ~= "number" or c % 65536 == 65535 then
        return nil
    end
    if nativo("MISC::_COPY_PED_OUTFIT_TO_COLLECTION", "h,u32->b", ped, c) ~= true then
        nativo("MISC::_RELEASE_OUTFIT_COLLECTION", "u32->", c)
        return nil
    end
    return c
end

-- O item da loja aponta para a peca de roupa, que e o que a colecao aceita.
local function peca_do_item(item)
    local ficha = buffer.create(128)
    if nativo("ITEMDATABASE::ITEMDATABASE_FILLOUT_ITEM_INFO", "u32,buf->b", item, ficha) == true then
        local peca = buffer.readu32(ficha, 0x18)
        if peca ~= 0 then
            return peca
        end
    end
    return item
end

local function esta_vestindo(ped, peca)
    local c = colecao_do(ped)
    if c == nil then
        return false
    end
    local fim, achou = string.format("%08X", peca), false
    for i = 0, 99 do
        local item: any = nativo("VISE::_GET_OUTFIT_COLLECTION_ITEM", "i32,i32->u64", c, i)
        if type(item) ~= "string" or tonumber(item) == 0 then
            break
        end
        if string.upper(string.sub(item, -8)) == fim then
            achou = true
            break
        end
    end
    nativo("MISC::_RELEASE_OUTFIT_COLLECTION", "u32->", c)
    return achou
end

-- Categorias de roupa do jogo: mascaras e bandanas.
local ROSTO_COBERTO = { 0x7505EF42, 0xAD29236E, 0xD06BD5B2, 0xB8F8D0AE, 0x2406AF37, 0x5519B61A }

local function ja_tem_mascara(ped)
    for _, categoria in ipairs(ROSTO_COBERTO) do
        if nativo("PED::_IS_PED_WEARING_ITEM_IN_CATEGORY", "h,u32->b", ped, categoria) == true then
            return true
        end
    end
    return false
end

local function mascarar(kit, dt)
    local m = kit.mascara
    if m.etapa == "pronta" then
        return
    end
    m.s += dt
    if m.etapa == "escolher" then
        if m.s < 0.5 then
            return -- a roupa da pessoa ainda esta chegando
        end
        if m.i == 0 and ja_tem_mascara(kit.ped) then
            m.etapa = "pronta"
            vise.log("rydecar: mascara: ja veio com uma")
            return
        end
        m.s = 0
        largar_mascara(kit)
        while m.i < #m.lista do
            m.i += 1
            local peca = peca_do_item(m.lista[m.i])
            local c = colecao_do(kit.ped)
            if c == nil then
                break
            end
            if nativo("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "u32,u64->b", c, string.format("%s%08X", ESTADO_PADRAO, peca)) == true
                and nativo("VISE::_LOAD_OUTFIT_COLLECTION", "i32->b", c) == true
            then
                kit.colecao, m.peca, m.etapa = c, peca, "carregar"
                return
            end
            nativo("MISC::_RELEASE_OUTFIT_COLLECTION", "u32->", c)
        end
        m.etapa = "pronta"
        vise.log("rydecar: mascara: o jogo recusou todas")
    elseif m.etapa == "carregar" then
        local pedido = nativo("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "i32->h", kit.colecao)
        if pedido ~= nil and pedido ~= NINGUEM and nativo("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", pedido) == true then
            nativo("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", kit.ped, pedido, false)
            m.etapa, m.s = "conferir", 0
        elseif m.s > 5 then
            m.etapa, m.s = "escolher", 1
        end
    elseif m.etapa == "conferir" and m.s > 0.7 then
        if esta_vestindo(kit.ped, m.peca) then
            m.etapa = "pronta"
            vise.log(string.format("rydecar: mascara: vestida, item %08X", m.lista[m.i]))
        else
            m.etapa, m.s = "escolher", 1
        end
    end
end

function Fuga.equipar(ped, banco)
    local vida = nativo("ENTITY::GET_ENTITY_MAX_HEALTH", "h,b->i32", ped, false)
    if type(vida) == "number" and vida > 0 and vida < 2000 then
        vida *= Fuga.AJUSTE.VIDA
        nativo("ENTITY::SET_ENTITY_MAX_HEALTH", "h,i32->", ped, vida)
        nativo("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", ped, vida, NINGUEM, false, false)
    end
    nativo("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", ped, 209, true) -- sem morte por um tiro so na cabeca
    nativo("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", ped, 61, true) -- atira de dentro do carro
    nativo("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", ped, 75, false) -- e nao desce para brigar
    nativo("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", ped, 107, true) -- municao nao acaba
    nativo("PED::SET_PED_ACCURACY", "h,i32->", ped, Fuga.AJUSTE.PONTARIA)
    nativo("PED::SET_PED_COMBAT_ABILITY", "h,i32->", ped, 2) -- profissional
    vise.log("rydecar: vida do assaltante: " .. tostring(nativo("ENTITY::GET_ENTITY_HEALTH", "h->i32", ped)))
    local mascaras = if nativo("PED::IS_PED_MALE", "h->b", ped) == false then MASCARAS_MULHER else MASCARAS_HOMEM
    nativo("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, true) -- sirene e tiro nao tiram ele da tarefa
    return {
        ped = ped,
        arma = PISTOLAS[math.random(#PISTOLAS)], -- a que atira de dentro do carro
        longa = if banco then SUBMETRALHADORAS[math.random(#SUBMETRALHADORAS)] else nil, -- so a pe: no carro o jogo guarda
        espera = 0,
        pedidos = 0,
        mascara = { etapa = "escolher", lista = mascaras, i = 0, s = 0 },
    }
end

-- O jogo entrega a arma alguns quadros depois do pedido, entao confere antes de por na mao.
local function tem_arma(kit, arma)
    return nativo("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", kit.ped, arma, 0, false) == true
end

-- A arma chega vazia: municao de sobra, sem fim, e na mao.
local function municiar(kit, arma)
    local municao = nativo("WEAPON::_GET_DEFAULT_AMMO_TYPE_FOR_WEAPON", "u32->u32", arma)
    if type(municao) == "number" and municao ~= 0 then
        nativo("WEAPON::SET_PED_AMMO_BY_TYPE", "h,u32,i32,u32->", kit.ped, municao, 300, 0)
        vise.log("rydecar: municao do assaltante: " .. tostring(nativo("WEAPON::GET_PED_AMMO_BY_TYPE", "h,u32->i32", kit.ped, municao)))
    end
    nativo("WEAPON::_SET_PED_INFINITE_AMMO_ALL", "h,b->", kit.ped, true)
    nativo("WEAPON::_SET_PED_INFINITE_AMMO_CLIP", "h,b->", kit.ped, true)
    nativo("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", kit.ped, arma, true, 0, false, false, 4)
    nativo("WEAPON::_REFILL_AMMO_IN_CURRENT_PED_WEAPON", "h->b", kit.ped)
end

function Fuga.tick(kit, dt)
    if not existe(kit.ped) then
        return
    end
    mascarar(kit, dt)
    kit.espera -= dt
    if kit.armado then
        -- Assalto a banco: a submetralhadora vem depois, e so aparece na mao fora do carro.
        if kit.longa ~= nil then
            if kit.pediu_longa and tem_arma(kit, kit.longa) then
                if kit.alvo == nil and nativo("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", kit.ped, false, false, false) == false then
                    municiar(kit, kit.longa)
                    vise.log("rydecar: submetralhadora na mao, pistola guardada para o carro")
                end
                kit.longa = nil
            elseif kit.pediu_longa and kit.espera <= 0 then
                kit.longa = nil -- o jogo nao entregou: fica so a pistola
            elseif not kit.pediu_longa then
                kit.pediu_longa = true
                kit.espera = 2
                nativo("VISE::_GIVE_ITEM_TO_PED", "h,u32,i32->i32", kit.ped, kit.longa, 1)
            end
        end
        return
    end
    if kit.pedidos > 3 then
        return
    end
    if kit.pedidos > 0 and tem_arma(kit, kit.arma) then
        kit.armado = true
        kit.espera = 0
        municiar(kit, kit.arma)
        vise.log("rydecar: assaltante armado")
    elseif kit.espera <= 0 then
        kit.pedidos += 1
        kit.espera = 2
        if kit.pedidos > 3 then
            vise.log("rydecar: o jogo nao entregou a arma")
            return
        end
        if kit.pedidos > 1 then
            kit.arma = PISTOLAS[1]
        end
        nativo("VISE::_GIVE_ITEM_TO_PED", "h,u32,i32->i32", kit.ped, kit.arma, 1)
    end
end

-- ============================================================================
-- Tiros na policia
-- ============================================================================

local RAJADA = 0xD31265F2 -- FIRING_PATTERN_BURST_FIRE_DRIVEBY
local POR_QUADRO = 6 -- olhar todo mundo de uma vez trava o jogo
-- Cada lista trava o jogo por uns 50 ms: a espera dobra a cada uma, para a fuga longa nao engasgar.
local LISTA_PRIMEIRA_S = 4 -- segundos: a policia leva um pouco para chegar
local LISTA_S = 10 -- espera depois da primeira
local LISTA_MAX_S = 60
local radar = { i = 0, total = 0, falta_s = LISTA_PRIMEIRA_S, espera = LISTA_S, vez = 0, policiais = {}, alvos = {} }
local jeito = { n = 1, certo = false } -- a forma de atirar que o jogo aceita, descoberta na primeira fuga

local JEITOS = {
    function(ped, alvo)
        nativo("TASK::TASK_DRIVE_BY", "h,h,h,v3,f32,i32,b,u32->", ped, alvo, NINGUEM, 0, 0, 0,
            Fuga.AJUSTE.LONGE + 20, Fuga.AJUSTE.PONTARIA, false, RAJADA)
    end,
    function(ped, alvo)
        nativo("TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", ped, alvo, 0, 16, 0, 0)
    end,
    -- Ultimo recurso: a pessoa aponta e os disparos saem pelo proprio mod.
    function(ped, alvo)
        nativo("TASK::TASK_VEHICLE_AIM_AT_PED", "h,h->", ped, alvo)
    end,
}

local function distancia(a, b)
    local ax, ay, az = nativo("ENTITY::GET_ENTITY_COORDS", "h,b->v3", a, true)
    local bx, by, bz = nativo("ENTITY::GET_ENTITY_COORDS", "h,b->v3", b, true)
    if type(ax) ~= "number" or type(bx) ~= "number" then
        return math.huge
    end
    return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2 + (az - bz) ^ 2)
end

local function vivo(ped)
    return existe(ped) and nativo("ENTITY::IS_ENTITY_DEAD", "h->b", ped) ~= true
end

local function conhecido(ped)
    for _, p in ipairs(radar.policiais) do
        if p.ped == ped then
            return true
        end
    end
    return false
end

-- A viatura do mod nao conta: os outros policiais ainda precisam ser achados.
local function so_nossos()
    for _, p in ipairs(radar.policiais) do
        if not p.nosso then
            return false
        end
    end
    return true
end

-- Pede a lista de pessoas uma vez, guarda quem e policial e depois so acompanha esses.
-- Outra lista so quando nenhum deles esta perto e a ultima ja e velha.
local function procurar_policia(carro, dt)
    radar.falta_s -= dt
    if radar.i < radar.total then
        for _ = 1, math.min(POR_QUADRO, radar.total - radar.i) do
            local ped = nativo("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 0, radar.i)
            radar.i += 1
            if existe(ped) and nativo("PED::_IS_PED_A_COP", "h->b", ped) == true and vivo(ped) and not conhecido(ped) then
                table.insert(radar.policiais, { ped = ped, dist = distancia(ped, carro) })
            end
        end
    elseif #radar.alvos == 0 and radar.falta_s <= (if so_nossos() then 0 else -LISTA_S) then
        radar.total, radar.i, radar.falta_s = Perto.lista(), 0, radar.espera
        radar.espera = math.min(radar.espera * 2, LISTA_MAX_S)
    end
    for _ = 1, math.min(3, #radar.policiais) do
        radar.vez = radar.vez % #radar.policiais + 1
        local p = radar.policiais[radar.vez]
        p.dist = if vivo(p.ped) then distancia(p.ped, carro) else math.huge
        if p.dist > 200 then
            table.remove(radar.policiais, radar.vez)
            if #radar.policiais == 0 then
                break
            end
        end
    end
    radar.alvos = {}
    for _, p in ipairs(radar.policiais) do
        if p.dist <= Fuga.AJUSTE.PERTO then
            table.insert(radar.alvos, p)
        end
    end
    table.sort(radar.alvos, function(a, b)
        return a.dist < b.dist
    end)
end

-- Policial que o mod ja sabe quem e: entra na mira sem precisar da lista de pessoas.
function Fuga.apresentar(ped, carro)
    if not conhecido(ped) and vivo(ped) then
        local dist = distancia(ped, carro)
        if dist < 150 then
            table.insert(radar.policiais, { ped = ped, dist = dist, nosso = true })
        end
    end
end

local function cessar(kit)
    if kit.alvo ~= nil then
        kit.alvo = nil
        if existe(kit.ped) then
            nativo("TASK::CLEAR_PED_TASKS", "h,b,b->", kit.ped, false, false)
        end
    end
end

-- Arma na mao, com bala. Sentar no carro guarda a arma, entao repete a cada alvo novo.
local function empunhar(kit)
    nativo("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", kit.ped, kit.arma, true, 0, false, false, 4)
    nativo("WEAPON::_REFILL_AMMO_IN_CURRENT_PED_WEAPON", "h->b", kit.ped)
end

-- Antes de entrar no carro: a submetralhadora sai da mao e fica a pistola, que atira pela janela.
function Fuga.embarcar(kit)
    if kit == nil then
        return
    end
    kit.longa = nil
    if kit.armado then
        empunhar(kit)
    end
end

local function mirar(kit, alvo)
    empunhar(kit)
    kit.alvo, kit.alvo_s, kit.tiro_s, kit.tiros = alvo, 0, 0.6, 0
    JEITOS[jeito.n](kit.ped, alvo)
end

-- Um disparo da pessoa ate o alvo, em rajadas de quatro. Sai de fora do carro para nao acertar nele.
local function disparar(kit, dt)
    kit.tiro_s -= dt
    if kit.tiro_s > 0 then
        return
    end
    kit.tiros += 1
    kit.tiro_s = if kit.tiros % 4 == 0 then 1.1 else 0.16
    local x, y, z = nativo("ENTITY::GET_ENTITY_COORDS", "h,b->v3", kit.ped, true)
    local ax, ay, az = nativo("ENTITY::GET_ENTITY_COORDS", "h,b->v3", kit.alvo, true)
    if type(x) ~= "number" or type(ax) ~= "number" then
        return
    end
    local dx, dy, dz = ax - x, ay - y, az - z
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    if dist < 4 then
        return
    end
    local k = 2.8 / dist
    local erro = dist * (100 - Fuga.AJUSTE.PONTARIA) / 2500
    nativo("MISC::SHOOT_SINGLE_BULLET_BETWEEN_COORDS", "v3,v3,i32,b,u32,h,b,f32,b->",
        x + dx * k, y + dy * k, z + dz * k + 0.5,
        ax + (math.random() - 0.5) * 2 * erro, ay + (math.random() - 0.5) * 2 * erro, az + 0.3 + (math.random() - 0.5) * erro,
        20, false, kit.arma, kit.ped, true, -1, true)
end

-- Devolve true enquanto alguem esta mesmo atirando.
function Fuga.atirar(kits, carro, dt, perseguicao)
    if not perseguicao then
        for _, kit in ipairs(kits) do
            cessar(kit)
        end
        radar.i, radar.total, radar.policiais, radar.alvos = 0, 0, {}, {}
        radar.falta_s, radar.espera = LISTA_PRIMEIRA_S, LISTA_S
        return false
    end
    procurar_policia(carro, dt)
    local atirando = false
    for i, kit in ipairs(kits) do
        if kit.armado and vivo(kit.ped) then
            if kit.alvo ~= nil and (not vivo(kit.alvo) or distancia(kit.alvo, carro) > Fuga.AJUSTE.LONGE) then
                cessar(kit)
            end
            -- Outro policial bem mais perto: troca o alvo, no maximo a cada 3 segundos.
            kit.troca_s = (kit.troca_s or 0) + dt
            local perto = radar.alvos[1]
            if jeito.certo and kit.alvo ~= nil and kit.troca_s > 3 and perto ~= nil and perto.ped ~= kit.alvo then
                kit.troca_s = 0
                if perto.dist < distancia(kit.alvo, carro) * 0.6 then
                    cessar(kit)
                end
            end
            if kit.alvo == nil then
                local novo = radar.alvos[i] or radar.alvos[1]
                if novo ~= nil and vivo(novo.ped) and distancia(novo.ped, carro) <= Fuga.AJUSTE.LONGE then
                    if not kit.janela then
                        kit.janela = true
                        nativo("VEHICLE::ROLL_DOWN_WINDOWS", "h->", carro)
                    end
                    mirar(kit, novo.ped)
                end
            elseif jeito.n == #JEITOS then
                jeito.certo = true
                disparar(kit, dt)
            elseif not jeito.certo then
                -- Cada jeito tem 3 segundos para o jogo obedecer; o que funcionar fica.
                kit.alvo_s += dt
                if nativo("PED::IS_PED_SHOOTING", "h->b", kit.ped) == true or nativo("PED::IS_PED_DOING_DRIVEBY", "h->b", kit.ped) == true then
                    jeito.certo = true
                    vise.log("rydecar: assaltante atirando na policia, jeito " .. jeito.n)
                elseif kit.alvo_s > 3 then
                    local na_mao = buffer.create(16)
                    nativo("WEAPON::GET_CURRENT_PED_WEAPON", "h,buf,i32,b->b", kit.ped, na_mao, 0, false)
                    vise.log(string.format("rydecar: o jogo ignorou o jeito %d de atirar (arma na mao %08X, esperada %08X, pronta %s)", jeito.n,
                        buffer.readu32(na_mao, 0), kit.arma, tostring(nativo("WEAPON::IS_PED_WEAPON_READY_TO_SHOOT", "h->b", kit.ped))))
                    jeito.n += 1
                    for _, k in ipairs(kits) do
                        cessar(k)
                    end
                    if jeito.n == #JEITOS then
                        vise.log("rydecar: os disparos passam a sair pelo mod")
                    end
                end
            end
            atirando = atirando or (jeito.certo and kit.alvo ~= nil)
        end
    end
    return atirando
end

-- Entra no lugar: velocidade 2 corre, 1 anda.
function Fuga.entrar(ped, x, y, z, velocidade)
    nativo("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", ped, x, y, z, velocidade, NINGUEM, false, 786603, -1)
end

-- Mascara vestida, ou recusada: a roupa so troca bem com a pessoa fora do carro.
function Fuga.pronto(kit)
    return kit ~= nil and kit.mascara.etapa == "pronta"
end

-- Depois da corrida a mascara continua no rosto ate a pessoa sumir de vista.
local soltos = {}

function Fuga.soltar(kit)
    kit.alvo = nil
    table.insert(soltos, { kit = kit, s = 0 })
end

function Fuga.tick_soltos(dt)
    for i = #soltos, 1, -1 do
        local s = soltos[i]
        s.s += dt
        local eu = if s.s > 15 then nativo("PLAYER::PLAYER_PED_ID", "->h") else nil
        local longe = eu ~= nil and existe(s.kit.ped) and distancia(s.kit.ped, eu) > 80
        if s.s > 120 or longe or not existe(s.kit.ped) then
            largar_mascara(s.kit)
            table.remove(soltos, i)
        end
    end
end

function Fuga.encerrar(kits)
    for _, s in ipairs(soltos) do
        largar_mascara(s.kit)
    end
    for _, kit in ipairs(kits) do
        largar_mascara(kit)
    end
    soltos = {}
end

return Fuga
