--!nonstrict
-- SPDX-License-Identifier: GPL-3.0-only
-- Rydeme DRIVER: aplicativo de motorista para GTA VI 1.0.2.1 (VISE / Luau). Somente offline.
--
-- Tudo comeca no celular do jogo, no app Rydeme DRIVER: ficar online, registrar o carro,
-- cancelar a corrida, avaliar o passageiro e ler as avaliacoes. O Rydeme original do jogo
-- nao e alterado.
-- Com uma oferta na tela, da para responder sem abrir o celular:
--   aceitar  tocar a buzina ou F6
--   recusar  deixar expirar ou F5

local WorldNav = require("world_nav")
local MissionFlow = require("mission_flow")
local NpcDirector = require("npc_director")
local VehicleHelpers = require("vehicle_helpers")
local Tela = require("rydeme_tela")
local Idioma = require("rydeme_idioma")
local Carros = require("rydeme_carros")
local Voz = require("rydeme_voz")
local Fuga = require("rydeme_fuga")
local Lugares = require("rydeme_lugares")
local Perto = require("rydeme_perto")
local Viatura = require("rydeme_viatura")
local Memoria = require("rydeme_memoria")
local Perfil = require("rydeme_perfil")
local Resumo = require("rydeme_resumo")

-- ============================================================================
-- Ajustes: pode mudar e salvar com o jogo aberto
-- ============================================================================

local CONFIG = {
    -- Distancias em metros, em linha reta
    BUSCA_MIN = 120,
    BUSCA_MAX = 380,
    VIAGEM_MIN = 600,
    VIAGEM_MAX = 2200,
    LIMITE_VIA = 45, -- acima disto (milhas por hora) a via e rodovia e ninguem embarca nem desce
    RAIO_PARADA = 16, -- o quao perto precisa parar do passageiro ou do destino
    DIST_CRIAR = 130, -- o passageiro so aparece quando voce chega perto
    DIST_ASSALTO = 230, -- o assaltante aparece antes: ainda veste a mascara e pega a bolsa
    RAIO_PEDESTRE = 60, -- ate onde do ponto um pedestre pode ser chamado

    -- Preco em dolares
    TARIFA_BASE = 10,
    PRECO_POR_KM = 22,
    FATOR_RUA = 1.3, -- a rua e mais longa que a linha reta
    BUSCA_POR_KM = 10, -- ir buscar quem esta longe tambem conta

    -- Preco dinamico: quanto cada situacao soma ao preco (0.25 = 25%)
    EXTRA_CHUVA = 0.25,
    EXTRA_TEMPORAL = 0.5,
    EXTRA_NOITE = 0.2, -- das 22h as 5h
    EXTRA_PICO = 0.15, -- das 7h as 9h e das 17h as 19h
    EXTRA_AEROPORTO = 0.2,

    CHANCE_LUGAR = 0.65, -- corridas que terminam em um estabelecimento do mapa

    -- Viagem longa: o passageiro quer ir para outra cidade. O preco esta em PERFIS.cidade.
    CHANCE_CIDADE = 0.15, -- com a preferencia "Longas", o dobro; com "Curtas", nenhuma
    CIDADE_MIN = 3000,
    CIDADE_MAX = 10000,
    CIDADE_INTERVALO = 4, -- outras ofertas entre uma viagem longa e a seguinte
    CIDADE_ESTREIA = 5, -- com tantas corridas feitas, a primeira viagem longa vem logo

    -- Tempos em segundos
    ESPERA_OFERTA = 6,
    DURACAO_OFERTA = 20,
    LIMITE_BUSCA = 300,
    LIMITE_FORA = 30, -- fora do carro com corrida em andamento

    GPS_SLOT = 3,

    -- Registro e passageiros VIP
    LATARIA_REGISTRO = 0.7, -- a vistoria reprova carro mais batido que isto (1 = inteiro)
    LATARIA_VIP = 0.9,
    NOTA_VIP = 4.5,

    -- Modo Babydriver
    TESTE_ASSALTO = "", -- so para testar: com um texto novo, toda oferta e um assalto ate um embarcar; "" desliga
    ESCONDERIJO_MAX = 5000, -- ate onde procurar um esconderijo quando nao ha um na distancia escolhida
    LUGAR_MAX = 1500, -- ate onde procurar uma loja ou um banco de verdade
    BANCO_MAIS = { 5000, 10000, 20000 }, -- sem banco nessa distancia, procura cada vez mais longe
    VIATURA_NO_LOCAL = 1, -- viaturas do mod paradas perto do assalto; a policia do jogo faz o resto
    VIATURAS_DO_MOD = false, -- true: usa `viaturas` de cada assalto e manda tambem reforcos na fuga
    FUGA_MIN = 120, -- despistou antes disto: a policia acha voce mais uma vez, com aviso (0 desliga)
    ACHAR_S = 10, -- segundos entre o aviso e a policia voltar
    FUGA_MAX = 720, -- 12 minutos: depois disto a policia desiste, para a corrida nunca travar
    REFORCO_S = 8, -- tempo minimo entre um reforco e outro
    CORRER_MPS = 22, -- acima disto (uns 80 km/h) a bolsa enche durante a fuga
    ESTILO_S = 45, -- segundos correndo para chegar ao maximo
    ESTILO_MAX = 1, -- quanto o preco pode subir (8x vira 16x)
    PERDA_BATIDA = 0.08, -- parte do dinheiro que cai a cada batida
    MINUTO_BOLSA = 0.1, -- parte do preco que entra na bolsa a cada minuto de fuga (o banco tem a dele: `minuto`)
}

-- A categoria vem do modelo do carro e decide a tarifa e quem chama.
-- vip = chance de a oferta ser VIP, com a nota minima atingida.
local CATEGORIAS = {
    economico = { nome = "Econômico", linha = "Categoria Econômico", tarifa = 1, texto = "Tarifa padrão", vip = 0 },
    conforto = { nome = "Conforto", linha = "Categoria Conforto", tarifa = 1.25, texto = "Tarifa 25% maior", vip = 0.2 },
    moto = { nome = "Moto", linha = "Categoria Moto", tarifa = 1, texto = "Tarifa padrão", vip = 0, moto = true },
    luxo = { nome = "Luxo", linha = "Categoria Luxo", tarifa = 1.6, texto = "Tarifa 60% maior", vip = 0.4 },
}
-- Para modelos fora da lista: classe do jogo -> categoria. As outras classes nao sao aceitas.
local CLASSES = {
    [0] = "economico", [1] = "economico", [2] = "conforto", [3] = "conforto", [4] = "economico",
    [5] = "economico", [6] = "conforto", [7] = "luxo", [8] = "moto", [9] = "economico", [12] = "economico", [29] = "economico",
}

-- preco e prazo multiplicam os valores normais; batida e atraso, o desconto na nota.
-- limite em m/s: acima dele por dois segundos, o passageiro reclama e a nota cai.
local PERFIS = {
    comum = {
        icone = "user", dica = "Viagem normal",
        preco = 1, prazo = 1, batida = 1, atraso = 1, gorjeta = 0.25,
    },
    atrasado = {
        nome = "Atrasado", icone = "timer", dica = "Com pressa, dá boa gorjeta",
        preco = 1.1, prazo = 0.8, batida = 0.5, atraso = 2, gorjeta = 0.45, so_no_prazo = true,
        saudacao = "Estou atrasado, pode acelerar!",
        devagar = "Dá pra ir mais rápido?",
        apertado = "Vou perder meu compromisso!",
        elogio = "Isso, continua assim!",
        bom = { "Chegou na hora, me salvou!", "Voou baixo, salvou meu trampo!" },
        tarde = { "Perdi meu compromisso.", "Meu chefe vai me matar, mano." },
    },
    tranquilo = {
        nome = "Tranquilo", icone = "leaf", dica = "Quer uma viagem suave",
        preco = 1, prazo = 1.4, batida = 1.5, atraso = 0.5, gorjeta = 0.3, limite = 25,
        saudacao = "Sem pressa, vá com calma.",
        correndo = "Calma aí, vai devagar!",
        elogio = "Que viagem boa!",
        bom = { "Viagem tranquila, adorei.", "Paz total, quase dormi." },
        corrido = { "Corre demais para o meu gosto.", "Calma, piloto! Quase infartei." },
    },
    vip = {
        nome = "VIP", icone = "crown", dica = "Exige conforto, paga bem",
        preco = 1.6, prazo = 1.1, batida = 2, atraso = 1.5, gorjeta = 0.4, limite = 33,
        saudacao = "Boa viagem. Cuidado com o carro.",
        correndo = "Mais devagar, por favor.",
        elogio = "Muito confortável, obrigado.",
        bom = { "Serviço de primeira.", "Chique demais, meu bem." },
        corrido = { "Esperava mais conforto.", "Luxo só no preço, viu?" },
    },
    cidade = {
        nome = "Viagem longa", icone = "route", dica = "Outra cidade, paga 4x",
        preco = 4, prazo = 1.3, batida = 0.6, atraso = 0.6, gorjeta = 0.2,
        saudacao = "A viagem é longa, bora!",
        apertado = "Vou perder meu compromisso!",
        elogio = "Que viagem boa!",
        bom = { "Cruzou o mapa e nem cansei.", "Longe pra caramba, valeu!" },
    },
    -- Modo Babydriver: a policia ja vem atras no embarque, e correr aumenta o dinheiro.
    loja = {
        nome = "Assalto a loja", icone = "store", dica = "Fuga, paga 8x ou mais",
        preco = 8, prazo = 2, batida = 0.2, atraso = 0.3, gorjeta = 0, assalto = true, estrelas = 3, viaturas = 2, reforcos = 3,
        devagar = "Acelera! Eles estão vindo!",
    },
    banco = {
        nome = "Assalto a banco", icone = "landmark", dica = "Fuga, paga 40x ou mais",
        preco = 40, minimo = 4000, minuto = 0.2, prazo = 2, batida = 0.2, atraso = 0.3, gorjeta = 0, assalto = true, estrelas = 4, fixas = true, viaturas = 3, reforcos = 4,
        -- A fuga do banco aperta com o tempo. `juntas`: viaturas na rua ao mesmo tempo; `extras`: reforcos
        -- alem dos normais; `pausa`: segundos entre um e outro.
        fases = {
            { desde = 240, juntas = 4, extras = 4, pausa = 12 },
            { desde = 480, juntas = 4, extras = 8, pausa = 12 },
        },
        devagar = "Acelera! Eles estão vindo!",
    },
}

-- Nomes que servem para qualquer pessoa: a aparencia vem de quem esta na rua.
local NOMES = {
    "Alex", "Dani", "Ariel", "Cris", "Sam", "Jordan", "Duda", "Robin", "Morgan", "Casey", "Quinn", "Jamie",
    "Taylor", "Kai", "Remy", "Noa", "Sasha", "Charlie", "Frankie", "Riley", "Avery", "Parker", "Rowan",
    "Skyler", "Reese", "Finley", "Harley", "Hayden", "Jessie", "Kendall", "Logan", "Peyton",
    "Phoenix", "River", "Sage", "Blake", "Dakota", "Drew", "Ellis", "Jules", "Kerry", "Lee",
    "Micah", "Nico", "Pat", "Rory", "Shay", "Spencer", "Tatum", "Toni", "Val", "Wren", "Ash", "Bailey",
    "Blair", "Carey", "Corey", "Dana", "Devin", "Eden", "Emery", "Gray", "Indigo", "Jaden",
    "Kit", "Lane", "Lennon", "Marley", "Milan", "Nicky", "Oakley", "Presley", "Ray", "Reagan", "Ren", "Rio",
    "Shiloh", "Sidney", "Sloan", "Stevie", "Storm", "Sunny", "Teddy", "Tracy", "Yuri", "Andy", "Angel",
    "Ali", "Amari", "Adri", "Alê", "Gabi", "Rafa", "Isa", "Lu", "Nat", "Cruz", "Camille", "Claude",
    "Maxime", "Yannick",
}
local ultimos_nomes = {} -- os que acabaram de aparecer esperam a vez
-- Protagonistas, que nunca viram passageiros.
-- Quem nunca vira passageiro: os protagonistas e quem tem voz de motorista ("Pediu um Rydeme?").
local NAO_SERVE = {
    ["0xFBF1DAE41545B75D"] = true, -- Jason
    ["0x6B13B6B43F959856"] = true, -- Lucia
    ["0xB7994351C2B24C88"] = true, -- motoristas do Rydeme
    ["0x344946032DCC4E1F"] = true,
    ["0x0EDDAC5BDE4EDD1E"] = true,
    ["0x6DE599868D741FCD"] = true,
    ["0x1C472CCDCB0CF27D"] = true, -- taxistas
    ["0xF8F1E574579FD5C0"] = true,
    ["0x672DBB576A4C4FB0"] = true,
}

local CARTEIRA = 0x96F2DE61 -- PATHSET_PLAYER_CURRENCY
local PARADO_MPS = 0.8

-- ============================================================================
-- Estado
-- ============================================================================

local blips = WorldNav.BlipTracker.new()
local elenco = NpcDirector.Director.new({ default_cleanup_mode = "delete", prune_dead_on_tick = false })

local online = false
local proxima_oferta = 0 -- segundos ate a proxima oferta
-- Tudo isto e de quem esta jogando, e quem preenche e Perfil.carregar.
local modelo_registrado = nil
local corridas, ganhos, soma_notas = 0, 0, 0
local avaliacoes = {} -- da mais nova para a mais velha: { nome, nota, comentario }
local ultimas = {} -- ultimas corridas, da mais nova para a mais velha: { nome, valor, nota, perfil }
local sessao = { corridas = 0, ganhos = 0, segundos = 0 } -- desde que o jogo abriu

-- O que o motorista aceita, escolhido no app.
local DISTANCIAS = {
    todas = { nome = "Todas", proxima = "curtas", minimo = 600, maximo = 2200 },
    curtas = { nome = "Curtas", proxima = "longas", minimo = 500, maximo = 1100 },
    longas = { nome = "Longas", proxima = "todas", minimo = 1400, maximo = 2600 },
}
local preferencias = { distancia = "todas", babydriver = true }
for _, chave in ipairs({ "pref_botoes", "pref_suspeito", "sondas_ok" }) do
    if vise.storage.get(chave) ~= nil then
        vise.storage.set(chave, nil) -- opcao que saiu do app
    end
end
local historico = {} -- por modelo de veiculo registrado: { corridas, ganhos }
local para_avaliar = nil -- passageiro que ainda nao recebeu a sua nota
local evitar = {} -- quem recebeu 1 ou 2 estrelas nao aparece mais nesta sessao
local tela_app = "inicio" -- inicio | resumo | carro | avaliar | avaliacoes

Perfil.GUARDAR = 50 -- avaliacoes e corridas guardadas de cada personagem

function Perfil.carregar(dono)
    Perfil.sessoes[Perfil.dono] = { sessao = sessao, para_avaliar = para_avaliar }
    Perfil.dono = dono
    local antes = Perfil.sessoes[dono] or {}
    sessao = antes.sessao or { corridas = 0, ganhos = 0, segundos = 0 }
    para_avaliar = antes.para_avaliar
    tela_app = "inicio"

    modelo_registrado = Perfil.ler("modelo")
    corridas = tonumber(Perfil.ler("corridas")) or 0
    ganhos = tonumber(Perfil.ler("ganhos")) or 0
    soma_notas = tonumber(Perfil.ler("soma_notas")) or 0
    avaliacoes, ultimas, historico = {}, {}, {}
    for linha in string.gmatch(tostring(Perfil.ler("avaliacoes") or ""), "[^\n]+") do
        local nome, nota, comentario = string.match(linha, "^(.-)|([%d%.]+)|(.*)$")
        if nome ~= nil and #avaliacoes < Perfil.GUARDAR then
            table.insert(avaliacoes, { nome = nome, nota = tonumber(nota) or 5, comentario = comentario })
        end
    end
    for linha in string.gmatch(tostring(Perfil.ler("ultimas") or ""), "[^\n]+") do
        local nome, valor, nota, perfil = string.match(linha, "^(.-)|(%d+)|([%d%.]+)|(.*)$")
        if nome ~= nil and #ultimas < Perfil.GUARDAR then
            table.insert(ultimas, { nome = nome, valor = tonumber(valor), nota = tonumber(nota) or 5, perfil = perfil })
        end
    end
    for linha in string.gmatch(tostring(Perfil.ler("carros") or ""), "[^\n]+") do
        local modelo, n, valor = string.match(linha, "^(.-)|(%d+)|(%d+)$")
        if modelo ~= nil then
            historico[modelo] = { corridas = tonumber(n), ganhos = tonumber(valor) }
        end
    end
    local distancia = tostring(Perfil.ler("pref_distancia") or "todas")
    preferencias.distancia = if DISTANCIAS[distancia] ~= nil then distancia else "todas"
    preferencias.babydriver = Perfil.ler("pref_babydriver") ~= false
    Memoria.carregar()
    Resumo.carregar()
end
Perfil.carregar("jason")

local pagamento = nil -- { valor, tentativas, espera }
local fora_s = 0
local corrida -- criada mais abaixo
local dados_corrida = nil -- passageiro, pontos, preco e nota da corrida atual

local function corrida_ativa()
    return corrida ~= nil and corrida:is_running()
end

-- objetivo = o que fazer agora; canto, direita = numeros do cartao da corrida.
local tela = { objetivo = nil, direita = nil, canto = nil }
local aviso = { texto = "", resta = 0 }

-- Cartao de notificacao. `extra` completa ou troca o titulo, o icone e os numeros.
local function avisar(texto, segundos, extra)
    aviso.texto = texto
    aviso.resta = segundos or 6
    local n = { titulo = "Rydeme DRIVER", linha = texto, segundos = segundos }
    for k, v in pairs(extra or {}) do
        n[k] = v
    end
    Tela.notificar(n)
    vise.log("rydecar: " .. texto)
end

local function limitar(v, menor, maior)
    return math.max(menor, math.min(maior, v))
end

local function numero_valido(v)
    return type(v) == "number" and v == v and math.abs(v) < 1e7
end

-- ============================================================================
-- Funcoes do jogo
-- ============================================================================

local erros_vistos = {}

-- Devolve nil quando a funcao nao existe ou falha, e registra o erro uma vez.
local function chamar(nome, assinatura, ...)
    if not vise.native.available() then
        return nil
    end
    local r = table.pack(pcall(vise.native.call, nome, assinatura, ...))
    if not r[1] then
        if not erros_vistos[nome] then
            erros_vistos[nome] = true
            vise.log("rydecar: falha em " .. nome .. ": " .. tostring(r[2]))
        end
        return nil
    end
    return table.unpack(r, 2, r.n)
end

local function existe(entidade)
    return entidade ~= nil
        and vise.native.handle_valid(entidade)
        and chamar("ENTITY::DOES_ENTITY_EXIST", "h->b", entidade) == true
end

local function morto(entidade)
    return chamar("ENTITY::IS_ENTITY_DEAD", "h->b", entidade) == true
end

-- Quem leva tiro sentado pode ficar caido sem o jogo contar como morto. Tres sinais: morto,
-- sem vida ou agonizando. O ultimo e novo no mod: uma marca em disco o desliga se o jogo cair.
local AGONIA = "PED::IS_PED_DEAD_OR_DYING"
local agonia = { marca = vise.storage.get("agonia"), espera = 0 }
if agonia.marca == "tentando" then
    agonia.marca = "desligada"
    vise.storage.set("agonia", "desligada")
end

local function caiu(ped)
    local vida = chamar("ENTITY::GET_ENTITY_HEALTH", "h->i32", ped)
    local sinal = nil
    if morto(ped) then
        sinal = "morto"
    elseif type(vida) == "number" and vida <= 0 then
        sinal = "sem vida"
    elseif agonia.marca ~= "desligada" and vise.native.resolve(AGONIA) ~= nil then
        if agonia.marca == nil then
            agonia.marca = "tentando"
            agonia.espera = 1.5 -- tempo para a marca chegar ao disco
            vise.storage.set("agonia", "tentando")
        elseif agonia.espera <= 0 then
            local r = chamar(AGONIA, "h,b->b", ped, true)
            if agonia.marca == "tentando" then
                agonia.marca = "ok"
                vise.storage.set("agonia", "ok")
            end
            if r == true then
                sinal = "agonizando"
            end
        end
    end
    if sinal ~= nil and agonia.avisou ~= ped then
        agonia.avisou = ped
        vise.log(string.format("rydecar: passageiro caiu: %s, vida %s", sinal, tostring(vida)))
    end
    return sinal ~= nil
end

local function ocupante(carro, banco)
    local ped = chamar("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", carro, banco)
    if ped ~= nil and vise.native.handle_valid(ped) then
        return ped
    end
    return nil
end

-- Carro que o jogador esta dirigindo, ou nil.
local function carro_dirigido()
    local eu = chamar("PLAYER::PLAYER_PED_ID", "->h")
    if eu == nil or not vise.native.handle_valid(eu) then
        return nil
    end
    local carro = VehicleHelpers.current_vehicle(eu)
    if carro ~= nil and ocupante(carro, -1) == eu then
        return carro
    end
    return nil
end

local function modelo_do(carro)
    local m = chamar("ENTITY::GET_ENTITY_MODEL", "h->u64", carro)
    if m == nil then
        return nil
    end
    return tostring(m)
end

local function carro_permitido(carro)
    return modelo_registrado ~= nil and modelo_do(carro) == modelo_registrado
end

-- Nome, marca e categoria de um modelo; categoria nil = veiculo nao aceito.
local fichas = {}
local function ficha_do(modelo)
    local f = fichas[modelo]
    if f == nil then
        local c = Carros[modelo]
        if c ~= nil then
            f = { nome = c[1], marca = c[2], categoria = CATEGORIAS[c[3]] }
        else
            local classe = chamar("VEHICLE::GET_VEHICLE_CLASS_FROM_NAME", "u64->u32", modelo)
            f = { nome = "Desconhecido", marca = "", categoria = CATEGORIAS[CLASSES[classe]] }
            vise.log(string.format("rydecar: modelo %s fora da lista, classe %s", modelo, tostring(classe)))
        end
        fichas[modelo] = f
    end
    return f
end

local function velocidade(carro)
    local ok, mps = VehicleHelpers.get_speed_mps(carro)
    return if ok then mps else 999
end

local function eh_moto(carro)
    local modelo = modelo_do(carro)
    local categoria = if modelo ~= nil then ficha_do(modelo).categoria else nil
    return categoria ~= nil and categoria.moto == true
end

local GARUPA = 0 -- o unico banco de passageiro da moto

-- Em carro de duas portas o jogo ainda responde "sim" para a porta 2.
local function quatro_portas(carro)
    return not eh_moto(carro)
        and chamar("VEHICLE::_DOES_VEHICLE_HAVE_DOOR", "h,i32->b", carro, 3) == true
        and chamar("VEHICLE::_DOES_VEHICLE_HAVE_DOOR", "h,i32->b", carro, 2) == true
end

-- Bancos livres, na ordem em que o passageiro deve tentar. Atras so se houver porta
-- traseira: em carro de duas portas ele vai na frente.
local function bancos_livres(carro)
    local ordem = if quatro_portas(carro) then { 2, 1 } else {}
    for _, banco in ipairs({ 0, 2, 1 }) do
        if not table.find(ordem, banco) then
            table.insert(ordem, banco)
        end
    end
    if eh_moto(carro) then
        ordem = { GARUPA }
    end
    local livres = {}
    for _, banco in ipairs(ordem) do
        if chamar("VEHICLE::IS_VEHICLE_SEAT_FREE", "h,i32->b", carro, banco) == true then
            table.insert(livres, banco)
        end
    end
    return livres
end

local function posicao(entidade)
    local x, y, z = chamar("ENTITY::GET_ENTITY_COORDS", "h,b->v3", entidade, true)
    if numero_valido(x) and numero_valido(y) and numero_valido(z) then
        return x, y, z
    end
    return nil
end

-- Ponto de rua mais proximo -> x, y, z, direcao em radianos (ou nil).
local function rua_proxima(x, y, z, vias)
    local saida = buffer.create(16)
    local direcao = buffer.create(16)
    local achou =
        chamar("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b", x, y, z, saida, direcao, vias or 0)
    if achou ~= true then
        return nil
    end
    local rx, ry, rz = buffer.readf32(saida, 0), buffer.readf32(saida, 4), buffer.readf32(saida, 8)
    local h = buffer.readf32(direcao, 0)
    if not (numero_valido(rx) and numero_valido(ry) and numero_valido(rz) and numero_valido(h)) then
        return nil
    end
    if rx == 0 and ry == 0 then
        return nil
    end
    return rx, ry, rz, h
end

-- Sorteia um ponto de rua entre `minimo` e `maximo` metros.
local function marcar(ponto)
    blips:cleanup()
    blips:add_coord_blip(ponto.x, ponto.y, ponto.z, {
        color = WorldNav.COLORS.YELLOW,
        scale = 1.1,
        gps_slot = CONFIG.GPS_SLOT,
        gps_color = WorldNav.COLORS.OBJECTIVE,
    })
end

-- Limite de velocidade da via, em milhas por hora. A maioria das rodovias do jogo nao tem
-- marca nenhuma: so o limite (50 a 70) separa elas das ruas comuns (15 a 40).
-- Olha tambem as vias vizinhas no mesmo nivel, para nao parar na beira de uma rodovia.
local function limite_da_via(x, y, z)
    local maior = nil
    for i = 1, 4 do
        local onde = buffer.create(16)
        local id = chamar("PATH::GET_NTH_CLOSEST_VEHICLE_NODE_ID_WITH_HEADING", "v3,i32,buf,buf,i32->i32",
            x, y, z, i, onde, buffer.create(16), 0)
        if type(id) == "number" and id ~= 0 then
            local perto = WorldNav.dist2d(x, y, buffer.readf32(onde, 0), buffer.readf32(onde, 4)) < 30
                and math.abs(buffer.readf32(onde, 8) - z) < 5
            local mph = if i == 1 or perto then chamar("PATH::_GET_ROAD_NODE_SPEED_LIMIT", "i32,b->f32", id, true) else nil
            if type(mph) == "number" and mph > 0 then
                maior = math.max(maior or 0, mph)
            end
        end
    end
    return maior
end

-- Tunel (16), via expressa (64), cruzamento (128), fora de rua (1) e rodovia nao servem para parar.
local function rua_ruim(x, y, z)
    if (limite_da_via(x, y, z) or 0) > CONFIG.LIMITE_VIA then
        return true
    end
    local densidade, tipo = buffer.create(8), buffer.create(8)
    if chamar("PATH::GET_VEHICLE_NODE_PROPERTIES", "v3,buf,buf->b", x, y, z, densidade, tipo) ~= true then
        return false
    end
    return bit32.btest(buffer.readu32(tipo, 0), 1 + 16 + 64 + 128)
end

-- Beira da rua mais proxima do meio da pista.
local function achar_beira(p)
    local saida = buffer.create(16)
    if chamar("PATH::GET_POSITION_BY_SIDE_OF_ROAD", "v3,i32,buf->b", p.x, p.y, p.z, 0, saida) == true then
        local x, y, z = buffer.readf32(saida, 0), buffer.readf32(saida, 4), buffer.readf32(saida, 8)
        if numero_valido(x) and numero_valido(y) and numero_valido(z) then
            local d = WorldNav.dist2d(p.x, p.y, x, y)
            if d > 1.5 and d < 25 and math.abs(z - p.z) < 6 then
                return x, y, z
            end
        end
    end
    -- Reserva: anda para os lados ate sair do asfalto.
    if chamar("PATH::IS_POINT_ON_ROAD", "v3->b", p.x, p.y, p.z) ~= true then
        return nil
    end
    for r = 3, 16 do
        for _, lado in ipairs({ 1, -1 }) do
            local x, y, z = WorldNav.offset_from_heading(p.x, p.y, p.z, p.h, 0, r * lado, 0)
            if chamar("PATH::IS_POINT_ON_ROAD", "v3->b", x, y, z) == false then
                return WorldNav.offset_from_heading(p.x, p.y, p.z, p.h, 0, (r - 1) * lado, 0)
            end
        end
    end
    return nil
end

-- Leva o ponto do meio da pista para o acostamento e guarda onde fica a calcada.
local function encostar(p)
    local x, y, z = achar_beira(p)
    if x == nil then
        return false
    end
    local d = math.max(0.1, WorldNav.dist2d(p.x, p.y, x, y))
    p.calcada_x, p.calcada_y = x + (x - p.x) / d * 1.5, y + (y - p.y) / d * 1.5
    p.x, p.y, p.z = x, y, z
    p.encostado = true
    return true
end

-- De longe o jogo pode nao ter a rua carregada: tenta de novo ao chegar perto.
local function encostar_perto(p, dist)
    p.tentativas = p.tentativas or 0
    if p.encostado or p.tentativas >= 2 or dist > (if p.tentativas == 0 then 130 else 80) then
        return
    end
    p.tentativas += 1
    if encostar(p) then
        marcar(p)
    end
    vise.log("rydecar: ponto levado para a beira da rua: " .. tostring(p.encostado == true))
end

-- Sem rua boa devolve nil: melhor esperar outra corrida do que parar numa rodovia.
local function sortear_ponto(x, y, z, minimo, maximo)
    local reserva = nil
    for _ = 1, 30 do
        local angulo = math.random() * math.pi * 2
        local dist = minimo + math.random() * (maximo - minimo)
        local rx, ry, rz, h = rua_proxima(x + math.cos(angulo) * dist, y + math.sin(angulo) * dist, z)
        if rx ~= nil then
            local real = WorldNav.dist2d(x, y, rx, ry)
            if real >= minimo * 0.8 and real <= maximo * 1.2 then
                local p = { x = rx, y = ry, z = rz, h = h }
                if not rua_ruim(rx, ry, rz) then
                    if encostar(p) then
                        return p
                    end
                    reserva = reserva or p
                end
            end
        end
    end
    return reserva
end

-- Rua boa para parar em frente a um lugar do mapa, da mais perto para a mais longe.
local function rua_do_lugar(l)
    local x, y, z = l[3], l[4], l[5]
    for _, raio in ipairs({ 0, 20, 40 }) do
        for i = 1, if raio == 0 then 1 else 8 do
            local a = i * math.pi / 4
            local rx, ry, rz, h = rua_proxima(x + math.cos(a) * raio, y + math.sin(a) * raio, z)
            if
                rx ~= nil
                and WorldNav.dist2d(x, y, rx, ry) < 75
                and (z == 0 or math.abs(rz - z) < 12)
                and not rua_ruim(rx, ry, rz)
            then
                local p = { x = rx, y = ry, z = rz, h = h, lugar = l[1] }
                encostar(p)
                return p
            end
        end
    end
    return nil
end

-- Cidades das viagens longas: { nome, x, y, raio }.
local CIDADES = {
    { "Vice City", -300, 400, 2800 },
    { "Hamlet", -2570, -3400, 900 },
    { "Key Lento", -2685, -6152, 900 },
    { "Watson Bay", -5055, -3273, 900 },
    { "Port Gellhorn", -6350, 3500, 1000 },
    { "Ambrosia", -2761, 4373, 800 },
    { "West Kalaga", -2794, 6755, 1000 },
    { "Capri", -6850, 230, 700 },
}

-- De longe o jogo pode nao ter a rua carregada. O destino comeca na porta do lugar e
-- vai para a rua quando voce chega perto.
local function acertar_rua(p, dist)
    local l = p.provisorio
    if l == nil or dist > p.tentar_em then
        return
    end
    local r = rua_do_lugar(l)
    if r == nil and dist < 160 then
        local x, y, z, h = rua_proxima(l[3], l[4], l[5])
        if x ~= nil and WorldNav.dist2d(l[3], l[4], x, y) < 150 then
            r = { x = x, y = y, z = z, h = h }
        end
    end
    if r ~= nil then
        for k, v in pairs(r) do
            p[k] = v
        end
        p.provisorio, p.raio = nil, nil
        marcar(p)
        vise.log("rydecar: rua do destino acertada na chegada")
    else
        p.tentar_em = math.max(dist - 60, if dist >= 160 then 150 else 40)
        if dist < 60 then
            p.provisorio, p.raio = nil, 60 -- sem rua nenhuma: vale parar por perto
            vise.log("rydecar: destino sem rua, vale parar por perto")
        end
    end
end

-- Esconderijo: tambem aceita beco, patio e estacionamento, e o carro para na porta.
local function rua_do_esconderijo(l)
    local x, y, z = l[3], l[4], l[5]
    local melhor, melhor_dist = nil, 50
    for _, vias in ipairs({ 1, 0 }) do
        local rx, ry, rz, h = rua_proxima(x, y, z, vias)
        if rx ~= nil and math.abs(rz - z) < 8 and (limite_da_via(rx, ry, rz) or 0) <= CONFIG.LIMITE_VIA then
            local dist = WorldNav.dist2d(x, y, rx, ry)
            if dist < melhor_dist then
                melhor, melhor_dist = { x = rx, y = ry, z = rz, h = h, lugar = l[1], porta = { x = x, y = y, z = z } }, dist
            end
        end
    end
    if melhor ~= nil and melhor_dist > 12 then
        encostar(melhor)
    end
    return melhor
end

-- De preferencia na distancia escolhida no app; senao, o mais perto que nao seja do lado do assalto.
local function sortear_esconderijo(x, y, faixa)
    local bons, outros = {}, {}
    for _, l in ipairs(Lugares) do
        if l[2] == "esconderijo" then
            local dist = WorldNav.dist2d(x, y, l[3], l[4])
            if dist >= faixa.minimo * 0.8 and dist <= faixa.maximo * 1.2 then
                table.insert(bons, math.random(#bons + 1), { l = l, dist = dist })
            elseif dist > 400 and dist < CONFIG.ESCONDERIJO_MAX then
                table.insert(outros, { l = l, dist = dist })
            end
        end
    end
    table.sort(outros, function(a, b)
        return a.dist < b.dist
    end)
    table.move(outros, 1, 6, #bons + 1, bons)
    for i = 1, math.min(#bons, 12) do
        local p = rua_do_esconderijo(bons[i].l)
        if p ~= nil then
            return p
        end
    end
    return nil
end

-- Um dos quatro lugares mais proximos do tipo pedido, sem repetir o ultimo.
local ultimo_lugar = nil
local function sortear_lugar(tipo, x, y, maximo)
    local perto = {}
    for _, l in ipairs(Lugares) do
        local dist = WorldNav.dist2d(x, y, l[3], l[4])
        if l[2] == tipo and l ~= ultimo_lugar and dist > 60 and dist < maximo then
            table.insert(perto, { l = l, dist = dist })
        end
    end
    table.sort(perto, function(a, b)
        return a.dist < b.dist
    end)
    while #perto > 0 do
        local escolha = table.remove(perto, math.random(math.min(4, #perto)))
        local p = rua_do_lugar(escolha.l)
        if p ~= nil then
            ultimo_lugar = escolha.l
            return p
        end
        if #perto > 4 then
            table.remove(perto) -- os mais distantes nao valem a procura
        end
    end
    return nil
end

-- Estabelecimentos onde o passageiro pode descer: icone e o que ele diz no caminho.
local PASSEIOS = {
    comer = { icone = "utensils", frase = "Estou morrendo de fome, vamos lá!" },
    compras = { icone = "shopping-bag", frase = "Hoje é dia de gastar!" },
    beleza = { icone = "scissors", frase = "Tenho horário marcado." },
    treino = { icone = "dumbbell", frase = "Dia de treino, bora!" },
    hotel = { icone = "bed-double", frase = "Só quero chegar e descansar." },
    lazer = { icone = "ticket", frase = "Hoje eu mereço me divertir!" },
    aeroporto = { icone = "plane", frase = "Meu voo sai daqui a pouco." },
}
local ultimos_passeios = {}

local function sortear_passeio(x, y, faixa)
    local por_tipo, tipos = {}, {}
    for _, l in ipairs(Lugares) do
        if PASSEIOS[l[2]] ~= nil and not table.find(ultimos_passeios, l[1]) then
            local dist = WorldNav.dist2d(x, y, l[3], l[4])
            if dist >= faixa.minimo and dist <= faixa.maximo then
                if por_tipo[l[2]] == nil then
                    por_tipo[l[2]] = {}
                    table.insert(tipos, l[2])
                end
                table.insert(por_tipo[l[2]], l)
            end
        end
    end
    -- Sorteia o tipo antes do lugar: ha dez vezes mais lanchonetes do que hoteis.
    for _ = 1, if #tipos > 0 then 4 else 0 do
        local tipo = tipos[math.random(#tipos)]
        local l = por_tipo[tipo][math.random(#por_tipo[tipo])]
        local p = rua_do_lugar(l)
        if p ~= nil then
            p.passeio = PASSEIOS[tipo]
            p.aeroporto = tipo == "aeroporto"
            if l[5] ~= 0 then
                p.porta = { x = l[3], y = l[4], z = l[5] }
            end
            table.insert(ultimos_passeios, l[1])
            if #ultimos_passeios > 6 then
                table.remove(ultimos_passeios, 1)
            end
            return p
        end
    end
    return nil
end

-- Um estabelecimento de outra cidade.
local ofertas_sem_cidade = CONFIG.CIDADE_INTERVALO
local function sortear_cidade(x, y)
    local por_cidade, nomes = {}, {}
    for _, c in ipairs(CIDADES) do
        if WorldNav.dist2d(x, y, c[2], c[3]) > c[4] then
            for _, l in ipairs(Lugares) do
                local dist = WorldNav.dist2d(x, y, l[3], l[4])
                if
                    PASSEIOS[l[2]] ~= nil
                    and not table.find(ultimos_passeios, l[1])
                    and dist >= CONFIG.CIDADE_MIN
                    and dist <= CONFIG.CIDADE_MAX
                    and WorldNav.dist2d(l[3], l[4], c[2], c[3]) <= c[4]
                then
                    if por_cidade[c[1]] == nil then
                        por_cidade[c[1]] = {}
                        table.insert(nomes, c[1])
                    end
                    table.insert(por_cidade[c[1]], l)
                end
            end
        end
    end
    if #nomes == 0 then
        return nil
    end
    local cidade = nomes[math.random(#nomes)]
    local l = por_cidade[cidade][math.random(#por_cidade[cidade])]
    local p = rua_do_lugar(l)
        or { x = l[3], y = l[4], z = l[5], h = 0, lugar = l[1], provisorio = l, tentar_em = 500 }
    p.cidade = cidade
    p.passeio = PASSEIOS[l[2]]
    p.aeroporto = l[2] == "aeroporto"
    p.porta = { x = l[3], y = l[4], z = l[5] }
    table.insert(ultimos_passeios, l[1])
    if #ultimos_passeios > 6 then
        table.remove(ultimos_passeios, 1)
    end
    return p
end

-- ============================================================================
-- Reserva: linha de objetivo do jogo, usada se o jogo nao aceitar as nossas imagens
-- ============================================================================

local objetivo = { id = 0, texto = nil, espera = 0 }

local function apagar_objetivo()
    if objetivo.id ~= 0 then
        chamar("VISE::_CLEAR_OBJECTIVE", "u32->b", objetivo.id)
    end
    objetivo.id = 0
    objetivo.texto = nil
end

-- So escreve quando o texto muda, para nao encher o registro de objetivos.
local function atualizar_objetivo(dt)
    objetivo.espera = math.max(0, objetivo.espera - dt)
    local texto = nil
    if Tela.pronta() then
        texto = nil -- os cartoes do Rydeme DRIVER ja mostram tudo
    elseif aviso.resta > 0 then
        texto = Idioma.t(aviso.texto)
    elseif corrida_ativa() then
        texto = Idioma.t(tela.objetivo or "")
    end
    if texto == objetivo.texto then
        return
    end
    if texto == nil then
        apagar_objetivo()
        return
    end
    if objetivo.espera > 0 or vise.native.resolve("VISE::_SHOW_OBJECTIVE") == nil then
        return
    end
    local letras = buffer.create(#texto + 1)
    buffer.writestring(letras, 0, texto)
    local id = chamar("VISE::_SHOW_OBJECTIVE", "buf,i32->u32", letras, 0)
    if type(id) == "number" and id ~= 0 then
        objetivo.id = id
        objetivo.texto = texto
    else
        objetivo.espera = 1 -- a linha esta com o jogo: tenta de novo depois
    end
end

-- ============================================================================
-- Pagamento: banco do jogo primeiro, carteira se ele nao aceitar
-- ============================================================================

local function pagar_na_carteira(valor)
    if vise.native.resolve("VISE::_ADD_CASH") == nil then
        return false
    end
    local saldo = chamar("VISE::_ADD_CASH", "u32,i64->i64", CARTEIRA, valor)
    return type(saldo) == "number" and saldo >= 0
end

local function tentar_pagar(valor)
    if vise.native.resolve("VISE::_BANK_CREDIT") ~= nil then
        local creditado = chamar("VISE::_BANK_CREDIT", "i64->i64", valor)
        if type(creditado) == "number" and creditado > 0 then
            return true
        end
        if creditado == -1 then
            return false -- banco ocupado: tenta de novo depois
        end
    end
    return pagar_na_carteira(valor)
end

local function processar_pagamento(dt)
    if pagamento == nil then
        return
    end
    pagamento.espera -= dt
    if pagamento.espera > 0 then
        return
    end
    if tentar_pagar(pagamento.valor) then
        vise.log("rydecar: pagamento de $" .. pagamento.valor .. " recebido")
        pagamento = nil
        return
    end
    pagamento.tentativas += 1
    pagamento.espera = 1
    if pagamento.tentativas >= 20 then
        avisar("O pagamento falhou", 8, { icone = "triangle-alert", direita = "$" .. pagamento.valor })
        pagamento = nil
    end
end

-- ============================================================================
-- Regras da corrida
-- ============================================================================

-- Quanto o preco sobe agora, e por que: chuva, hora do dia e aeroporto.
local function tarifa_agora(aeroporto)
    local extra, motivos = 0, {}
    local function somar(quanto, motivo)
        extra += quanto
        table.insert(motivos, Idioma.t(motivo))
    end
    local chuva = chamar("MISC::GET_RAIN_LEVEL", "->f32")
    if numero_valido(chuva) and chuva > 0.1 then
        if chuva > 0.6 then
            somar(CONFIG.EXTRA_TEMPORAL, "temporal")
        else
            somar(CONFIG.EXTRA_CHUVA, "chuva")
        end
    end
    local hora = chamar("CLOCK::GET_CLOCK_HOURS", "->i32")
    if type(hora) == "number" then
        if hora >= 22 or hora < 5 then
            somar(CONFIG.EXTRA_NOITE, "noite")
        elseif (hora >= 7 and hora < 9) or (hora >= 17 and hora < 19) then
            somar(CONFIG.EXTRA_PICO, "pico")
        end
    end
    if aeroporto then
        somar(CONFIG.EXTRA_AEROPORTO, "aeroporto")
    end
    if extra == 0 then
        return 1, nil
    end
    local vezes = string.gsub(string.format("%.2f", 1 + extra), "0$", "")
    return 1 + extra, vezes .. "x " .. table.concat(motivos, ", ", 1, math.min(2, #motivos))
end

local function calcular_preco(metros, busca_m, categoria, perfil)
    local normal = CONFIG.TARIFA_BASE + metros * CONFIG.FATOR_RUA / 1000 * CONFIG.PRECO_POR_KM
    local ida = busca_m * CONFIG.FATOR_RUA / 1000 * CONFIG.BUSCA_POR_KM
    return normal * categoria.tarifa * perfil.preco + ida
end

-- Cerca de 45 km/h de media, com folga.
local function tempo_esperado(metros)
    return 40 + metros * CONFIG.FATOR_RUA / 12.5
end

-- Passageiro com nota baixa costuma nao deixar gorjeta.
local function calcular_gorjeta(preco, nota, nota_passageiro, perfil, atrasou)
    if perfil.assalto or (perfil.so_no_prazo and atrasou) then
        return 0
    elseif nota_passageiro < 4.2 and not perfil.assalto and math.random() < 0.6 then
        return 0
    elseif nota >= 4.8 then
        return math.floor(preco * perfil.gorjeta + 0.5)
    elseif nota >= 4 then
        return math.floor(preco * 0.1 + 0.5)
    end
    return 0
end

-- Comentarios das avaliacoes. Os perfis com jeito proprio de falar tem os deles em PERFIS.
local COMENTARIOS = {
    otimo = {
        "Viagem perfeita, recomendo!", "Motorista muito gentil.", "Mandou bem demais, parça!",
        "Brabo no volante, sem caô.", "Que nave! Voltaria fácil.", "Suave na nave, nota mil.",
    },
    bom = {
        "Chegamos bem, obrigado.", "Foi tudo certo.", "De boa, sem estresse.", "Deu bom, valeu!",
        "Firmeza, cheguei inteiro.",
    },
    batida = {
        "Fiquei com medo no caminho.", "Bate mais que baterista.", "Mano, o poste tava parado!",
        "Quase fui de arrasta pra cima.",
    },
    policia = { "Dirige rápido demais.", "Deu ruim, veio até a polícia.", "Chamou os cana no meu rolê!" },
    demora = { "Demorou bastante.", "A pé eu chegava antes, hein.", "Maior rolê pra chegar, credo." },
    pessimo = { "Nunca mais peço com você.", "Comprou a carta, só pode.", "Tá maluco? Que barbeiro!" },
    fuga = {
        "Dirige igual o mano do Drive!", "Que fuga! Você é um piloto.", "Melhor motorista de fuga!",
        "Sumiu dos cana na maciota.", "Esse é cria, despistou geral!",
    },
    fuga_batida = { "Amassou tudo, mas fugimos.", "Quase rodamos, vacilão!" },
    fuga_demora = { "Demorou, mas escapamos.", "Suei frio, mas deu bom." },
}

local function comentarios_para(r)
    local p = r.perfil
    if p.assalto then
        if r.atrasou then
            return COMENTARIOS.fuga_demora
        end
        return if r.batidas > 0 and r.nota < 4.8 then COMENTARIOS.fuga_batida else COMENTARIOS.fuga
    elseif r.atrasou and p.tarde ~= nil then
        return p.tarde
    elseif r.excessos > 0 and r.nota < 4.8 and p.corrido ~= nil then
        return p.corrido
    elseif r.nota >= 4.8 then
        return p.bom or COMENTARIOS.otimo
    elseif r.nota >= 4 then
        return COMENTARIOS.bom
    elseif r.nota < 2.5 then
        return COMENTARIOS.pessimo
    elseif r.batidas > 0 then
        return COMENTARIOS.batida
    elseif r.policia then
        return COMENTARIOS.policia
    end
    return COMENTARIOS.demora
end

-- Sorteia sem repetir os que ainda aparecem no app, enquanto houver outro.
local function comentar(r)
    local todos, novos = comentarios_para(r), {}
    for _, texto in ipairs(todos) do
        local visto = false
        for i, a in ipairs(avaliacoes) do
            visto = visto or i <= 4 and a.comentario == texto
        end
        if not visto then
            table.insert(novos, texto)
        end
    end
    local lista = if #novos > 0 then novos else todos
    return lista[math.random(#lista)]
end

local function guardar_corrida(r)
    local perfil = "comum"
    for chave, p in pairs(PERFIS) do
        if p == r.perfil then
            perfil = chave
        end
    end
    table.insert(ultimas, 1, { nome = r.nome, valor = r.total, nota = if r.sem_avaliacao then 0 else r.nota, perfil = perfil })
    ultimas[Perfil.GUARDAR + 1] = nil
    local linhas = {}
    for _, u in ipairs(ultimas) do
        table.insert(linhas, string.format("%s|%d|%.1f|%s", u.nome, u.valor, u.nota, u.perfil))
    end
    Perfil.gravar("ultimas", table.concat(linhas, "\n"))
end

local function guardar_avaliacao(r)
    table.insert(avaliacoes, 1, { nome = r.nome, nota = r.nota, comentario = r.comentario })
    avaliacoes[Perfil.GUARDAR + 1] = nil
    local linhas = {}
    for _, a in ipairs(avaliacoes) do
        table.insert(linhas, string.format("%s|%.1f|%s", a.nome, a.nota, a.comentario))
    end
    Perfil.gravar("avaliacoes", table.concat(linhas, "\n"))
end

local function media_notas()
    return if corridas > 0 then soma_notas / corridas else 5
end

-- Nivel do motorista: sobe com as corridas e aumenta o preco de todas elas.
local NIVEIS = {
    { nome = "Bronze", corridas = 0, bonus = 0 },
    { nome = "Prata", corridas = 10, bonus = 0.05 },
    { nome = "Ouro", corridas = 30, bonus = 0.1 },
    { nome = "Diamante", corridas = 75, bonus = 0.15 },
}
local META = { corridas = 5, premio = 100 }

-- Devolve o nivel atual e o proximo (nil no ultimo).
local function nivel_atual()
    local i = 1
    while NIVEIS[i + 1] ~= nil and corridas >= NIVEIS[i + 1].corridas do
        i += 1
    end
    return NIVEIS[i], NIVEIS[i + 1]
end

local function vip_liberado(categoria)
    return categoria.vip > 0 and media_notas() >= CONFIG.NOTA_VIP
end

local function testando_assalto()
    return CONFIG.TESTE_ASSALTO ~= "" and vise.storage.get("teste_assalto") ~= CONFIG.TESTE_ASSALTO
end

local function sortear_perfil(carro, categoria)
    if testando_assalto() then
        return PERFIS.loja
    end
    if
        vip_liberado(categoria)
        and math.random() < categoria.vip
        and VehicleHelpers.get_health(carro).body >= CONFIG.LATARIA_VIP
    then
        return PERFIS.vip
    end
    local sorte = math.random()
    if sorte < 0.24 then
        if not preferencias.babydriver then
            return PERFIS.comum
        end
        -- Banco so para quem ja saiu do nivel Bronze.
        return if corridas >= NIVEIS[2].corridas and math.random() < 0.4 then PERFIS.banco else PERFIS.loja
    end
    return if sorte < 0.46 then PERFIS.atrasado elseif sorte < 0.7 then PERFIS.tranquilo else PERFIS.comum
end

-- A maioria tem nota alta; um em cada cinco e um passageiro dificil.
local function novo_passageiro(perfil)
    -- Quem ja andou com voce pode voltar. Assaltante nao: esse e sempre um estranho.
    local conhecido = if perfil.assalto then nil else Memoria.sortear(ultimos_nomes)
    if conhecido ~= nil then
        table.insert(ultimos_nomes, conhecido.nome)
        if #ultimos_nomes > 30 then
            table.remove(ultimos_nomes, 1)
        end
        return { nome = conhecido.nome, nota = conhecido.nota, perfil = perfil, conhecido = conhecido }
    end
    local nomes = {}
    for _, nome in ipairs(NOMES) do
        if not evitar[nome] and not table.find(ultimos_nomes, nome) and not Memoria.conhece(nome) then
            table.insert(nomes, nome)
        end
    end
    if #nomes == 0 then
        nomes = NOMES
    end
    local nota = if perfil == PERFIS.vip
        then 4.7 + math.random() * 0.3
        elseif perfil.assalto then 2.6 + math.random() * 1.2
        elseif math.random() < 0.2 then 3.4 + math.random() * 0.8 else 4.3 + math.random() * 0.7
    local nome = nomes[math.random(#nomes)]
    table.insert(ultimos_nomes, nome)
    if #ultimos_nomes > 30 then
        table.remove(ultimos_nomes, 1)
    end
    return { nome = nome, nota = math.floor(nota * 10 + 0.5) / 10, perfil = perfil }
end

local function somar_ao_carro(modelo, valor)
    local h = historico[modelo] or { corridas = 0, ganhos = 0 }
    h.corridas += 1
    h.ganhos += valor
    historico[modelo] = h
    local linhas = {}
    for m, v in pairs(historico) do
        table.insert(linhas, string.format("%s|%d|%d", m, v.corridas, v.ganhos))
    end
    Perfil.gravar("carros", table.concat(linhas, "\n"))
end

local function agendar_oferta(segundos)
    proxima_oferta = segundos or (CONFIG.ESPERA_OFERTA + math.random() * 6)
end

local function encerrar(motivo)
    fora_s = 0
    agendar_oferta()
    avisar(motivo, 7, { titulo = "Corrida encerrada", so_no_app = motivo == "Corrida recusada" })
end

corrida = MissionFlow.new("rydecar", {
    on_complete = function(r)
        fora_s = 0
        local nivel_antes = nivel_atual()
        if r.sem_avaliacao then
            r.nota = media_notas() -- a sua media nao muda
        end
        corridas += 1
        local premio = if corridas % META.corridas == 0 then META.premio else 0
        ganhos += r.total + premio
        sessao.corridas += 1
        sessao.ganhos += r.total + premio
        soma_notas += r.nota
        Perfil.gravar("corridas", corridas)
        Perfil.gravar("ganhos", ganhos)
        Perfil.gravar("soma_notas", soma_notas)
        somar_ao_carro(r.modelo, r.total)
        pagamento = { valor = r.total + premio, tentativas = 0, espera = 0 }
        agendar_oferta()
        guardar_corrida(r)
        if r.sem_avaliacao then
            r.comentario = "O passageiro não sobreviveu"
        else
            r.comentario = comentar(r)
            guardar_avaliacao(r)
            para_avaliar = r.nome
        end
        Resumo.guardar(r)
        tela_app = "resumo" -- com o app aberto, ele ja aparece
        local virou_fiel = false
        if r.sem_avaliacao then
            Memoria.esquecer(r.nome)
        elseif not r.perfil.assalto then
            virou_fiel = Memoria.lembrar(r, r.nota_dele)
        end
        Tela.som()
        avisar(r.comentario, 7, {
            titulo = "Corrida concluída",
            resumo = "Corrida concluída",
            icone = "circle-check",
            direita = "$" .. r.total,
            canto = if r.sem_avaliacao then "Sem avaliação" else Idioma.t("Nota %.1f", r.nota),
            detalhe = if r.gorjeta > 0 then "Com gorjeta" else "Sem gorjeta",
            detalhe_direita = r.nome,
        })
        if premio > 0 then
            avisar(Idioma.t("Prêmio por %d corridas", META.corridas), 6,
                { titulo = "Meta batida", resumo = "Meta batida", icone = "target", direita = "$" .. premio })
        end
        if virou_fiel then
            avisar("Paga 10% mais e chama sempre", 6,
                { titulo = "Novo cliente fiel", resumo = "Novo cliente fiel", icone = "badge-check", direita = r.nome })
            vise.log("rydecar: novo cliente fiel: " .. r.nome)
        end
        local nivel = nivel_atual()
        if nivel ~= nivel_antes then
            avisar(Idioma.t("Corridas pagam %d%% a mais", nivel.bonus * 100 + 0.5), 6,
                { titulo = Idioma.t("Nível %s", Idioma.t(nivel.nome)), resumo = Idioma.t("Nível %s", Idioma.t(nivel.nome)), icone = "trophy" })
        end
        vise.log(string.format("rydecar: %s (%s) pagou $%d (gorjeta $%d), nota %.1f", r.nome, r.perfil.nome or "comum", r.total, r.gorjeta, r.nota))
    end,
    on_fail = encerrar,
    on_abort = encerrar,
})

-- Marca o destino no mapa e desenha a rota, trocando a anterior.

local function nivel_procurado()
    local eu = chamar("PLAYER::PLAYER_PED_ID", "->h")
    local nivel = eu ~= nil and chamar("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", eu) or 0
    return if type(nivel) == "number" then nivel else 0
end

local function despistar()
    local eu = chamar("PLAYER::PLAYER_PED_ID", "->h")
    if eu ~= nil then
        chamar("PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", eu)
    end
end

-- Enquanto alguem entra, ninguem consegue puxar o motorista para fora. Depois volta como era.
local FICA_NO_CARRO = 215

local function segurar_motorista(d, segura)
    local eu = chamar("PLAYER::PLAYER_PED_ID", "->h")
    if segura and d.motorista == nil then
        d.motorista = { ped = eu, antes = chamar("PED::GET_PED_CONFIG_FLAG", "h,i32->b", eu, FICA_NO_CARRO) == true }
        chamar("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", eu, FICA_NO_CARRO, true)
    elseif not segura and d.motorista ~= nil then
        if existe(d.motorista.ped) then
            chamar("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", d.motorista.ped, FICA_NO_CARRO, d.motorista.antes)
        end
        d.motorista = nil
    end
end

-- So os assaltantes nao morrem, e so durante a corrida. O motorista e os outros passageiros
-- tem a vida normal.
local function proteger(ped, sim)
    chamar("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", ped, sim)
end

local function limpar_corrida(ctx)
    segurar_motorista(ctx.data, false)
    blips:cleanup()
    -- As estrelas que a corrida criou acabam junto com ela.
    if ctx.data.fuga_nossa and (ctx.data.fuga == "pedida" or ctx.data.fuga == "ativa") then
        despistar()
    end
    ctx.data.fuga = nil
    if ctx.data.preparados ~= nil then
        Fuga.dispensar(ctx.data.preparados)
        ctx.data.preparados = nil
    end
    Viatura.soltar()
    for _, pessoa in ipairs({ ctx.data, ctx.data.parceiro }) do
        if pessoa.pedido ~= nil then
            chamar("VISE::_CREATE_RELEASE", "u32->", pessoa.pedido)
            pessoa.pedido = nil
        end
        if pessoa.kit ~= nil then
            Fuga.soltar(pessoa.kit)
            pessoa.kit = nil
        end
        local ped = pessoa.ped
        if existe(ped) then
            if chamar("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false) == true then
                chamar("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", ped, 0, 0)
            end
            chamar("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, false)
            if ctx.data.passageiro.perfil.assalto then
                proteger(ped, false)
            end
        end
    end
    elenco:cleanup("release") -- o passageiro volta a ser um pedestre comum
end

-- ============================================================================
-- Passageiro: criado com a aparencia de alguem da rua, ou um pedestre de verdade
-- ============================================================================

-- Pessoas olhadas por quadro. Olhar todas de uma vez trava o jogo por 0,1 s.
local PESSOAS_POR_QUADRO = 6

local function serve(ped)
    if
        morto(ped)
        or chamar("PED::IS_PED_HUMAN", "h->b", ped) == false
        or chamar("PED::_IS_PED_A_COP", "h->b", ped) == true
        or chamar("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", ped) == true
    then
        return nil
    end
    local modelo = modelo_do(ped)
    if modelo == nil or NAO_SERVE[modelo] then
        return nil
    end
    return modelo
end

local function comecar_procura(ponto)
    return {
        ponto = ponto,
        i = 0,
        total = Perto.lista(),
        eu = chamar("PLAYER::PLAYER_PED_ID", "->h"),
        perto = {},
        modelo = nil,
    }
end

local function olhar(p, ped)
    if ped == nil or ped == p.eu or not existe(ped) then
        return
    end
    local x, y, z = posicao(ped)
    if x == nil then
        return
    end
    local dist = WorldNav.dist2d(x, y, p.ponto.x, p.ponto.y)
    local perto = dist <= CONFIG.RAIO_PEDESTRE and math.abs(z - p.ponto.z) < 6
    if not (perto or p.modelo == nil) then
        return
    end
    local modelo = serve(ped)
    if modelo == nil then
        return
    end
    if p.modelo == nil and chamar("STREAMING::HAS_MODEL_LOADED", "u64->b", modelo) == true then
        p.modelo = modelo
    end
    if perto then
        table.insert(p.perto, { ped = ped, dist = dist })
    end
end

-- Devolve true quando terminou de olhar todo mundo.
local function continuar_procura(p)
    for _ = 1, PESSOAS_POR_QUADRO do
        if p.i >= p.total then
            table.sort(p.perto, function(a, b)
                return a.dist < b.dist
            end)
            return true
        end
        local ped = chamar("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", 0, p.i)
        p.i += 1
        olhar(p, ped)
    end
    return false
end

local function adotar(d, ped)
    chamar("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", ped, true, true)
    chamar("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, true)
    if d.passageiro.perfil.assalto then
        proteger(ped, true)
    end
    elenco:track(ped, "passageiro")
    d.ped = ped
end

local function pedir_criacao(d, modelo, ao_lado)
    -- Calcada: alguns metros a direita da faixa.
    local x, y, z = WorldNav.offset_from_heading(d.busca.x, d.busca.y, d.busca.z, d.busca.h, 0, 5.5, 0)
    if d.busca.encostado then
        x, y = d.busca.calcada_x, d.busca.calcada_y
    end
    if ao_lado then
        x, y = WorldNav.offset_from_heading(x, y, z, d.busca.h, ao_lado, 0, 0)
    end
    z = WorldNav.resolve_ground_z(x, y, z, z)
    local virado = WorldNav.heading_between(x, y, d.busca.x, d.busca.y)
    local pedido = chamar("VISE::_CREATE_PED_TRACKED", "u64,v3,f32->u32", modelo, x, y, z, virado)
    if type(pedido) == "number" and pedido ~= 0 then
        d.pedido = pedido
        d.pedido_s = 0
    else
        vise.log("rydecar: o jogo recusou criar o passageiro")
    end
end

local function acompanhar_criacao(d, dt)
    d.pedido_s += dt
    local estado, ped = chamar("VISE::_CREATE_RESULT", "u32->i32,h", d.pedido)
    if estado == 1 and d.pedido_s < 6 then
        return
    end
    chamar("VISE::_CREATE_RELEASE", "u32->", d.pedido)
    d.pedido = nil
    if estado == 2 and existe(ped) then
        chamar("ENTITY::SET_ENTITY_VISIBLE", "h,b->", ped, true)
        chamar("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", ped, 255, false)
        chamar("ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY", "h,b->b", ped, false)
        adotar(d, ped)
        vise.log("rydecar: passageiro criado")
    else
        vise.log("rydecar: passageiro nao criado, estado " .. tostring(estado))
    end
end

local function chamar_pedestre(d, perto)
    for _, p in ipairs(perto) do
        if
            existe(p.ped)
            and serve(p.ped) ~= nil
            and chamar("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p.ped, false, false, false) == false
        then
            adotar(d, p.ped)
            NpcDirector.clear_tasks(p.ped)
            vise.log(string.format("rydecar: pedestre chamado a %d m do ponto", p.dist))
            return
        end
    end
end

-- Um assaltante pronto do jogo, sorteado; na segunda tentativa, o que sempre funcionou.
local function chamar_assaltante(d, ao_lado)
    d.prontos = (d.prontos or 0) + 1
    local nome, modelo = Fuga.sortear_modelo(d.passageiro.perfil == PERFIS.banco, d.prontos > 1)
    if d.sorteado ~= nil and d.prontos == 1 then
        nome, modelo = d.sorteado[1], d.sorteado[2]
    end
    vise.log("rydecar: chamando assaltante " .. nome)
    pedir_criacao(d, modelo, ao_lado)
end

-- Um pouco por quadro: procura gente, tenta criar uma vez e, se falhar, chama um pedestre.
local function providenciar_passageiro(d, dt)
    if d.pedido ~= nil then
        acompanhar_criacao(d, dt)
        return
    end
    d.proxima_s -= dt
    if d.proxima_s > 0 then
        return
    end
    if d.passageiro.perfil.assalto and (d.prontos or 0) < 2 then
        chamar_assaltante(d)
        return -- se falhar, segue com alguem da rua
    end
    if d.procura == nil then
        d.procura = comecar_procura(d.busca)
        d.gente = d.procura
    end
    if not continuar_procura(d.procura) then
        return
    end
    local p = d.procura
    if d.tentou_criar ~= true and p.modelo ~= nil then
        d.tentou_criar = true
        vise.log(string.format("rydecar: aparencia escolhida, %d pessoas perto do ponto", #p.perto))
        pedir_criacao(d, p.modelo)
        return -- se falhar, a mesma lista serve para chamar um pedestre
    end
    chamar_pedestre(d, p.perto)
    d.procura = nil
    d.proxima_s = 2
end

-- Vagas para as viaturas: uma atras do ponto, uma adiante no caminho do esconderijo, e assim
-- por diante, para a fuga ja comecar cercada. Nenhuma nasce colada em outra nem no seu carro.
local GIROS = { 0, 0.5, -0.5, 1, -1, 1.5, -1.5 }

local function viaturas_no_local(d, dt)
    local b = d.busca
    local quer = if CONFIG.VIATURAS_DO_MOD then d.passageiro.perfil.viaturas else CONFIG.VIATURA_NO_LOCAL
    d.vagas_s = (d.vagas_s or 0) - dt
    if d.vagas_s > 0 or (d.viaturas ~= nil and #d.viaturas >= quer) then
        return
    end
    d.vagas_s = 2
    -- De longe, para elas ja estarem paradas quando voce chegar.
    local cx, cy = posicao(d.carro)
    if cx == nil or WorldNav.dist2d(cx, cy, b.x, b.y) > 500 then
        return
    end
    local rumo = math.atan2(d.destino.y - b.y, d.destino.x - b.x)
    d.viaturas = d.viaturas or {}
    local vagas = d.viaturas
    local function ocupar(sentido, metros)
        for _, giro in ipairs(GIROS) do
            local a = sentido + giro
            local x, y, z = rua_proxima(b.x + math.cos(a) * metros, b.y + math.sin(a) * metros, b.z)
            local serve_vaga = x ~= nil and math.abs(z - b.z) < 15
            if serve_vaga then
                local dist = WorldNav.dist2d(x, y, b.x, b.y)
                serve_vaga = dist > 45 and dist < 260 and WorldNav.dist2d(x, y, cx, cy) > Viatura.LONGE_DE_VOCE
                for _, outra in ipairs(vagas) do
                    serve_vaga = serve_vaga and WorldNav.dist2d(x, y, outra.x, outra.y) > 12
                end
            end
            if serve_vaga then
                table.insert(vagas, { x = x, y = y })
                Viatura.chamar(x, y, z, WorldNav.heading_between(x, y, b.x, b.y))
                return
            end
        end
    end
    for i = #vagas + 1, quer do
        local longe = (i - 1) // 2 * 40
        if i % 2 == 1 then
            ocupar(rumo + math.pi, 65 + longe)
        else
            ocupar(rumo, 130 + longe)
        end
    end
    vise.log(string.format("rydecar: viaturas no local: %d de %d", #vagas, quer))
end

-- Uma rua adiante de voce, fora da vista -> x, y, z e a direcao em que voce vai (ou nil).
function Viatura.vaga(carro, ax, ay)
    local x, y, z = posicao(carro)
    if x == nil or ax == nil or WorldNav.dist2d(x, y, ax, ay) < 5 then
        return nil
    end
    local rumo = math.atan2(y - ay, x - ax)
    local metros = limitar(160 + velocidade(carro) * 4, 180, 320)
    for _, giro in ipairs({ 0, 0.4, -0.4, 0.8, -0.8 }) do
        local rx, ry, rz = rua_proxima(x + math.cos(rumo + giro) * metros, y + math.sin(rumo + giro) * metros, z)
        if rx ~= nil and math.abs(rz - z) < 20 and WorldNav.dist2d(rx, ry, x, y) > 150 then
            return rx, ry, rz, WorldNav.heading_between(ax, ay, x, y)
        end
    end
    return nil
end

-- Enquanto ha estrelas, a viatura que ficou para tras da lugar a outra, adiante na rua em que
-- voce vai. Sem estrelas nao vem nenhuma: quem despistou, despistou.
local function chamar_reforco(d, carro, dt)
    if not CONFIG.VIATURAS_DO_MOD then
        return
    end
    local perfil = d.passageiro.perfil
    local fase = { juntas = perfil.viaturas, extras = 0, pausa = CONFIG.REFORCO_S }
    for _, f in ipairs(perfil.fases or {}) do
        if d.fuga_s >= f.desde then
            fase = f
        end
    end
    d.reforco_s = (d.reforco_s or 0) + dt
    if d.reforco_s < fase.pausa then
        return
    end
    d.reforco_s = fase.pausa - 1 -- confere de novo em um segundo
    local x, y = posicao(carro)
    local ax, ay = d.rastro_x, d.rastro_y
    d.rastro_x, d.rastro_y = x, y
    -- As que nao couberam no local, porque voce ja estava perto, viram reforco.
    local limite = perfil.reforcos + perfil.viaturas - #(d.viaturas or {}) + fase.extras
    if nivel_procurado() == 0 or Viatura.quantas() >= fase.juntas or (d.reforcos or 0) >= limite then
        return
    end
    local rx, ry, rz = Viatura.vaga(carro, ax, ay)
    if rx ~= nil then
        d.reforcos = (d.reforcos or 0) + 1
        d.reforco_s = 0
        Viatura.chamar(rx, ry, rz, WorldNav.heading_between(rx, ry, x, y), true)
        vise.log(string.format("rydecar: reforco %d de %d, a %.0f m", d.reforcos, limite, WorldNav.dist2d(rx, ry, x, y)))
    end
end

-- Babydriver: carro de quatro portas leva dois assaltantes, de duas portas so um.
-- Cuida tambem da arma e da mascara de cada um.
local function cuidar_dos_assaltantes(d, dt, etapa)
    if d.preparados == nil and d.ped == nil and etapa == "busca" then
        d.preparados = Fuga.preparar(d.passageiro.perfil == PERFIS.banco)
        d.sorteado = d.preparados.pessoas[1]
    end
    if etapa == "busca" or etapa == "embarque" then
        viaturas_no_local(d, dt)
    end
    if d.ped == nil then
        return
    end
    if d.dupla == nil and (etapa == "busca" or etapa == "embarque") then
        d.dupla = quatro_portas(d.carro) and #bancos_livres(d.carro) >= 2
        vise.log("rydecar: assaltantes: " .. (if d.dupla then "2" else "1"))
        if d.dupla then
            d.parceiro = { sorteado = d.preparados ~= nil and d.preparados.pessoas[2] or nil, passageiro = d.passageiro, busca = d.busca, procurando_s = 0 }
        end
    end
    local p = d.parceiro
    if p ~= nil and p.ped == nil and not p.desistiu then
        p.procurando_s += dt
        if p.pedido ~= nil then
            acompanhar_criacao(p, dt)
        elseif (p.prontos or 0) < 2 then
            chamar_assaltante(p, 1.6)
        elseif d.gente ~= nil and not p.chamou then
            p.chamou = true
            chamar_pedestre(p, d.gente.perto)
        end
        if p.ped == nil and p.pedido == nil and p.procurando_s > 13 then
            p.desistiu = true
            vise.log("rydecar: segundo assaltante nao apareceu, segue com um")
        end
    end
    for _, pessoa in ipairs({ d, p }) do
        if pessoa.ped ~= nil and pessoa.kit == nil then
            pessoa.kit = Fuga.equipar(pessoa.ped, d.passageiro.perfil == PERFIS.banco)
        end
        if pessoa.kit ~= nil then
            Fuga.tick(pessoa.kit, dt)
            pessoa.arrumando_s = (pessoa.arrumando_s or 0) + dt
            if not pessoa.arrumado and Fuga.pronto(pessoa.kit) then
                pessoa.arrumado = true
                vise.log(string.format("rydecar: assaltante arrumado %.1f s depois de surgir (%s)", pessoa.arrumando_s, etapa))
            end
        end
    end
end

-- Confere o que vale para todas as etapas depois de aceitar.
-- Devolve o carro, ou nil se nao da para seguir neste momento.
local function conferir(ctx, dt_ms)
    local d = ctx.data
    if not existe(d.carro) or morto(d.carro) then
        vise.log(string.format("rydecar: carro perdido: %s, lataria %s de %s, fuga %.0f s", if existe(d.carro) then "destruido" else "sumiu",
            tostring(d.lataria), tostring(d.lataria_inicial), d.fuga_s or 0))
        ctx:fail(if existe(d.carro) then "Seu carro foi destruído" else "O carro da corrida sumiu")
        return nil
    end
    -- Se um dos assaltantes cai no tiroteio, a corrida segue com o outro.
    local p = d.parceiro
    if d.kit ~= nil and p ~= nil and p.kit ~= nil and corrida:current_state() == "viagem" and (not existe(d.ped) or caiu(d.ped))
        and existe(p.ped) and not caiu(p.ped)
    then
        Fuga.soltar(d.kit)
        d.ped, d.kit, d.parceiro = p.ped, p.kit, nil
        vise.log("rydecar: um assaltante caiu, segue com o outro")
    end
    if d.ped ~= nil and not existe(d.ped) then
        ctx:fail("O passageiro não pode continuar")
        return nil
    elseif d.ped ~= nil and caiu(d.ped) then
        ctx:fail("O passageiro não sobreviveu")
        return nil
    end
    if carro_dirigido() ~= d.carro then
        fora_s += dt_ms / 1000
        local resta = math.ceil(CONFIG.LIMITE_FORA - fora_s)
        if resta <= 0 then
            ctx:fail("Você abandonou a corrida")
        else
            tela.objetivo = "Volte para o carro"
            tela.direita = resta .. " s"
        end
        return nil
    end
    fora_s = 0
    return d.carro
end

local function distancia_ate(ponto)
    local ok, x, y, z = WorldNav.player_coords()
    if not ok then
        return nil
    end
    return WorldNav.dist2d(x, y, ponto.x, ponto.y), math.abs(z - ponto.z)
end

-- De 10 em 10 metros, para o numero nao tremer.
local function distancia_texto(m)
    if m >= 1000 then
        return string.format("%.1f km", m / 1000)
    end
    return string.format("%d m", math.floor(m / 10 + 0.5) * 10)
end

local function chegou(ponto, carro)
    local dist, altura = distancia_ate(ponto)
    return dist ~= nil and dist <= (ponto.raio or CONFIG.RAIO_PARADA) and (ponto.raio ~= nil or altura < 8) and velocidade(carro) < PARADO_MPS, dist
end

corrida:state("oferta", {
    on_enter = function(ctx)
        local d = ctx.data
        d.resta = CONFIG.DURACAO_OFERTA
        Tela.som()
        tela.direita = nil
        tela.canto = nil
        tela.objetivo = Idioma.t("Corrida de $%d. Buzine para aceitar", d.preco)
    end,
    on_tick = function(ctx)
        ctx.data.resta = math.max(0, CONFIG.DURACAO_OFERTA - ctx:elapsed_ms() / 1000)
        if ctx.data.resta <= 0 then
            ctx:abort("A oferta expirou")
        elseif carro_dirigido() ~= ctx.data.carro then
            ctx:abort("Você saiu do carro")
        end
    end,
})

local function correr_ate(d, carro, dist)
    d.indo = true
    chamar("TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", d.ped, carro, -1, 4,
        if d.passageiro.perfil.assalto then 3 elseif dist > 12 then 2 else 1)
end

corrida:state("busca", {
    on_enter = function(ctx)
        ctx:track_cleanup(function()
            limpar_corrida(ctx)
        end)
        ctx:guard_player_death(true, "Você morreu", 1000)
        ctx:timeout(math.max(CONFIG.LIMITE_BUSCA, (ctx.data.busca_m or 0) / 10) * 1000, -- banco longe: mais tempo para chegar
            "O passageiro cansou de esperar")
        marcar(ctx.data.busca)
        tela.objetivo = "Encoste no ponto marcado"
    end,
    on_tick = function(ctx, dt_ms)
        local d = ctx.data
        local carro = conferir(ctx, dt_ms)
        if carro == nil then
            return
        end
        local parou, dist = chegou(d.busca, carro)
        if dist == nil then
            return
        end
        encostar_perto(d.busca, dist)
        tela.objetivo = "Encoste no ponto marcado"
        tela.direita = distancia_texto(dist)

        if d.ped == nil and dist < (if d.passageiro.perfil.assalto then CONFIG.DIST_ASSALTO else CONFIG.DIST_CRIAR) then
            providenciar_passageiro(d, dt_ms / 1000)
            if parou then
                tela.objetivo = "Espere, o passageiro está a caminho"
                d.parado_s += dt_ms / 1000
                if d.parado_s > 30 then
                    ctx:fail("O passageiro não apareceu")
                    return
                end
            end
        end

        if parou and d.ped ~= nil then
            ctx:transition("embarque")
        elseif dist < 35 and velocidade(carro) < 4 then
            for _, pessoa in ipairs({ d, d.parceiro }) do
                if pessoa.ped ~= nil and not pessoa.indo then
                    correr_ate(pessoa, carro, dist) -- ja vem andando enquanto voce encosta
                end
            end
        end
    end,
})

-- Tempo limite -1: com um limite, o jogo teleporta a pessoa para o banco quando ele vence.
local function mandar_entrar(d, carro, banco)
    d.contornando = nil
    d.indo = false
    d.banco = banco
    d.entradas += 1
    d.parado_s = 0
    local trava = tostring(chamar("VEHICLE::GET_VEHICLE_DOOR_LOCK_STATUS", "h->i32", carro))
    vise.log(string.format("rydecar: entrando pelo banco %d (tentativa %d, trava %s)", banco, d.entradas, trava))
    Fuga.embarcar(d.kit)
    chamar("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", d.ped, carro, -1, banco, 2, 0)
end

-- Posicao da pessoa vista do carro: x positivo e o lado do carona, y positivo e a frente.
local function lado_do_carro(d, carro)
    local px, py, pz = posicao(d.ped)
    if px == nil then
        return nil
    end
    local x, y = chamar("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", carro, px, py, pz)
    if not numero_valido(x) or not numero_valido(y) then
        return nil
    end
    return x, y
end

-- So o banco 1 (atras do motorista) se alcanca pelo lado do motorista.
local function lado_certo(x, banco)
    return if banco == 1 then x < -0.3 else x > 0.3
end

local function colocar_no_banco(d, carro, banco, motivo)
    vise.log("rydecar: " .. motivo .. ", colocado direto no banco " .. banco)
    d.entradas = 4
    d.parado_s = 0
    d.contornando = nil
    d.banco = banco
    d.indo = false
    chamar("TASK::CLEAR_PED_TASKS", "h,b,b->", d.ped, false, false)
    chamar("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", d.ped, carro, banco)
end

-- Vai a pe ate a porta certa antes de receber a ordem de entrar; de la o jogo nao escolhe a
-- porta do motorista. Devolve true quando ja esta do lado certo.
local function contornar(d, carro, banco, dt)
    local x = lado_do_carro(d, carro)
    if x == nil or eh_moto(carro) or lado_certo(x, banco) then -- na moto se sobe pelos dois lados
        return true
    end
    if not d.contornando then
        d.contornando, d.contorno_s, d.contorno_pede = true, 0, 0
        d.banco = nil -- a ordem anterior ja nao vale
    end
    d.contorno_s += dt
    d.contorno_pede -= dt
    if d.contorno_s > 9 then
        colocar_no_banco(d, carro, banco, "porta do carona sem acesso")
    elseif d.contorno_pede <= 0 then
        d.contorno_pede = 3
        local gx, gy, gz = chamar("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", carro,
            if banco == 1 then -1.9 else 1.9, if banco == 0 then 0.3 else -0.7, 0)
        if numero_valido(gx) and numero_valido(gy) and numero_valido(gz) then
            chamar("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", d.ped, gx, gy, gz, 2, string.rep("\0", 16), false, 786603, -1)
        end
    end
    return false
end

-- Leva uma pessoa ate o banco. Devolve "dentro", "sem banco", "falhou" ou nil (ainda indo).
local function embarcar(d, carro, dt, banco_do_outro)
    if d.entradas == nil then
        d.entradas = 0
        d.parado_s = 0
        d.menor_dist = math.huge
        d.indo = nil
        d.banco = nil
        d.contornando = nil
    end
    if d.banco ~= nil and ocupante(carro, d.banco) == d.ped then
        return "dentro"
    end
    local px, py = posicao(d.ped)
    local cx, cy = posicao(carro)
    if px == nil or cx == nil then
        return nil
    end
    local dist = WorldNav.dist2d(px, py, cx, cy)
    if dist < d.menor_dist - 0.5 then
        d.menor_dist = dist
        d.parado_s = 0
    else
        d.parado_s += dt
    end

    -- Foi parar na porta do motorista: nada de puxar o jogador para fora.
    if d.banco ~= nil and d.entradas > 0 and d.entradas < 4 then
        local x, y = lado_do_carro(d, carro)
        local porta_errada = not eh_moto(carro) and d.banco ~= 1 and x ~= nil and y ~= nil and x < -0.3 and x > -2 and math.abs(y) < 1.6
        if porta_errada or chamar("PED::IS_PED_JACKING", "h->b", d.ped) == true then
            colocar_no_banco(d, carro, d.banco, "ia entrar pela porta do motorista")
            return nil
        end
    end

    -- Primeiro chega perto; so depois recebe a ordem de entrar.
    if d.indo == nil and dist > 12 then
        correr_ate(d, carro, dist)
        return nil
    end
    if d.indo and dist > 6 and d.parado_s < 8 then
        return nil
    end
    -- Ja recebeu a ordem: da tempo para abrir a porta e sentar.
    if d.entradas > 0 and d.parado_s < 10 and not d.contornando then
        return nil
    end

    local bancos = bancos_livres(carro)
    local reservado = table.find(bancos, banco_do_outro)
    if reservado then
        table.remove(bancos, reservado)
    end
    if #bancos == 0 then
        return "sem banco"
    elseif d.entradas < 3 then
        local banco = bancos[d.entradas % #bancos + 1]
        if contornar(d, carro, banco, dt) then
            mandar_entrar(d, carro, banco)
        end
    elseif d.entradas == 3 then
        -- Ultimo recurso, depois de tres tentativas andando.
        vise.log("rydecar: nao conseguiu entrar andando, colocado direto no banco")
        d.entradas += 1
        d.parado_s = 10
        d.banco = bancos[1]
        chamar("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", d.ped, carro, d.banco)
    else
        return "falhou"
    end
    return nil
end

-- O segundo assaltante nunca derruba a corrida: se algo der errado, ela segue com um.
local function parceiro_pronto(d, carro, dt)
    local p = d.parceiro
    if p == nil or p.desistiu then
        return true
    end
    if p.ped == nil then
        return false
    end
    if not existe(p.ped) or caiu(p.ped) then
        p.desistiu = true
        return true
    end
    local como = embarcar(p, carro, dt, d.banco)
    if como == "sem banco" or como == "falhou" then
        p.desistiu = true
        NpcDirector.set_ambient_wander(p.ped)
        vise.log("rydecar: segundo assaltante ficou para tras")
    end
    return como ~= nil
end

corrida:state("embarque", {
    on_enter = function(ctx)
        ctx.data.entradas = nil
        segurar_motorista(ctx.data, true)
    end,
    on_tick = function(ctx, dt_ms)
        local d = ctx.data
        local carro = conferir(ctx, dt_ms)
        if carro == nil then
            return
        end
        tela.objetivo = "Fique parado enquanto entra"
        tela.direita = nil
        if velocidade(carro) > 3 then
            tela.objetivo = "Pare o carro para o passageiro entrar"
        end

        local p = d.parceiro
        if d.passageiro.perfil.assalto and ctx:elapsed_ms() < 10000 then
            local falta = not Fuga.pronto(d.kit) or (p ~= nil and not p.desistiu and not Fuga.pronto(p.kit))
            if falta then
                return
            end
        end
        local como = embarcar(d, carro, dt_ms / 1000, p ~= nil and p.banco or nil)
        if como == "sem banco" then
            ctx:fail("Não há banco livre no carro")
            return
        elseif como == "falhou" then
            ctx:fail("O passageiro não conseguiu entrar")
            return
        end
        local pronto = parceiro_pronto(d, carro, dt_ms / 1000)
        if como == "dentro" and pronto then
            ctx:transition("viagem")
        end
    end,
})

local function reclamar(d, texto)
    Tela.som()
    d.fala_s = 9
    avisar(texto, 5, { validade = 10, titulo = "Mensagem do passageiro", icone = "message-square", detalhe = d.passageiro.nome, celular = { d.passageiro.nome, texto } })
end

-- Conversa comum: espera a mensagem anterior sair da tela. Devolve true se falou.
local function falar(d, texto)
    if texto == nil or d.fala_s > 0 then
        return false
    end
    reclamar(d, texto)
    return true
end

-- Quanto a ultima viagem com esta pessoa pesa nesta (1 = nada).
local function lembra(d, o_que)
    local c = d.passageiro.conhecido
    return if c ~= nil then c[o_que] else 1
end

-- Reage ao jeito de dirigir conforme o perfil do passageiro.
local function reagir(d, carro, dist, resta, dt)
    local p = d.passageiro.perfil
    d.fala_s = math.max(0, d.fala_s - dt)
    local v = velocidade(carro)

    if p.limite ~= nil and v > p.limite and v < 200 then
        d.acima_s += dt
        if d.acima_s > 2 and falar(d, p.correndo) then
            d.acima_s = 0
            d.excessos += 1
            d.nota -= 0.4
        end
    else
        d.acima_s = 0
    end
    d.lento_s = if v < 7 then d.lento_s + dt else 0

    if d.passageiro.conhecido ~= nil and not d.lembrou then
        d.lembrou = falar(d, d.passageiro.conhecido.frase)
    elseif not d.saudou then
        local frase = p.saudacao or (d.destino.passeio ~= nil and d.destino.passeio.frase or nil)
        d.saudou = falar(d, frase) or frase == nil
    elseif resta > 0 and resta < 20 and dist > 60 and not d.apertou then
        d.apertou = falar(d, p.apertado) or p.apertado == nil
    elseif d.lento_s > 10 and resta > 0 and falar(d, p.devagar) then
        d.lento_s = -20 -- nao repete a cada parada no sinal
    elseif dist < d.total_m / 2 and d.nota >= 4.8 and resta > 0 and not d.elogiou then
        d.elogiou = falar(d, p.elogio) or p.elogio == nil
    end
end

-- Babydriver: o dinheiro sobe quando voce corre, a cada minuto de fuga, e cai quando voce bate.
local function mexer_na_mochila(d, valor)
    local teto = 1 + CONFIG.ESTILO_MAX + (d.minutos or 0) * (d.passageiro.perfil.minuto or CONFIG.MINUTO_BOLSA)
    d.mochila = limitar(d.mochila + valor, d.preco_base * 0.5, d.preco_base * teto)
    d.preco = math.floor(d.mochila + 0.5)
end

-- A policia vem logo depois do embarque, e eles so descem depois de despistar.
local function fugir(d, carro, dt)
    local perfil = d.passageiro.perfil
    d.viagem_s += dt
    if d.fuga == nil then
        if d.viagem_s > 0.5 then -- as viaturas saem junto com voce
            d.fuga_s = 0
            d.limpo_s = 0
            d.fuga_nossa = nivel_procurado() == 0
            if d.fuga_nossa then
                local eu = chamar("PLAYER::PLAYER_PED_ID", "->h")
                chamar("PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", eu, perfil.estrelas)
            end
            Viatura.perseguir()
            d.fuga = "pedida"
        end
    elseif d.fuga == "pedida" then
        d.fuga_s += dt
        if nivel_procurado() > 0 then
            d.fuga = "ativa"
            d.fuga_s = 0
        elseif d.fuga_s > 5 then
            d.fuga = "fim"
            vise.log("rydecar: o jogo nao criou a perseguicao")
        end
    elseif d.fuga == "ativa" then
        d.fuga_s += dt
        d.prazo += dt -- o prazo espera a fuga acabar
        if velocidade(carro) > CONFIG.CORRER_MPS and velocidade(carro) < 200 then
            mexer_na_mochila(d, d.preco_base * CONFIG.ESTILO_MAX * dt / CONFIG.ESTILO_S)
        end
        if d.fuga_s // 60 > (d.minutos or 0) then
            d.minutos = d.fuga_s // 60
            mexer_na_mochila(d, d.preco_base * (perfil.minuto or CONFIG.MINUTO_BOLSA))
            vise.log(string.format("rydecar: %d min de fuga, bolsa em $%d", d.minutos, d.preco))
        end
        chamar_reforco(d, carro, dt)
        -- Policial morto faz o jogo subir as estrelas: volta para as do assalto.
        d.teto_s = (d.teto_s or 0) + dt
        -- O banco (`fixas`) tambem sobe de volta se o jogo baixar. Zero e despiste: ai ninguem mexe.
        local nivel = nivel_procurado()
        if d.teto_s > 1 and (nivel > perfil.estrelas or perfil.fixas and nivel > 0 and nivel < perfil.estrelas) then
            d.teto_s = 0
            vise.log(string.format("rydecar: estrelas de %d para %d", nivel, perfil.estrelas))
            chamar("PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", chamar("PLAYER::PLAYER_PED_ID", "->h"), perfil.estrelas)
        end
        d.limpo_s = if nivel_procurado() == 0 then d.limpo_s + dt else 0
        if d.fuga_nossa and d.fuga_s > CONFIG.FUGA_MAX then
            despistar()
            d.limpo_s = 9
        end
        -- Despistou cedo demais: a policia volta uma unica vez, e nunca sem avisar.
        if d.limpo_s > 2 and d.fuga_nossa and d.volta_s == nil and d.fuga_s < CONFIG.FUGA_MIN then
            d.volta_s = CONFIG.ACHAR_S
            avisar("Ela te acha em alguns segundos. Corra!", 7, { titulo = "A polícia ainda procura você", icone = "siren" })
        end
        if d.volta_s ~= nil and d.volta_s > 0 then
            d.volta_s = if d.limpo_s > 0 then d.volta_s - dt else 0
            if d.volta_s <= 0 and d.limpo_s > 0 then
                chamar("PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", chamar("PLAYER::PLAYER_PED_ID", "->h"), perfil.estrelas)
                vise.log(string.format("rydecar: a policia achou voce de novo, aos %.0f s de fuga", d.fuga_s))
            end
            d.limpo_s = 0
        end
        if d.limpo_s > 2 then
            vise.log(string.format("rydecar: fuga de %.0f s", d.fuga_s))
            d.fuga = "fim"
            Viatura.soltar()
        end
    end
    return d.fuga == "pedida" or d.fuga == "ativa"
end

-- Fuga pede musica: liga o radio na estacao que ja estava e confere. Se seguir mudo,
-- sintoniza outra. Depois que tocou, nao mexe mais: o jogador pode trocar ou desligar.
local RADIO_DESLIGADO = 0x077E9145

local function estacao_tocando(carro)
    local estacao = chamar("AUDIO::_GET_ENTITY_RADIO_STATION", "h->u32", carro)
    local ligado = chamar("AUDIO::_GET_ENTITY_RADIO_IS_ON", "h,b->b", carro, false)
    return ligado == true and type(estacao) == "number" and estacao ~= 0 and estacao ~= RADIO_DESLIGADO, estacao
end

local function cuidar_do_radio(d, dt)
    local r = d.radio
    if r == nil then
        return
    end
    -- A musica so entra depois dos cumprimentos, para nao cobrir as vozes.
    r.calado_s += dt
    if Voz.falando() and r.calado_s < 7 then
        return
    end
    r.espera -= dt
    if r.espera > 0 then
        return
    end
    r.espera = 1
    local toca, estacao = estacao_tocando(d.carro)
    if toca or r.tentativas >= 6 then
        vise.log(string.format("rydecar: radio %s, estacao %s", if toca then "ligado" else "nao ligou", tostring(estacao)))
        d.radio = nil
        return
    end
    r.tentativas += 1
    if r.tentativas > 1 then
        local total = chamar("AUDIO::GET_NUM_UNLOCKED_RADIO_STATIONS", "->i32") or 0
        local nova = if total > 0 then chamar("AUDIO::GET_RADIO_STATION_NAME", "i32->u32", math.random(0, total - 1)) else nil
        if nova ~= nil and nova ~= 0 and nova ~= RADIO_DESLIGADO then
            chamar("AUDIO::_CHANGE_ENTITY_RADIO_STATION", "h,u32,b,b->b", d.carro, nova, true, false)
        end
    end
    chamar("AUDIO::_TURN_ENTITY_RADIO_ON", "h,b->b", d.carro, true)
end

-- Quem cai da garupa volta a pe e sobe de novo, desde que voce pare por perto.
-- Devolve true enquanto a pessoa estiver fora da moto.
local function caiu_da_moto(ctx, d, carro, dt)
    if not d.moto then
        return false
    end
    if ocupante(carro, GARUPA) == d.ped then
        d.fora_moto_s = 0
        if d.recolhendo then
            d.recolhendo = nil
            segurar_motorista(d, false)
            vise.log("rydecar: o passageiro subiu de novo")
        end
        return false
    end
    d.fora_moto_s = (d.fora_moto_s or 0) + dt
    if d.fora_moto_s < 1 then
        return true
    end
    if not d.recolhendo then
        d.recolhendo = true
        d.entradas = nil
        d.nota -= 0.5 * d.passageiro.perfil.batida
        segurar_motorista(d, true)
        vise.log("rydecar: o passageiro caiu da moto")
        avisar("Busque o passageiro caído", 5, { titulo = "O passageiro caiu da moto", icone = "triangle-alert" })
    end
    tela.objetivo = "Busque o passageiro caído"
    tela.canto = nil
    tela.direita = nil
    local x, y = posicao(d.ped)
    local cx, cy = posicao(carro)
    if x == nil or cx == nil then
        return true
    end
    local dist = WorldNav.dist2d(x, y, cx, cy)
    tela.direita = distancia_texto(dist)
    local como = nil
    if dist < 30 and velocidade(carro) < 3 then
        como = embarcar(d, carro, dt)
    else
        d.entradas = nil -- comeca de novo quando voce parar por perto
    end
    if como == "falhou" or d.fora_moto_s > 90 then
        ctx:fail("O passageiro ficou para trás")
    end
    return true
end

corrida:state("viagem", {
    on_enter = function(ctx)
        local d = ctx.data
        segurar_motorista(d, false)
        local assalto = d.passageiro.perfil.assalto
        if assalto then
            blips:cleanup() -- o esconderijo so aparece depois de despistar
        else
            marcar(d.destino)
        end
        d.preco_base = d.preco
        d.mochila = d.preco
        d.viagem_s = 0
        d.moto = eh_moto(d.carro)
        if d.passageiro.perfil == PERFIS.cidade then
            Perfil.gravar("viajou", true)
        end
        if assalto then
            if testando_assalto() then
                vise.storage.set("teste_assalto", CONFIG.TESTE_ASSALTO)
                vise.log("rydecar: teste de assalto feito, o sorteio volta ao normal")
            end
            vise.log("rydecar: modo Babydriver")
            d.radio = { tentativas = 0, espera = 0, calado_s = 0 }
        end
        Voz.cumprimentar(d.ped)
        avisar(if assalto then "Primeiro despiste a polícia" else "Siga até o destino marcado", if assalto then 3 else 5, {
            titulo = if d.parceiro ~= nil and not d.parceiro.desistiu
                then "Assaltantes a bordo"
                elseif assalto then "Assaltante a bordo"
                else "Passageiro a bordo",
            icone = "user",
            detalhe = if assalto then "O esconderijo aparece depois" else d.destino.lugar or "Distância até o destino",
            detalhe_direita = if assalto then nil else distancia_texto(d.viagem_m),
        })
        d.total_m = d.viagem_m
        d.nota = 5
        d.batidas = 0
        d.policia = false
        d.lataria = VehicleHelpers.get_health(d.carro).body
        d.lataria_inicial = math.max(d.lataria, 0.001)
        d.prazo = tempo_esperado(d.viagem_m) * d.passageiro.perfil.prazo * lembra(d, "prazo")
        d.fala_s = 5 -- o aviso de embarque aparece primeiro
        d.acima_s = 0
        d.lento_s = 0
        d.excessos = 0
        d.atrasou = false
    end,
    on_tick = function(ctx, dt_ms)
        local d = ctx.data
        local carro = conferir(ctx, dt_ms)
        if carro == nil then
            return
        end

        -- Batidas: usa a perda de lataria, entao raspoes leves nao contam.
        local lataria = VehicleHelpers.get_health(carro).body
        local perda = (d.lataria - lataria) / d.lataria_inicial
        if perda > 0.01 then
            d.batidas += 1
            d.nota -= limitar(perda * 10, 0.3, 1.5) * d.passageiro.perfil.batida * lembra(d, "batida")
            if d.passageiro.perfil.assalto then
                mexer_na_mochila(d, -d.preco_base * CONFIG.PERDA_BATIDA)
            end
            -- Uma batida atras da outra nao vira uma mensagem atras da outra.
            falar(d, if d.passageiro.perfil.assalto then "Cuidado! Caiu dinheiro da bolsa!" else "Cuidado com essa direção!")
        end
        d.lataria = lataria

        local perfil = d.passageiro.perfil
        if not d.policia and not perfil.assalto and nivel_procurado() > 0 then
            d.policia = true
            d.nota -= lembra(d, "policia")
            reclamar(d, "A polícia está atrás de você?!")
        end

        local alvo = d.destino
        local parou, dist = chegou(alvo, carro)
        if dist == nil then
            return
        end
        if perfil.assalto and not d.revelado then
            -- ainda sem marca no mapa
        elseif alvo.provisorio ~= nil then
            acertar_rua(alvo, dist)
        else
            encostar_perto(alvo, dist)
        end
        local dt = dt_ms / 1000
        d.tempo_s = (d.tempo_s or 0) + dt
        cuidar_do_radio(d, dt)
        -- Repete, caso o jogo tire a protecao, e deixa a vida no registro.
        d.vida_s = (d.vida_s or 0) - dt
        if perfil.assalto and d.vida_s <= 0 then
            d.vida_s = 10
            for _, pessoa in ipairs({ d, d.parceiro }) do
                if existe(pessoa.ped) then
                    proteger(pessoa.ped, true)
                    local vida = chamar("ENTITY::GET_ENTITY_HEALTH", "h->i32", pessoa.ped)
                    if vida ~= pessoa.vida then
                        pessoa.vida = vida
                        vise.log("rydecar: vida do passageiro: " .. tostring(vida))
                    end
                end
            end
        end
        local fugindo = perfil.assalto and fugir(d, carro, dt)
        if perfil.assalto and not d.revelado then
            if d.fuga == "fim" then
                d.revelado = true
                marcar(alvo)
                -- A fuga pode ter levado voce para longe: o prazo conta daqui.
                d.total_m = dist
                d.prazo = math.max(d.prazo, ctx:elapsed_ms() / 1000 + tempo_esperado(dist) * perfil.prazo)
                avisar("Despistou! Vamos para o esconderijo.", 7, {
                    titulo = "Esconderijo revelado",
                    icone = "flag",
                    detalhe = alvo.lugar or "Distância até o destino",
                    detalhe_direita = distancia_texto(dist),
                })
                vise.log("rydecar: esconderijo revelado")
            else
                fugindo = true
            end
        end
        if caiu_da_moto(ctx, d, carro, dt) then
            if perfil.assalto and corrida:is_running() then
                Fuga.atirar({ d.kit }, carro, dt, false) -- a pe, so pensa em voltar para a moto
            end
            return
        end
        if perfil.assalto then
            local kits = { d.kit }
            if d.parceiro ~= nil and d.parceiro.kit ~= nil then
                table.insert(kits, d.parceiro.kit)
            end
            for _, policial in ipairs(Viatura.policiais()) do
                Fuga.apresentar(policial, carro)
            end
            if Fuga.atirar(kits, carro, dt, nivel_procurado() > 0) and not d.avisou_tiro then
                d.avisou_tiro = falar(d, "Colaram! Segura firme que eu atiro!") -- uma vez por corrida
            end
            d.menos_uma_s = (d.menos_uma_s or 0) - dt
            if Viatura.sairam() > 0 and d.fuga == "ativa" and d.menos_uma_s <= 0 and falar(d, "Menos uma viatura na cola!") then
                d.menos_uma_s = 60
            end
        end
        local resta = d.prazo - ctx:elapsed_ms() / 1000
        d.dist = dist
        d.prazo_resta = resta
        d.fugindo = fugindo
        if fugindo then
            tela.objetivo = "Despiste a polícia"
            tela.canto = nil
            tela.direita = if perfil.assalto then "$" .. d.preco else distancia_texto(dist)
            if perfil.assalto then
                reagir(d, carro, dist, math.max(resta, 30), dt)
            end
            return
        end
        reagir(d, carro, dist, resta, dt)
        tela.objetivo = if resta >= 0 then "No prazo" else "Atrasado"
        tela.canto = string.format("%d s", math.abs(resta))
        tela.direita = distancia_texto(dist)

        if parou then
            if resta < 0 then
                d.atrasou = true
                d.nota -= limitar(-resta / d.prazo * 2, 0.2, 2) * d.passageiro.perfil.atraso
            end
            ctx:transition("desembarque")
        end
    end,
})

corrida:state("desembarque", {
    on_enter = function(ctx)
        blips:cleanup()
        Voz.despedir(ctx.data.ped, ctx.data.nota)
        chamar("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", ctx.data.ped, 0, 0)
        local p = ctx.data.parceiro
        if p ~= nil and existe(p.ped) and not caiu(p.ped) then
            chamar("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", p.ped, 0, 0)
        end
    end,
    on_tick = function(ctx, dt_ms)
        local d = ctx.data
        if d.desceu_s == nil and conferir(ctx, dt_ms) == nil then
            return
        end
        tela.objetivo = "Espere o passageiro descer"
        tela.direita = nil
        tela.canto = nil

        local pessoas = {}
        for _, pessoa in ipairs({ d, d.parceiro }) do
            if existe(pessoa.ped) and not caiu(pessoa.ped) then
                table.insert(pessoas, pessoa.ped)
            end
        end
        if d.desceu_s ~= nil then
            -- Uns segundos andando antes de avaliar: quem cai na porta nao avalia ninguem.
            d.desceu_s += dt_ms / 1000
            if #pessoas > 0 and d.desceu_s < 3 then
                return
            end
            local gorjeta = if #pessoas > 0 then calcular_gorjeta(d.preco, d.nota, d.passageiro.nota, d.passageiro.perfil, d.atrasou) else 0
            if gorjeta > 0 and d.passageiro.conhecido ~= nil then
                gorjeta += math.floor(d.preco * d.passageiro.conhecido.gorjeta + 0.5)
            end
            ctx:complete({
                nome = d.passageiro.nome,
                sem_avaliacao = #pessoas == 0,
                nota = d.nota,
                gorjeta = gorjeta,
                total = d.preco + gorjeta,
                batidas = d.batidas,
                policia = d.policia,
                excessos = d.excessos,
                atrasou = d.atrasou,
                perfil = d.passageiro.perfil,
                nota_dele = d.passageiro.nota,
                modelo = d.modelo,
                metros = d.viagem_m,
                segundos = d.tempo_s,
            })
            return
        end
        for _, ped in ipairs(pessoas) do
            local dentro = chamar("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false) == true
            if dentro and ctx:elapsed_ms() < 9000 then
                return
            end
        end
        for _, ped in ipairs(pessoas) do
            local porta = d.destino.porta
            if porta ~= nil then
                local kit = if d.parceiro ~= nil and d.parceiro.ped == ped then d.parceiro.kit else d.kit
                Fuga.entrar(ped, porta.x, porta.y, porta.z, if d.passageiro.perfil.assalto then 2 else 1, kit)
            else
                NpcDirector.set_ambient_wander(ped)
            end
        end
        d.nota = limitar(d.nota, 1, 5)
        d.desceu_s = 0
    end,
})

local function criar_oferta(carro)
    local ok, x, y, z = WorldNav.player_coords()
    if not ok then
        agendar_oferta(5)
        return
    end
    local categoria = ficha_do(modelo_registrado).categoria or CATEGORIAS.economico
    local perfil = sortear_perfil(carro, categoria)
    local faixa = DISTANCIAS[preferencias.distancia]
    local busca, destino = nil, nil
    if perfil.assalto then
        -- So existe assalto em lugar de verdade: sem banco no mapa, uma loja; sem loja, outro passageiro.
        if perfil == PERFIS.banco then
            busca = sortear_lugar("banco", x, y, CONFIG.LUGAR_MAX)
            for _, maximo in ipairs(CONFIG.BANCO_MAIS) do
                if busca ~= nil then
                    break
                end
                busca = sortear_lugar("banco", x, y, maximo)
                vise.log(string.format("rydecar: banco ate %d m: %s", maximo, if busca ~= nil then "achou" else "nenhum"))
            end
        end
        if busca == nil then
            busca = sortear_lugar("loja", x, y, if testando_assalto() then 4000 else CONFIG.LUGAR_MAX)
            perfil = PERFIS.loja
        end
        destino = if busca ~= nil then sortear_esconderijo(busca.x, busca.y, faixa) else nil
        if destino == nil then
            busca, perfil = nil, PERFIS.comum
        end
    end
    busca = busca or sortear_ponto(x, y, z, CONFIG.BUSCA_MIN, CONFIG.BUSCA_MAX)
    if busca == nil then
        agendar_oferta(5)
        return
    end
    -- Viagem longa: nao tira a vez do VIP nem do assalto.
    if destino == nil and perfil ~= PERFIS.vip and preferencias.distancia ~= "curtas" then
        local chance = CONFIG.CHANCE_CIDADE * (if preferencias.distancia == "longas" then 2 else 1)
        if corridas >= CONFIG.CIDADE_ESTREIA and Perfil.ler("viajou") ~= true then
            chance = 1
        end
        if ofertas_sem_cidade >= CONFIG.CIDADE_INTERVALO and math.random() < chance then
            destino = sortear_cidade(busca.x, busca.y)
        end
        if destino ~= nil then
            perfil = PERFIS.cidade
            ofertas_sem_cidade = -1
        end
    end
    ofertas_sem_cidade += 1
    if destino == nil and math.random() < CONFIG.CHANCE_LUGAR then
        destino = sortear_passeio(busca.x, busca.y, faixa)
    end
    -- Se o jogo nao tiver as ruas distantes carregadas, tenta uma viagem mais curta.
    destino = destino or sortear_ponto(busca.x, busca.y, busca.z, faixa.minimo, faixa.maximo)
        or sortear_ponto(busca.x, busca.y, busca.z, CONFIG.VIAGEM_MIN * 0.5, CONFIG.VIAGEM_MIN)
    if destino == nil then
        agendar_oferta(5)
        return
    end
    local viagem_m = WorldNav.dist2d(busca.x, busca.y, destino.x, destino.y)
    local busca_m = WorldNav.dist2d(x, y, busca.x, busca.y)
    local vezes, tarifa = 1, nil
    if not perfil.assalto then -- quem foge da policia nao discute a chuva
        vezes, tarifa = tarifa_agora(destino.aeroporto)
    end
    local passageiro = novo_passageiro(perfil)
    local preco = calcular_preco(viagem_m, busca_m, categoria, perfil) * vezes * (1 + nivel_atual().bonus)
    preco = math.max(preco, perfil.minimo or 0)
    if passageiro.conhecido ~= nil then
        preco *= passageiro.conhecido.preco
    end
    dados_corrida = {
        carro = carro,
        modelo = modelo_registrado,
        categoria = categoria,
        passageiro = passageiro,
        busca = busca,
        destino = destino,
        busca_m = busca_m,
        tarifa = tarifa,
        viagem_m = viagem_m,
        preco = math.floor(preco + 0.5),
        proxima_s = 0,
        parado_s = 0,
    }
    vise.log(string.format("rydecar: vias da corrida: busca %.0f mph, destino %.0f mph",
        limite_da_via(busca.x, busca.y, busca.z) or -1, limite_da_via(destino.x, destino.y, destino.z) or -1))
    if destino.cidade ~= nil then
        vise.log(string.format("rydecar: viagem longa ate %s: %s, %.0f m, $%d, rua %s", destino.cidade, destino.lugar, viagem_m,
            dados_corrida.preco, if destino.provisorio ~= nil then "na chegada" else "ja achada"))
    elseif busca.lugar ~= nil then
        vise.log("rydecar: assalto em " .. busca.lugar)
        vise.log("rydecar: esconderijo: " .. tostring(destino.lugar))
    else
        vise.log(string.format("rydecar: destino: %s, $%d, tarifa %s", destino.lugar or "rua", dados_corrida.preco, tarifa or "normal"))
    end
    if passageiro.conhecido ~= nil then
        vise.log(string.format("rydecar: conhecido: %s, lembra de %s, fiel %s", passageiro.nome, passageiro.conhecido.fato, tostring(passageiro.conhecido.fiel)))
    end
    corrida:start("oferta", dados_corrida)
end

-- ============================================================================
-- O que cada cartao do app faz
-- ============================================================================

local function registrar_carro()
    local carro = carro_dirigido()
    local modelo = carro ~= nil and modelo_do(carro) or nil
    if not modelo then
        avisar("Entre no carro que quer registrar", 5, { icone = "car" })
        return
    end
    local ficha = ficha_do(modelo)
    if ficha.categoria == nil then
        avisar("Este veículo não é aceito", 5, { icone = "triangle-alert" })
        return
    elseif ficha.categoria.moto and #bancos_livres(carro) == 0 and ocupante(carro, GARUPA) == nil then
        avisar("Esta moto não leva passageiro", 5, { icone = "triangle-alert" })
        return
    elseif VehicleHelpers.get_health(carro).body < CONFIG.LATARIA_REGISTRO then
        avisar("Conserte a lataria primeiro", 5, { titulo = "Reprovado na vistoria", icone = "triangle-alert" })
        return
    end
    modelo_registrado = modelo
    Perfil.gravar("modelo", modelo)
    avisar(ficha.nome, 6, {
        titulo = "Carro registrado",
        resumo = "Carro registrado",
        icone = "badge-check",
        direita = ficha.categoria.nome,
        detalhe = ficha.categoria.texto,
    })
end

local function ficar_online()
    local carro = carro_dirigido()
    if carro == nil then
        avisar("Entre em um carro para ficar online", 5, { icone = "car" })
    elseif modelo_registrado == nil then
        avisar("Registre seu carro primeiro", 5, { icone = "car" })
    elseif not carro_permitido(carro) then
        avisar("Este carro não é o registrado", 5, { icone = "car" })
    else
        online = true
        agendar_oferta(3)
        avisar("Procurando passageiros", 5, { titulo = "Você está online", icone = "power" })
    end
end

local function ficar_offline()
    online = false
    avisar("Você está offline", 4, { icone = "power" })
end

local function aceitar_oferta()
    if corrida_ativa() and corrida:current_state() == "oferta" then
        corrida:transition("busca")
        avisar("Corrida aceita, vá até o ponto", 3, { icone = "circle-check", so_no_app = true })
    end
end

local function recusar_oferta()
    if corrida_ativa() and corrida:current_state() == "oferta" then
        corrida:abort("Corrida recusada")
    end
end

local function cancelar_corrida()
    local etapa = corrida:current_state()
    local carro = carro_dirigido()
    if (etapa == "viagem" or etapa == "embarque") and carro ~= nil and velocidade(carro) > 2 then
        avisar("Pare o carro para cancelar", 3, { icone = "triangle-alert" })
        return
    end
    corrida:abort("Corrida cancelada")
end

local function ir_para(nome)
    return function()
        tela_app = nome
    end
end

local function avaliar(estrelas)
    return function()
        if estrelas <= 2 then
            evitar[para_avaliar] = true
            Memoria.esquecer(para_avaliar)
        end
        vise.log(string.format("rydecar: voce deu %d para %s", estrelas, para_avaliar))
        para_avaliar = nil
        tela_app = "inicio"
        avisar("Obrigado pela avaliação", 4, { icone = "star" })
    end
end

-- ============================================================================
-- Telas do app: ate cinco cartoes; os que tem `acao` podem ser escolhidos
-- ============================================================================

local function nome_com_perfil(p)
    return if p.perfil.nome ~= nil then p.nome .. " (" .. Idioma.t(p.perfil.nome) .. ")" else p.nome
end

local function sem_bairro(lugar)
    return (string.gsub(lugar, " %- .*$", ""))
end

local function linhas_oferta(d)
    return {
        compacto = true,
        destaque = {
            titulo = "Nova corrida",
            valor = d.preco,
            barra = d.resta / CONFIG.DURACAO_OFERTA,
            cor = if d.resta < 6 then Tela.ROSA else nil,
        },
        {
            icone = "circle-check",
            titulo = "Aceitar corrida",
            esquerda = "Expira em",
            detalhe = string.format("%d s", math.ceil(d.resta)),
            acao = function()
                -- A oferta pode abrir bem na hora de um toque em outra tela: esse nao conta.
                if d.resta <= CONFIG.DURACAO_OFERTA - 0.6 then
                    aceitar_oferta()
                end
            end,
        },
        { icone = "x", titulo = "Recusar corrida", esquerda = "Aguardar a próxima", acao = recusar_oferta },
        {
            icone = d.passageiro.perfil.icone,
            titulo = d.passageiro.nome,
            esquerda = if d.destino.cidade ~= nil then Idioma.t("Até %s", d.destino.cidade) elseif d.passageiro.conhecido ~= nil then d.passageiro.conhecido.selo elseif d.destino.passeio ~= nil and d.passageiro.perfil == PERFIS.comum then Idioma.t("Até %s", sem_bairro(d.destino.lugar)) else d.passageiro.perfil.dica,
            direita = string.format("%.1f", d.passageiro.nota),
        },
        {
            icone = "map-pin",
            titulo = "Busca",
            -- Na tela do celular cabe so o nome, sem o bairro.
            esquerda = if d.busca.lugar ~= nil then sem_bairro(d.busca.lugar) else "Distância até você",
            direita = distancia_texto(d.busca_m),
        },
        {
            icone = if d.destino.passeio ~= nil then d.destino.passeio.icone else "route",
            titulo = if d.destino.passeio ~= nil then sem_bairro(d.destino.lugar) else "Viagem",
            esquerda = distancia_texto(d.viagem_m) .. (if d.tarifa ~= nil then ", " .. d.tarifa else ""),
            direita = "$" .. d.preco,
        },
    }
end

local SITUACAO = {
    busca = "Passageiro te esperando",
    embarque = "Passageiro entrando",
    viagem = "Passageiro a bordo",
    desembarque = "Passageiro descendo",
}

local function linhas_corrida(d, etapa)
    local barra = nil
    if etapa == "viagem" and d.dist ~= nil and not d.fugindo then
        barra = 1 - d.dist / math.max(d.total_m, 1)
    end
    local linhas = {
        compacto = true,
        rola = true, -- a seta passa por todas as linhas; so a de cancelar faz algo
        destaque = {
            titulo = if d.fugindo then "Despiste a polícia" else SITUACAO[etapa] or "",
            valor = d.preco,
            barra = barra,
        },
        {
            icone = d.passageiro.perfil.icone,
            titulo = d.passageiro.nome,
            esquerda = d.passageiro.perfil.nome or "Viagem normal",
            direita = string.format("%.1f", d.passageiro.nota),
        },
    }
    if etapa == "viagem" and d.dist ~= nil then
        table.insert(linhas, {
            icone = if d.fugindo then "siren" elseif d.destino.passeio ~= nil then d.destino.passeio.icone else "flag",
            titulo = if d.passageiro.perfil.assalto then "Esconderijo" else "Destino",
            esquerda = if d.fugindo
                then "Despiste a polícia"
                elseif d.destino.lugar ~= nil then sem_bairro(d.destino.lugar)
                else "Distância até o destino",
            direita = if d.fugindo then nil else distancia_texto(d.dist),
        })
        table.insert(linhas, {
            icone = "clock",
            titulo = "Prazo",
            esquerda = if d.prazo_resta >= 0 then "No prazo" else "Atrasado",
            direita = string.format("%d s", math.abs(d.prazo_resta)),
        })
        if d.passageiro.perfil.assalto then
            table.insert(linhas, {
                icone = "banknote",
                titulo = "Na bolsa",
                esquerda = "Corra para encher",
                direita = "$" .. d.preco,
            })
        else
            table.insert(linhas, {
                icone = "star",
                titulo = "Sua nota",
                esquerda = "Nesta corrida",
                direita = string.format("%.1f", limitar(d.nota, 1, 5)),
            })
        end
    else
        table.insert(linhas, {
            icone = "route",
            titulo = "Viagem",
            esquerda = distancia_texto(d.viagem_m),
            direita = "$" .. d.preco,
        })
    end
    table.insert(
        linhas,
        { icone = "x", titulo = "Cancelar corrida", esquerda = "Pare o carro primeiro", acao = cancelar_corrida }
    )
    return linhas
end

local ESTRELAS = {
    { "5 estrelas", "Excelente" },
    { "4 estrelas", "Boa" },
    { "3 estrelas", "Normal" },
    { "2 estrelas", "Ruim" },
    { "1 estrela", "Péssima" },
}

local function linhas_avaliar()
    local linhas = {}
    for i, e in ipairs(ESTRELAS) do
        table.insert(
            linhas,
            { icone = "star", titulo = e[1], esquerda = e[2], direita = para_avaliar, acao = avaliar(6 - i) }
        )
    end
    return linhas
end

local function linhas_avaliacoes()
    local linhas = {
        { icone = "arrow-left", titulo = "Voltar", esquerda = "Voltar para o início", acao = ir_para("inicio") },
        rola = true,
    }
    if #avaliacoes == 0 then
        table.insert(
            linhas,
            { icone = "message-square", titulo = "Sem avaliações", esquerda = "Faça sua primeira corrida" }
        )
    end
    table.insert(linhas, {
        icone = "badge-check",
        titulo = "Clientes fiéis",
        esquerda = "Quem já andou com você",
        direita = tostring(Memoria.quantos_fieis()),
        acao = ir_para("fieis"),
    })
    if corridas > 0 then
        table.insert(linhas, {
            icone = "star",
            titulo = "Sua nota",
            esquerda = if corridas == 1 then Idioma.t("1 corrida") else Idioma.t("%d corridas", corridas),
            direita = string.format("%.2f", media_notas()),
        })
    end
    for _, a in ipairs(avaliacoes) do
        table.insert(linhas, {
            icone = "message-square",
            titulo = string.format("%s  %.1f", a.nome, a.nota),
            esquerda = a.comentario,
        })
    end
    return linhas
end

local function contar_corridas(n)
    return if n == 1 then Idioma.t("1 corrida") else Idioma.t("%d corridas", n)
end

-- Ficha do carro registrado e troca de carro.
local function linhas_carro()
    local linhas =
        { { icone = "arrow-left", titulo = "Voltar", esquerda = "Voltar para o início", acao = ir_para("inicio") } }
    if modelo_registrado ~= nil then
        local ficha = ficha_do(modelo_registrado)
        local h = historico[modelo_registrado] or { corridas = 0, ganhos = 0 }
        table.insert(linhas, {
            icone = if ficha.categoria ~= nil and ficha.categoria.moto then "motorbike" else "car",
            titulo = if ficha.marca ~= "" then ficha.marca .. " " .. ficha.nome else ficha.nome,
            esquerda = contar_corridas(h.corridas),
            direita = "$" .. h.ganhos,
        })
        local c = ficha.categoria
        if c ~= nil then
            table.insert(linhas, { icone = "badge-check", titulo = c.linha, esquerda = c.texto })
            local vip = Idioma.t("Precisa de nota %.1f", CONFIG.NOTA_VIP)
            if c.vip == 0 then
                vip = "Só em Conforto e Luxo"
            elseif vip_liberado(c) then
                vip = "Liberados para você"
            end
            table.insert(linhas, {
                icone = "crown",
                titulo = "Passageiros VIP",
                esquerda = vip,
                direita = string.format("%.2f", media_notas()),
            })
        end
    end

    local carro = carro_dirigido()
    local modelo = carro ~= nil and modelo_do(carro) or nil
    if not modelo then
        table.insert(linhas, { icone = "car", titulo = "Registrar carro", esquerda = "Entre em um carro" })
    elseif modelo == modelo_registrado then
        table.insert(linhas, { icone = "circle-check", titulo = "Carro em uso", esquerda = "Pronto para trabalhar" })
    else
        local ficha = ficha_do(modelo)
        table.insert(linhas, {
            icone = "circle-check",
            titulo = "Registrar este carro",
            esquerda = if ficha.categoria ~= nil then ficha.nome else "Este veículo não é aceito",
            direita = if ficha.categoria ~= nil then ficha.categoria.nome else nil,
            acao = registrar_carro,
        })
    end
    return linhas
end

local function tempo_online()
    local m = math.floor(sessao.segundos / 60)
    return if m >= 60 then string.format("%d h %02d", m // 60, m % 60) else m .. " min"
end

local function linha_voltar()
    return { icone = "arrow-left", titulo = "Voltar", esquerda = "Voltar para o início", acao = ir_para("inicio") }
end

-- Resumo desta sessao e as ultimas corridas.
local function linhas_ganhos()
    local linhas = { linha_voltar(), compacto = true, rola = true }
    table.insert(linhas, {
        icone = "wallet",
        titulo = "Nesta sessão",
        esquerda = contar_corridas(sessao.corridas),
        direita = "$" .. sessao.ganhos,
    })
    if #ultimas == 0 then
        table.insert(linhas, { icone = "route", titulo = "Sem corridas", esquerda = "Faça sua primeira corrida" })
    end
    for _, u in ipairs(ultimas) do
        local perfil = PERFIS[u.perfil] or PERFIS.comum
        table.insert(linhas, {
            icone = perfil.icone,
            titulo = u.nome,
            esquerda = if u.nota > 0 then Idioma.t("Nota %.1f", u.nota) else "Sem avaliação",
            direita = "$" .. u.valor,
        })
    end
    return linhas
end

-- Quem ja andou com voce: os fieis e quem esta perto de virar.
local function linhas_fieis()
    local linhas = { linha_voltar(), compacto = true, rola = true }
    linhas[1].esquerda = "Voltar para avaliações"
    linhas[1].acao = ir_para("avaliacoes")
    for _, p in ipairs(Memoria.lista()) do
        table.insert(linhas, {
            icone = if p.fiel then "badge-check" else "user",
            titulo = p.nome,
            esquerda = if p.fiel then "Cliente fiel" else "Já andou com você",
            direita = contar_corridas(p.corridas),
            barra = p.parte,
        })
    end
    if #linhas == 1 then
        table.insert(linhas, { icone = "user", titulo = "Ninguém ainda", esquerda = "3 viagens boas criam um fiel" })
    end
    return linhas
end

local function linhas_nivel()
    local nivel, proximo = nivel_atual()
    local feitas = corridas % META.corridas
    local linhas = {
        linha_voltar(),
        {
            icone = "trophy",
            titulo = Idioma.t("Nível %s", Idioma.t(nivel.nome)),
            esquerda = if nivel.bonus > 0
                then Idioma.t("Corridas pagam %d%% a mais", nivel.bonus * 100 + 0.5)
                else "Tarifa padrão",
        },
        compacto = true,
    }
    if proximo ~= nil then
        table.insert(linhas, {
            icone = "badge-check",
            titulo = Idioma.t("Próximo: %s", Idioma.t(proximo.nome)),
            esquerda = Idioma.t("Faltam %s", contar_corridas(proximo.corridas - corridas)),
            direita = string.format("+%d%%", proximo.bonus * 100 + 0.5),
            barra = (corridas - nivel.corridas) / (proximo.corridas - nivel.corridas),
        })
    end
    table.insert(linhas, {
        icone = "target",
        titulo = Idioma.t("Meta de %d corridas", META.corridas),
        esquerda = Idioma.t("%d de %d", feitas, META.corridas),
        direita = "$" .. META.premio,
        barra = feitas / META.corridas,
    })
    table.insert(linhas, { icone = "route", titulo = "Total de corridas", esquerda = "Desde o começo", direita = tostring(corridas) })
    return linhas
end

local function alternar(chave)
    return function()
        preferencias[chave] = not preferencias[chave]
        Perfil.gravar("pref_" .. chave, preferencias[chave])
    end
end

local function linhas_preferencias()
    local function sim(chave)
        return if preferencias[chave] then "Aceitar" else "Recusar"
    end
    return {
        linha_voltar(),
        {
            icone = "route",
            titulo = "Distância",
            esquerda = "Tamanho das viagens",
            direita = DISTANCIAS[preferencias.distancia].nome,
            cor = Tela.MENTA,
            acao = function()
                preferencias.distancia = DISTANCIAS[preferencias.distancia].proxima
                Perfil.gravar("pref_distancia", preferencias.distancia)
            end,
        },
        {
            icone = "banknote",
            titulo = "Babydriver",
            esquerda = "Fugas, 8x ou mais",
            direita = sim("babydriver"),
            cor = Tela.MENTA,
            acao = alternar("babydriver"),
        },
        compacto = true,
    }
end

local function linhas_inicio()
    local linhas = { compacto = true }
    if online then
        table.insert(linhas, {
            icone = "power",
            titulo = "Você está online",
            esquerda = "Procurando passageiros",
            direita = tempo_online(),
            acao = ficar_offline,
        })
    else
        table.insert(linhas, {
            icone = "power",
            titulo = "Ficar online",
            esquerda = "Toque para receber corridas",
            acao = ficar_online,
        })
    end
    if para_avaliar ~= nil then
        table.insert(linhas, {
            icone = "user",
            titulo = "Avaliar passageiro",
            esquerda = para_avaliar,
            acao = ir_para("avaliar"),
        })
    end

    if Resumo.ultima ~= nil then
        table.insert(linhas, {
            icone = "route",
            titulo = "Última corrida",
            esquerda = Resumo.ultima.nome,
            direita = "$" .. Resumo.ultima.total,
            acao = ir_para("resumo"),
        })
    end

    if modelo_registrado == nil then
        table.insert(linhas, {
            icone = "car",
            titulo = "Registrar carro",
            esquerda = "Obrigatório para trabalhar",
            acao = ir_para("carro"),
        })
    else
        local ficha = ficha_do(modelo_registrado)
        local carro = carro_dirigido()
        table.insert(linhas, {
            icone = if ficha.categoria ~= nil and ficha.categoria.moto then "motorbike" else "car",
            titulo = ficha.nome,
            esquerda = if ficha.categoria ~= nil then ficha.categoria.linha else "Este veículo não é aceito",
            direita = if carro ~= nil and carro_permitido(carro) then "Em uso" else nil,
            acao = ir_para("carro"),
        })
    end
    table.insert(linhas, {
        icone = "star",
        titulo = "Avaliações",
        esquerda = "Ver o que disseram",
        direita = string.format("%.2f", media_notas()),
        acao = ir_para("avaliacoes"),
    })
    table.insert(linhas, {
        icone = "wallet",
        titulo = "Ganhos",
        esquerda = "Ver últimas corridas",
        direita = "$" .. ganhos,
        acao = ir_para("ganhos"),
    })
    local feitas = corridas % META.corridas
    table.insert(linhas, {
        icone = "trophy",
        titulo = Idioma.t("Nível %s", Idioma.t(nivel_atual().nome)),
        esquerda = Idioma.t("Meta: %d de %d", feitas, META.corridas),
        direita = "$" .. META.premio,
        barra = feitas / META.corridas,
        acao = ir_para("nivel"),
    })
    table.insert(linhas, {
        icone = "sliders-horizontal",
        titulo = "Preferências",
        esquerda = "Escolher suas corridas",
        acao = ir_para("preferencias"),
    })
    return linhas
end

local function nome_da_tela()
    if corrida_ativa() then
        return corrida:current_state()
    elseif (tela_app == "avaliar" and para_avaliar == nil) or (tela_app == "resumo" and Resumo.ultima == nil) then
        tela_app = "inicio"
    end
    return tela_app
end

local function linhas_do_app()
    local nome = nome_da_tela()
    if nome == "oferta" then
        return linhas_oferta(dados_corrida)
    elseif corrida_ativa() then
        return linhas_corrida(dados_corrida, nome)
    elseif nome == "avaliar" then
        return linhas_avaliar()
    elseif nome == "resumo" then
        return Resumo.linhas({
            ganhos = ganhos,
            avaliar = if para_avaliar ~= nil then ir_para("avaliar") else nil,
            ver_ganhos = ir_para("ganhos"),
            voltar = ir_para("inicio"),
            distancia = distancia_texto,
        })
    elseif nome == "carro" then
        return linhas_carro()
    elseif nome == "avaliacoes" then
        return linhas_avaliacoes()
    elseif nome == "fieis" then
        return linhas_fieis()
    elseif nome == "ganhos" then
        return linhas_ganhos()
    elseif nome == "nivel" then
        return linhas_nivel()
    elseif nome == "preferencias" then
        return linhas_preferencias()
    end
    return linhas_inicio()
end

local function ao_abrir()
    tela_app = if Resumo.novo then "resumo" else "inicio"
    -- Sem imagens, o app ainda serve para entrar e sair do trabalho.
    if not Tela.pronta() and not corrida_ativa() then
        if online then
            ficar_offline()
        else
            ficar_online()
        end
    end
end

local function cartao_da_oferta()
    if not corrida_ativa() or corrida:current_state() ~= "oferta" then
        return nil
    end
    local d = dados_corrida
    return {
        id = d,
        nome = d.passageiro.nome,
        nota = d.passageiro.nota,
        perfil = d.passageiro.perfil,
        selo = if d.passageiro.conhecido ~= nil then d.passageiro.conhecido.selo else nil,
        fiel = d.passageiro.conhecido ~= nil and d.passageiro.conhecido.fiel,
        categoria = d.categoria.nome,
        preco = d.preco,
        busca = distancia_texto(d.busca_m),
        lugar = d.busca.lugar or d.destino.cidade or d.destino.lugar,
        ate = if d.destino.passeio ~= nil then d.destino else nil,
        tarifa = d.tarifa,
        viagem = distancia_texto(d.viagem_m),
        resta = math.ceil(d.resta),
        fracao = d.resta / CONFIG.DURACAO_OFERTA,
    }
end

local function cartao_da_corrida()
    if not corrida_ativa() or corrida:current_state() == "oferta" or tela.objetivo == nil then
        return nil
    end
    local d = dados_corrida
    local etapa = corrida:current_state()
    local titulo, icone = "Destino", "flag"
    local perto = etapa == "viagem" and d.dist ~= nil and d.dist < 200
    if etapa == "busca" or etapa == "embarque" then
        titulo, icone = "Busca", "map-pin"
    elseif d.fugindo then
        titulo, icone = "Fuga", "siren"
    elseif d.passageiro.perfil.assalto then
        titulo = "Esconderijo"
    elseif d.destino.passeio ~= nil then
        icone = d.destino.passeio.icone
    end
    -- O que vale uma notificacao no celular durante a corrida.
    local a = nil
    if tela.objetivo == "Volte para o carro" then
        a = { chave = "fora", titulo = "Volte para o carro", linha = "A corrida vai ser cancelada", repete = true }
    elseif etapa == "busca" then
        a = { chave = "busca", titulo = "Corrida aceita", linha = if d.busca.lugar ~= nil then Idioma.t("Busque %s: %s", d.passageiro.nome, d.busca.lugar) else Idioma.t("Busque %s no ponto marcado", d.passageiro.nome) }
    elseif tela.objetivo == "Busque o passageiro caído" then
        a = { chave = "caiu", titulo = "O passageiro caiu da moto", linha = "Busque o passageiro caído" }
    elseif tela.objetivo == "Pare o carro para o passageiro entrar" then
        a = { chave = "pare", titulo = "Pare o carro", linha = "O passageiro quer entrar" }
    elseif etapa == "viagem" and not d.fugindo and perto then
        a = { chave = "perto", titulo = "Chegando", linha = "Encoste no ponto marcado" }
    elseif etapa == "viagem" and tela.objetivo == "Atrasado" then
        a = { chave = "atrasado", titulo = "Você está atrasado", linha = "Sua nota está caindo" }
    end
    return {
        id = d,
        aviso = a,
        titulo = titulo,
        icone = icone,
        canto = tela.canto,
        linha = tela.objetivo,
        direita = tela.direita,
        detalhe = if etapa == "viagem" and d.destino.passeio ~= nil then d.destino.lugar else nome_com_perfil(d.passageiro),
        detalhe_direita = "$" .. d.preco,
        perto = perto,
    }
end

-- ============================================================================
-- A cada quadro
-- ============================================================================

-- Fora do app, a oferta se aceita tocando a buzina, no botao que o jogador ja usa para ela.
-- A buzina que ja estava tocando quando a oferta chegou nao conta.
local BUZINA = vise.joaat("INPUT_VEH_HORN")
local buzina_presa = true

local function buzinando()
    if chamar("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, BUZINA) == true then
        return true
    end
    local eu = chamar("PLAYER::PLAYER_PED_ID", "->h")
    return eu ~= nil and chamar("PED::_IS_PED_PRESSING_HORN", "h->b", eu) == true
end

local function ler_resposta()
    local e = vise.input
    local sim, nao = e.just_pressed("F6"), e.just_pressed("F5")
    if not corrida_ativa() or corrida:current_state() ~= "oferta" then
        buzina_presa = true
        return
    end
    local agora = buzinando()
    local buzinou = agora and not buzina_presa
    buzina_presa = agora
    if not (sim or nao or buzinou) then
        return
    end
    Tela.som()
    vise.log("rydecar: oferta respondida com " .. (if buzinou then "a buzina" elseif sim then "F6" else "F5"))
    if sim or buzinou then
        aceitar_oferta()
    else
        recusar_oferta()
    end
end

local moto_s = 0

-- Escolhe entre "carro" e "moto" nos textos: vale o veiculo da corrida, o que voce dirige ou o registrado.
local function atualizar_textos(dt)
    moto_s -= dt
    if moto_s > 0 then
        return
    end
    moto_s = 0.5
    local quem = Voz.protagonista()
    if quem ~= nil then
        Idioma.ela = quem == "lucia"
        -- Uma corrida em andamento, e o dinheiro dela, terminam no nome de quem comecou.
        if quem ~= Perfil.dono and not corrida_ativa() and pagamento == nil then
            if online then
                ficar_offline()
            end
            Perfil.carregar(quem)
            vise.log(string.format("rydecar: perfil de %s, %d corridas", quem, corridas))
        end
    end
    local carro = if corrida_ativa() and dados_corrida ~= nil then dados_corrida.carro else carro_dirigido()
    if carro ~= nil and existe(carro) then
        Idioma.moto = eh_moto(carro)
    elseif not corrida_ativa() then
        local ficha = if modelo_registrado ~= nil then ficha_do(modelo_registrado) else nil
        Idioma.moto = ficha ~= nil and ficha.categoria ~= nil and ficha.categoria.moto == true
    end
end

local function atualizar(dt)
    atualizar_textos(dt)
    WorldNav.tick()
    blips:tick()
    elenco:tick(dt)
    aviso.resta = math.max(0, aviso.resta - dt)

    agonia.espera = math.max(0, agonia.espera - dt)
    ler_resposta()
    corrida:tick(dt)
    if corrida_ativa() and corrida:current_state() ~= "oferta" and dados_corrida.passageiro.perfil.assalto then
        cuidar_dos_assaltantes(dados_corrida, dt, corrida:current_state())
    end
    Fuga.tick_soltos(dt)
    Viatura.tick(dt)
    processar_pagamento(dt)
    Voz.tick(dt)

    if online then
        sessao.segundos += dt
    end
    if corrida:is_running() then
        return
    end
    if not online then
        return
    end
    local carro = carro_dirigido()
    if carro ~= nil and carro_permitido(carro) then
        proxima_oferta -= dt
        if proxima_oferta <= 0 then
            criar_oferta(carro)
        end
    end
end

-- Registra os quadros em que o mod demorou: total desde a ultima linha e o pior deles.
local peso = { espera = 0, quadros = 0, corrida = 0, celular = 0 }

local function medir(dt, corrida_ms, celular_ms)
    peso.espera = math.max(0, peso.espera - dt)
    if corrida_ms + celular_ms > 12 then
        peso.quadros += 1
        if corrida_ms + celular_ms > peso.corrida + peso.celular then
            peso.corrida, peso.celular = corrida_ms, celular_ms
        end
    end
    if peso.quadros > 0 and peso.espera <= 0 then
        vise.log(string.format("rydecar: %d quadros pesados, o pior com %.0f ms na corrida e %.0f ms no celular (%s)",
            peso.quadros, peso.corrida, peso.celular, if corrida_ativa() then corrida:current_state() else "sem corrida"))
        peso.espera, peso.quadros, peso.corrida, peso.celular = 10, 0, 0, 0
    end
end

vise.on_tick(function(dt)
    if not vise.native.available() then
        return
    end
    dt = limitar(tonumber(dt) or 0.033, 0, 0.5)
    local t0 = vise.perf.now_ms()
    atualizar(dt)
    local t1 = vise.perf.now_ms()
    Tela.marcar_icone(para_avaliar ~= nil or cartao_da_oferta() ~= nil)
    Tela.tick(dt, {
        online = online,
        oferta = cartao_da_oferta(),
        corrida = cartao_da_corrida(),
        tela = nome_da_tela,
        linhas = linhas_do_app,
        ao_abrir = ao_abrir,
    })
    atualizar_objetivo(dt)
    medir(dt, t1 - t0, vise.perf.now_ms() - t1)
end)

vise.on_unload(function(motivo)
    Viatura.soltar()
    Fuga.fechar_jogo()
    if motivo ~= "shutdown" then
        Voz.encerrar()
        local kits = {}
        for _, pessoa in ipairs({ dados_corrida or {}, dados_corrida ~= nil and dados_corrida.parceiro or nil }) do
            table.insert(kits, pessoa.kit)
        end
        Fuga.encerrar(kits)
        apagar_objetivo()
        Tela.encerrar()
    end
end)

vise.log("rydecar: pronto, abra o Rydeme DRIVER no celular")
