-- SPDX-License-Identifier: GPL-3.0-only
-- Resumo da ultima corrida: abre sozinho depois do pagamento e fica guardado no app.
local Idioma = require("rydeme_idioma")
local Perfil = require("rydeme_perfil")

-- `novo` fica ligado ate o jogador ver o resumo.
local Resumo = { ultima = nil, novo = false }

function Resumo.guardar(r)
    local u = {
        nome = r.nome,
        nota = if r.sem_avaliacao then 0 else r.nota,
        total = r.total,
        gorjeta = r.gorjeta,
        metros = math.floor(r.metros or 0),
        segundos = math.floor(r.segundos or 0),
        comentario = r.comentario,
    }
    Resumo.ultima, Resumo.novo = u, true
    Perfil.gravar("ultima", string.format("%s|%.1f|%d|%d|%d|%d|%s", u.nome, u.nota, u.total, u.gorjeta, u.metros, u.segundos, u.comentario))
end

function Resumo.carregar()
    Resumo.ultima, Resumo.novo = nil, false
    local nome, nota, total, gorjeta, metros, segundos, comentario =
        string.match(tostring(Perfil.ler("ultima") or ""), "^(.-)|([%d%.]+)|(%d+)|(%d+)|(%d+)|(%d+)|(.*)$")
    if nome ~= nil then
        Resumo.ultima = {
            nome = nome,
            nota = tonumber(nota) or 0,
            total = tonumber(total),
            gorjeta = tonumber(gorjeta),
            metros = tonumber(metros),
            segundos = tonumber(segundos),
            comentario = comentario,
        }
    end
end

local function duracao(s)
    return if s >= 60 then string.format("%d min", (s + 30) // 60) else s .. " s"
end

-- o = { ganhos, avaliar? = funcao, ver_ganhos = funcao, voltar = funcao, distancia = funcao }
function Resumo.linhas(o)
    local u = Resumo.ultima
    Resumo.novo = false
    return {
        compacto = true,
        destaque = { feito = true, titulo = "Corrida concluída", valor = u.total, legenda = "Pagamento recebido" },
        {
            icone = "user",
            titulo = if u.nota > 0 then string.format("%s  %.1f", u.nome, u.nota) else u.nome,
            esquerda = u.comentario,
            direita = if o.avaliar ~= nil then "Avaliar" else nil,
            acao = o.avaliar,
        },
        {
            icone = "route",
            titulo = "Viagem",
            esquerda = if u.gorjeta > 0 then Idioma.t("Gorjeta de $%d", u.gorjeta) else "Sem gorjeta",
            direita = o.distancia(u.metros),
            detalhe = duracao(u.segundos),
        },
        { icone = "wallet", titulo = "Ganhos", esquerda = "Ver últimas corridas", direita = "$" .. o.ganhos, acao = o.ver_ganhos },
        { icone = "arrow-left", titulo = "Voltar", esquerda = "Voltar para o início", acao = o.voltar },
    }
end

return Resumo
