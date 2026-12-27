--!nonstrict
-- SPDX-License-Identifier: GPL-3.0-only
-- Bolsa de dinheiro nas costas do assaltante: a mesma que o jogador usa, presa com a tarefa de
-- carregar do proprio jogo, que cuida do encaixe. So existe com a pessoa a pe: some ao sentar no
-- carro e volta quando ela desce. Se o jogo recusar, a corrida segue sem bolsa.

local Base = require("rydeme_base")
local nativo, existe = Base.nativo, Base.existe

local Bolsa = {}

local VERSAO = "3" -- troque para tentar de novo depois de a trava desligar
Bolsa.MODELO = "0xCC8B2EC5037E818D" -- prop_am_con_bag_player_duffle_01a
local CONFIG = 0xF381087C -- a que o jogo usa quando o jogador poe a bolsa nas costas
local COSTAS = vise.joaat("HUMAN_DUFFLE_BACK")
local TENTATIVAS = 2

local trava = Base.trava("bolsa", VERSAO)

function Bolsa.nova()
    return { etapa = "esperar", s = 0, tentativas = 0 }
end

local function soltar_trava(b)
    if b.marcada then
        b.marcada = nil
        trava.sair()
    end
end

-- Apaga a bolsa e esquece o pedido, se houver.
function Bolsa.largar(b)
    if b.pedido ~= nil then
        local objeto = Base.resultado(b.pedido, true)
        b.pedido = nil
        b.objeto = b.objeto or objeto or nil
    end
    if existe(b.objeto) then
        nativo("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(b.objeto))
    end
    b.objeto = nil
    b.etapa, b.s = "esperar", 0
    soltar_trava(b)
end

local function ir_para(b, etapa)
    b.etapa, b.s = etapa, 0
end

local function falhou(b, motivo)
    vise.log("rydecar: bolsa: " .. motivo)
    Bolsa.largar(b)
    b.tentativas += 1
    if b.tentativas >= TENTATIVAS then
        ir_para(b, "desistiu")
    end
end

local function presa(b, ped)
    return nativo("ENTITY::_GET_ENTITY_ATTACHED_AT_SLOT", "h,u32->h", ped, COSTAS) == b.objeto
        or nativo("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", b.objeto, ped) == true
end

local ETAPAS = {}

-- A marca em disco ja vai sendo gravada enquanto a pessoa se veste, para nao somar espera.
function ETAPAS.esperar(b, ped, pode, entrando)
    if b.s > 0.3 and not entrando then
        b.marcada = true
        trava.entrar()
        ir_para(b, "aviso")
    end
end

function ETAPAS.aviso(b, ped, pode)
    if not pode or not trava.gravada() then
        return
    end
    local x, y, z = Base.onde(ped)
    if x == nil then
        return
    end
    local pedido = nativo("VISE::_CREATE_OBJECT_TRACKED", "u64,v3,b->u32", Bolsa.MODELO, x + 0.7, y, z, true)
    if type(pedido) ~= "number" or pedido == 0 then
        falhou(b, "o jogo recusou criar")
        return
    end
    b.pedido = pedido
    ir_para(b, "criar")
end

function ETAPAS.criar(b)
    local objeto = Base.resultado(b.pedido, b.s > 6)
    if objeto == nil then
        return
    end
    b.pedido = nil
    if objeto == false then
        falhou(b, "nao apareceu")
        return
    end
    b.objeto = objeto
    nativo("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", objeto, true, true)
    nativo("TASK::_REQUEST_CARRIABLE_CONFIG", "u32,h->", CONFIG, objeto)
    ir_para(b, "config")
end

function ETAPAS.config(b, ped)
    if nativo("TASK::_HAS_REQUESTED_CARRIABLE_CONFIG_LOADED", "u32,h->b", CONFIG, b.objeto) == true then
        nativo("TASK::TASK_CARRIABLE", "h,u32,h,u32,i32->", b.objeto, CONFIG, ped, COSTAS, 0)
        ir_para(b, "prender")
    elseif b.s > 3 then
        falhou(b, "configuracao nao chegou")
    end
end

-- Devolve true no instante em que a bolsa prende.
function ETAPAS.prender(b, ped)
    if presa(b, ped) then
        vise.log(string.format("rydecar: bolsa nas costas do assaltante em %.1f s", b.s))
        ir_para(b, "costas")
        return true
    elseif b.s > 3 then
        falhou(b, "nao prendeu nas costas")
    end
    return false
end

function ETAPAS.costas(b, ped)
    if b.s < 1 then
        return
    end
    b.s = 0
    b.firme = (b.firme or 0) + 1
    if b.firme == 3 then
        soltar_trava(b) -- passou por tudo sem cair
    end
    if not presa(b, ped) then
        b.firme = nil
        falhou(b, "saiu das costas")
    end
end

-- `pode`: a pessoa esta com a roupa pronta e nao esta entrando no carro.
-- Devolve true quando a bolsa acaba de prender: a ordem que a pessoa seguia pode ter se perdido.
function Bolsa.tick(b, ped, dt, pode, entrando)
    if trava.desligada then
        return false
    end
    b.s += dt
    if b.objeto ~= nil and not existe(b.objeto) then
        b.objeto = nil
        b.firme = nil
        falhou(b, "sumiu")
    end
    if b.etapa == "desistiu" then
        return false
    end
    return ETAPAS[b.etapa](b, ped, pode, entrando) == true
end

-- Ja prendeu, ou nao vai prender: ninguem precisa esperar por ela.
function Bolsa.resolvida(b)
    return trava.desligada or b.etapa == "costas" or b.etapa == "desistiu"
end

-- Uma vez por quadro: conta o tempo da marca em disco.
function Bolsa.relogio(dt)
    trava.s += dt
end

-- O jogo esta fechando normalmente: a marca nao pode ficar para tras.
function Bolsa.destravar()
    if trava.usos > 0 then
        trava.usos = 1
        trava.sair()
    end
end

return Bolsa
