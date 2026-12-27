-- SPDX-License-Identifier: GPL-3.0-only
-- Memoria do Rydeme DRIVER: quem ja andou com voce, como foi, e o que muda quando a pessoa volta.
-- Assaltantes ficam de fora.
local Perfil = require("rydeme_perfil")

local Memoria = {}

local GUARDAR = 20 -- pessoas lembradas
local FIEL = 3 -- viagens boas para virar cliente fiel
local CHANCE = 0.25 -- corridas com alguem conhecido, quando ja ha varios

-- O que a pessoa diz ao entrar e o que muda na corrida, conforme a ultima viagem.
local LEMBRANCAS = {
    bem = { gorjeta = 0.1, frases = { "Você de novo! Que sorte.", "Opa, meu motorista preferido!" } },
    batida = { batida = 1.5, frases = { "Hoje sem bater, tá?", "Vê se desvia do poste hoje." } },
    atraso = { prazo = 0.85, frases = { "Vê se chega na hora dessa vez.", "Hoje sem turismo, hein?" } },
    policia = { policia = 1.5, frases = { "Sem polícia hoje, por favor.", "Cadê a viatura? Brincadeira!" } },
    ruim = { frases = { "Vou te dar mais uma chance.", "Capricha hoje, viu?" } },
    fiel = { gorjeta = 0.15, preco = 1.1, frases = { "Com você eu vou tranquilo!", "Já falei de você pra geral!" } },
}

-- Da mais nova para a mais velha: { nome, corridas, boas, ruins, nota_p, fato }
local pessoas = {}

-- Le os conhecidos de quem esta jogando.
function Memoria.carregar()
    pessoas = {}
    for linha in string.gmatch(tostring(Perfil.ler("memoria") or ""), "[^\n]+") do
        local nome, c, b, r, n, fato = string.match(linha, "^([^|]+)|(%d+)|(%d+)|(%d+)|([%d%.]+)|(%a+)$")
        if nome ~= nil and LEMBRANCAS[fato] ~= nil and #pessoas < GUARDAR then
            table.insert(pessoas, {
                nome = nome, corridas = tonumber(c), boas = tonumber(b), ruins = tonumber(r), nota_p = tonumber(n) or 4.5, fato = fato,
            })
        end
    end
end

local function guardar()
    local linhas = {}
    for _, p in ipairs(pessoas) do
        table.insert(linhas, string.format("%s|%d|%d|%d|%.1f|%s", p.nome, p.corridas, p.boas, p.ruins, p.nota_p, p.fato))
    end
    Perfil.gravar("memoria", table.concat(linhas, "\n"))
end

local function achar(nome)
    for i, p in ipairs(pessoas) do
        if p.nome == nome then
            return p, i
        end
    end
    return nil, nil
end

function Memoria.fiel(p)
    return p.boas >= FIEL and p.boas > p.ruins * 2
end

-- Duas viagens ruins, e mais ruins do que boas: a pessoa nao chama mais.
local function desistiu(p)
    return p.ruins >= 2 and p.ruins > p.boas
end

function Memoria.conhece(nome)
    return achar(nome) ~= nil
end

function Memoria.esquecer(nome)
    local _, i = achar(nome)
    if i ~= nil then
        table.remove(pessoas, i)
        guardar()
    end
end

-- Guarda como foi a corrida. Devolve true se a pessoa acabou de virar cliente fiel.
function Memoria.lembrar(r, nota_p)
    local p, i = achar(r.nome)
    if p == nil then
        p = { nome = r.nome, corridas = 0, boas = 0, ruins = 0, nota_p = nota_p }
    else
        table.remove(pessoas, i)
    end
    local era = Memoria.fiel(p)
    p.corridas += 1
    if r.nota >= 4.5 then
        p.boas += 1
    elseif r.nota < 3.5 then
        p.ruins += 1
    end
    p.fato = if r.nota >= 4.5 then "bem"
        elseif r.policia then "policia"
        elseif r.batidas > 0 then "batida"
        elseif r.atrasou then "atraso"
        else "ruim"
    table.insert(pessoas, 1, p)
    -- Cheio: sai quem nao aparece ha mais tempo, e os fieis por ultimo.
    if #pessoas > GUARDAR then
        local sai = #pessoas
        for k = #pessoas, 2, -1 do
            if not Memoria.fiel(pessoas[k]) then
                sai = k
                break
            end
        end
        table.remove(pessoas, sai)
    end
    guardar()
    return Memoria.fiel(p) and not era
end

-- Alguem conhecido para esta corrida, ou nil. `recentes` sao os nomes das ultimas ofertas.
function Memoria.sortear(recentes)
    local urna, quantos = {}, 0
    for _, p in ipairs(pessoas) do
        local agora = false
        for i = math.max(1, #recentes - 9), #recentes do
            agora = agora or recentes[i] == p.nome
        end
        if not agora and not desistiu(p) then
            quantos += 1
            for _ = 1, if Memoria.fiel(p) then 3 else 1 do
                table.insert(urna, p)
            end
        end
    end
    -- Com pouca gente conhecida, a mesma pessoa nao pode voltar toda hora.
    if quantos == 0 or math.random() >= math.min(CHANCE, quantos * 0.08) then
        return nil
    end
    local p = urna[math.random(#urna)]
    local fiel = Memoria.fiel(p)
    -- O fiel ainda reclama se a ultima viagem foi mal.
    local l = LEMBRANCAS[if fiel and p.fato == "bem" then "fiel" else p.fato]
    return {
        nome = p.nome,
        nota = p.nota_p,
        selo = if fiel then "Cliente fiel, paga 10% mais" else "Já andou com você",
        fiel = fiel,
        fato = p.fato,
        frase = l.frases[math.random(#l.frases)],
        preco = if fiel then LEMBRANCAS.fiel.preco else 1,
        gorjeta = l.gorjeta or 0,
        batida = l.batida or 1,
        prazo = l.prazo or 1,
        policia = l.policia or 1,
    }
end

function Memoria.quantos_fieis()
    local n = 0
    for _, p in ipairs(pessoas) do
        n += if Memoria.fiel(p) then 1 else 0
    end
    return n
end

-- Para a tela do app: os fieis primeiro, depois quem esta mais perto de virar.
function Memoria.lista()
    local lista = {}
    for i, p in ipairs(pessoas) do
        if not desistiu(p) then
            table.insert(lista, { nome = p.nome, corridas = p.corridas, fiel = Memoria.fiel(p), ordem = i, parte = math.min(1, p.boas / FIEL) })
        end
    end
    table.sort(lista, function(a, b)
        if a.fiel ~= b.fiel then
            return a.fiel
        elseif a.parte ~= b.parte then
            return a.parte > b.parte
        end
        return a.ordem < b.ordem
    end)
    return lista
end

return Memoria
