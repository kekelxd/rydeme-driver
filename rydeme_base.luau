--!nonstrict
-- SPDX-License-Identifier: GPL-3.0-only
-- O que as partes novas do mod tem em comum: chamar o jogo com seguranca e a trava em disco,
-- que desliga uma parte se o jogo cair na hora em que ela roda.

local Base = {}

function Base.nativo(nome, assinatura, ...)
    local ok, r, r2, r3 = pcall(vise.native.call, nome, assinatura, ...)
    if ok then
        return r, r2, r3
    end
    vise.log("rydecar: falha em " .. nome .. ": " .. tostring(r))
    return nil
end

local nativo = Base.nativo

function Base.existe(e)
    return e ~= nil and vise.native.handle_valid(e) and nativo("ENTITY::DOES_ENTITY_EXIST", "h->b", e) == true
end

function Base.vivo(e)
    return Base.existe(e) and nativo("ENTITY::IS_ENTITY_DEAD", "h->b", e) ~= true
end

function Base.onde(e)
    local x, y, z = nativo("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
    return if type(x) == "number" then x else nil, y, z
end

-- Resultado de um pedido de criacao: a entidade, false se falhou, nil se ainda nao saiu.
function Base.resultado(pedido, vencido)
    local estado, criado = nativo("VISE::_CREATE_RESULT", "u32->i32,h", pedido)
    if estado == 1 and not vencido then
        return nil
    end
    nativo("VISE::_CREATE_RELEASE", "u32->", pedido)
    return if estado == 2 and Base.existe(criado) then criado else false
end

-- Trava em disco. `entrar` antes da parte arriscada e `sair` depois dela.
-- Se o jogo cair duas vezes seguidas no meio, `desligada` vem true, ate a versao mudar. Uma vez so nao
-- basta: trocar o script com o jogo aberto deixa a mesma marca. Qualquer sucesso zera a conta.
function Base.trava(nome, versao)
    local t = setmetatable({ usos = 0, s = 0 }, { __index = function(t, campo)
        if campo ~= "desligada" then
            return nil
        end
        local gravado = tostring(vise.storage.get(nome) or "")
        local desligada = gravado == "repetindo " .. versao or gravado == "desligada " .. versao
        rawset(t, "desligada", desligada)
        rawset(t, "marca", if gravado == "tentando " .. versao then "repetindo " else "tentando ")
        if desligada then
            vise.storage.set(nome, "desligada " .. versao)
            vise.log("rydecar: " .. nome .. ": desligado, o jogo caiu duas vezes seguidas")
        elseif t.marca == "repetindo " then
            vise.log("rydecar: " .. nome .. ": nao terminou da ultima vez, tentando de novo")
        end
        return desligada
    end })
    function t.entrar()
        if t.usos == 0 and not t.desligada then
            t.s = 0
            vise.storage.set(nome, t.marca .. versao)
        end
        t.usos += 1
    end
    function t.sair()
        t.usos = math.max(0, t.usos - 1)
        if t.usos == 0 and not t.desligada then
            vise.storage.set(nome, "ok " .. versao)
            t.marca = "tentando "
        end
    end
    -- Ja deu tempo de a marca chegar ao disco.
    function t.gravada()
        return t.s > 1.5
    end
    return t
end

return Base
