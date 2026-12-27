--!nonstrict
-- SPDX-License-Identifier: GPL-3.0-only
-- Rydeme DRIVER: tela do app no celular e cartoes de notificacao.
-- Tudo e desenhado no quadro do proprio jogo (sem overlay). Cada frase pronta e uma
-- unica imagem do atlas; so numeros e nomes sao montados letra por letra.

local Idioma = require("rydeme_idioma")

local t = Idioma.t
local Atlas = nil -- textos do idioma do jogo, escolhido em `preparar`

local Tela = {}

Tela.AJUSTE = {
    CARTAO_Y = 150, -- altura dos cartoes, com a tela medindo 1080
    MARGEM = 24, -- distancia da borda direita,
    NOTIFICACAO_DO_CELULAR = true, -- false volta para os nossos cartoes
    BOTOES = "auto", -- auto | xbox | playstation | teclado
}

local NOME_APP = "rydeme_driver"
local DESENHAR = "0x9F47B86CD5A28148" -- GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV
local TEM_TEXTURA = "0x42128CC45D5AE796" -- GRAPHICS::_IS_TEXTURE_IN_DICT
local QUADRO = "0x030EFF3E882056A7" -- MISC::GET_FRAME_COUNT
local RESOLUCAO = "0xB7AE79EB148BBA50" -- GRAPHICS::GET_ACTUAL_SCREEN_RESOLUTION
local FOCO_DESENHO = "0xD72A98A81AAF321E" -- HUD::SET_TEXT_RENDER_ID (0 = tela do jogo)
local ALVO_DO_OBJETO = "0x05DB53CE80F94EE6" -- HUD::_GET_ENTITY_RENDER_TARGET_ID
local CRIAR_ALVO = "0x1C97BB4B57671734" -- GRAPHICS::_ALLOCATE_RENDER_TARGET
local LIBERAR_ALVO = "0xB349B42239365CDF" -- GRAPHICS::_DEALLOCATE_RENDER_TARGET
local LIGAR_ALVO = "0x8322B5196D98C143" -- GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY (objeto, posicao, alvo)
local MODELO_CELULAR = "0xC9C4698B309482AE" -- MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED
local MAO_ESQUERDA = "0xECDA45FE2912BC38" -- ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND
local MAO_DIREITA = "0x562E4C2A72A20A2F" -- ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND
local OBJETO_PERTO = "0xB6C9BC961EBC05DD" -- OBJECT::GET_CLOSEST_OBJECT_OF_TYPE
local SELECIONAR = 0xE15DE0A1 -- "abrir o icone em foco", no menu inicial do celular
local NOTIFICACAO = 0x175D347A -- som de notificacao do celular

local BRANCO = { 255, 255, 255 }
local CLARO = { 214, 214, 226 }
local APAGADO = { 160, 160, 182 }
local MENTA = { 118, 236, 206 }
local FUNDO = { 43, 43, 69 }
local TRILHO = { 112, 112, 138 }
local ROSA = { 243, 111, 168 }
Tela.ROSA = ROSA
Tela.MENTA = MENTA

local LADO, ESCALA = 1, 1
local atlas_chave, atlas_hash = nil, 0
local situacao = "esperando" -- esperando | pronta | falhou
local espera, tentativas = 0, 0
local largura = 1920
local espera_resolucao = 0
local ultimo_quadro = -1
local pecas, pico, falhas = 0, 0, 0

local app_id = nil
local espera_app = 0
local aberto, selecao, abertura = false, 1, 0
local topo, segura_s = 0, 0 -- cartoes que ja rolaram para cima; tempo com a seta apertada
-- Abertura do app: pelo icone, ou pela seta para cima enquanto um aviso nosso esta na tela.
local pedido_s = 0 -- quanto tempo o pedido de abrir ainda vale
local chamou_s = 0 -- quanto tempo a seta para cima ainda abre o app
local cel_antes, fora_s = false, 0
local oferta_vista = nil
local tela_s, moldura_y = 0, nil -- tempo na tela atual; altura da moldura de selecao

local fila = {}
local atual = nil
local celular_s = 0 -- quanto falta para a notificacao da oferta sair do celular
local oferta_avisada, oferta_em_cartao = nil, false
local icone_chave = nil
local entrada = 0 -- animacao do cartao: 0 fora da tela, 1 no lugar
local tipo_cartao = nil

local function nativo(nome, assinatura, ...)
    local ok, r, r2, r3 = pcall(vise.native.call, nome, assinatura, ...)
    if ok then
        return r, r2, r3
    end
    falhas += 1
    if falhas <= 3 then
        vise.log("rydeme: chamada recusada: " .. tostring(r))
    end
    return nil
end

function Tela.pronta()
    return situacao == "pronta"
end

function Tela.aberta()
    return aberto
end

local function celular_aberto()
    local ok, sim = pcall(vise.gameui.phone.is_open)
    return ok and sim == true
end

-- Celular que o personagem segura.
local celular = { espera = 0, objeto = nil, resumo = "" }

-- Tela propria do app: uma imagem nossa ligada ao vidro no lugar da imagem do jogo.
-- Desenhar direto na imagem do jogo nao serve: o menu do celular a limpa a cada quadro.
local vidro = { id = nil, falhou = false, desenhado = false, objeto = nil, original = nil, espera = 0, sem = 0 }

Tela.celular_aberto = celular_aberto

-- Ultimo aparelho usado: apertar uma tecla mostra teclas, mexer no controle mostra botoes.
local BOTOES_CONTROLE = { "A", "B", "X", "Y", "LB", "RB", "LT", "RT", "START", "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT" }
local TECLAS = { "W", "A", "S", "D", "UP", "DOWN", "LEFT", "RIGHT", "RETURN", "BACK", "SPACE", "E", "F5", "F6" }
local ultimo_aparelho = nil

local function ver_aparelho()
    local e = vise.input
    if not e.pad_connected() then
        ultimo_aparelho = nil
        return
    end
    ultimo_aparelho = ultimo_aparelho or "controle"
    for _, eixo in ipairs({ "LX", "LY", "RX", "RY" }) do
        if math.abs(e.pad_axis(eixo)) > 0.4 then
            ultimo_aparelho = "controle"
        end
    end
    for _, b in ipairs(BOTOES_CONTROLE) do
        if e.pad_is_down(b) then
            ultimo_aparelho = "controle"
        end
    end
    for _, tecla in ipairs(TECLAS) do
        if e.is_down(tecla) then
            ultimo_aparelho = "teclado"
        end
    end
end

-- "xbox", "playstation" ou "teclado".
function Tela.aparelho()
    if Tela.AJUSTE.BOTOES ~= "auto" then
        return Tela.AJUSTE.BOTOES
    end
    if ultimo_aparelho == nil then
        ver_aparelho()
    end
    if ultimo_aparelho ~= "controle" then
        return "teclado"
    end
    local tipo = vise.input.pad_type()
    return if tipo == "dualsense" or tipo == "dualshock" then "playstation" else "xbox"
end

local function existe(objeto)
    return objeto ~= nil
        and vise.native.handle_valid(objeto)
        and nativo("ENTITY::DOES_ENTITY_EXIST", "h->b", objeto) == true
end

local function criar_vidro()
    if vidro.id ~= nil then
        return celular.objeto ~= nil
    end
    if vidro.falhou or celular.objeto == nil then
        return false
    end
    -- Esta consulta sempre responde com a tela do jogo, mesmo com a nossa no vidro.
    local original = nativo(ALVO_DO_OBJETO, "h,i32->i32", celular.objeto, 0)
    if type(original) ~= "number" or original <= 0 then
        return false -- a tela do jogo ainda nao ligou
    end
    -- Mesmo tamanho e formato (RGBA8) que o jogo usa para o celular.
    local id = nativo(CRIAR_ALVO, "i32,i32,i32,b->i32", 512, 512, 0x1C, false)
    if type(id) ~= "number" or id <= 0 or id == original then
        vidro.falhou = true
        vise.log("rydeme: o jogo nao deu uma tela propria: " .. tostring(id))
        return false
    end
    vidro.id = id
    vise.log(string.format("rydeme: tela propria %d criada (a do jogo e %d)", id, original))
    return true
end

-- Liga a nossa imagem ao vidro ao abrir e repete sempre, caso o jogo ligue a dele.
local function ligar_vidro(dt)
    local objeto = celular.objeto
    vidro.espera -= dt
    if vidro.objeto == objeto and vidro.espera > 0 then
        return
    end
    vidro.espera = 0.3
    if vidro.objeto ~= objeto or vidro.original == nil then
        vidro.objeto = objeto
        vidro.original = nativo(ALVO_DO_OBJETO, "h,i32->i32", objeto, 0)
        vise.log("rydeme: app no vidro do celular")
    end
    nativo(LIGAR_ALVO, "h,i32,i32->i32", objeto, 0, vidro.id)
end

-- Devolve a tela do jogo, com a mesma chamada que ele usa. Com o celular sendo guardado nao
-- precisa: o jogo liga a dele quando o celular abre de novo.
local function desligar_vidro()
    local original = vidro.original
    if celular_aberto() and type(original) == "number" and original > 0 and existe(vidro.objeto) then
        nativo(LIGAR_ALVO, "h,i32,i32->i32", vidro.objeto, 0, original)
        vidro.objeto = nil
    end
    vidro.desenhado = false
end

-- Com o app aberto, as setas tambem movem o foco no menu do celular, que fica atras.
-- O A nao pode abrir o icone que estiver la: o VISE segura esse toque para nos.
local segurando, foco_inicial = false, nil
local segurar_s, segurar_avisou = 0, false

local function icone_em_foco()
    local ok, s = pcall(vise.gameui.phone.screen_state)
    return if ok and type(s) == "table" then s.focused_tile_id else nil
end

local function segurar_selecao(ligar)
    if segurando == ligar then
        return
    end
    local ok, feito = pcall(vise.gameui.phone.select_watch, SELECIONAR, ligar)
    segurando = ligar and ok and feito == true
    if ligar and not segurando and not segurar_avisou then
        segurar_avisou = true
        vise.log("rydeme: o VISE nao segurou a selecao do celular: " .. tostring(feito))
    end
end

function Tela.fechar()
    if aberto then
        if app_id ~= nil then
            pcall(vise.gameui.phone.overlay_set, app_id, false)
        end
        desligar_vidro()
    end
    aberto = false
    fora_s = 0
    segurar_selecao(false)
end

-- Ao recarregar o mod: devolve a tela do jogo e libera a nossa.
function Tela.encerrar()
    Tela.fechar()
    if vidro.id ~= nil and not existe(vidro.objeto) then
        nativo(LIBERAR_ALVO, "i32->", vidro.id)
        vidro.id = nil
    end
end

function Tela.som()
    if vise.native.resolve("VISE::_PHONE_PLAY_SOUND") ~= nil then
        nativo("VISE::_PHONE_PLAY_SOUND", "u32->b", NOTIFICACAO)
    end
end

-- ============================================================================
-- Desenho
-- ============================================================================

-- As pecas vao para a tela do jogo (unidades de 1080 de altura) ou para o vidro (320 x 560).
local no_vidro = false

-- O vidro clareia a imagem ao exibi-la; aqui as cores entram ja compensadas.
-- As formas do app (cartao, selecao, marca_vidro) saem compensadas do atlas.
local COMPENSAR = {}
for i = 0, 255 do
    local c = i / 255
    COMPENSAR[i] = math.floor((if c <= 0.04045 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4) * 255 + 0.5)
end

local function colocar(x, y, w, h)
    local cx, cy = x + w / 2, y + h / 2
    if no_vidro then
        return cx / 320, cy / 560, w / 320, h / 560
    end
    return cx / largura, cy / 1080, w / largura, h / 1080
end

local function peca(r, x, y, w, h, cor, alfa)
    cor = cor or BRANCO
    pecas += 1
    local nx, ny, nw, nh = colocar(x, y, w, h)
    local vm, vd, az = cor[1], cor[2], cor[3]
    if no_vidro then
        vm, vd, az = COMPENSAR[vm], COMPENSAR[vd], COMPENSAR[az]
    end
    nativo(
        DESENHAR,
        "u64,u32,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->",
        atlas_chave,
        atlas_hash,
        nx,
        ny,
        nw,
        nh,
        0,
        vm,
        vd,
        az,
        math.floor((alfa or 1) * 255 + 0.5),
        r[1] / LADO,
        r[2] / LADO,
        (r[1] + r[3]) / LADO,
        (r[2] + r[4]) / LADO
    )
end

local function forma(nome, x, y)
    local r = Atlas.formas[nome]
    peca(r, x, y, r[3] / ESCALA, r[4] / ESCALA)
end

local function retangulo(x, y, w, h, cor, alfa)
    local r = Atlas.formas.branco
    peca({ r[1] + 2, r[2] + 2, 4, 4 }, x, y, w, h, cor, alfa)
end

local function icone(nome, x, y, tamanho, cor)
    peca(Atlas.icones[nome], x, y, tamanho, tamanho, cor)
end

local function letras(estilo, texto)
    local lista, total = {}, 0
    for c in string.gmatch(texto, "[%z\1-\127\194-\244][\128-\191]*") do
        local g = Atlas.glifos[estilo][c] or Atlas.glifos[estilo]["?"]
        table.insert(lista, { g, total, c })
        total += g[5]
    end
    return lista, total
end

-- Nome comprido de lugar perde o fim para nao bater no numero da direita.
local curtos = {}
local function caber(estilo, frase, direita, espaco)
    frase = t(frase)
    if direita == nil then
        return frase
    end
    local _, ocupa = letras("linha", t(direita))
    espaco = math.floor(espaco - ocupa - 5)
    local chave = estilo .. espaco .. frase
    if curtos[chave] == nil then
        local lista, total = letras(estilo, frase)
        local saida = frase
        if total > espaco then
            saida = ""
            for _, l in ipairs(lista) do
                if l[2] + l[1][5] > espaco - 14 then
                    break
                end
                saida = saida .. l[3]
            end
            saida = string.gsub(saida, "%s+$", "") .. "..."
        end
        curtos[chave] = saida
    end
    return curtos[chave]
end

-- alinhar: nil = esquerda, "d" = direita, "c" = centro. Devolve a largura usada.
local function escrever(estilo, texto, x, y, cor, alinhar)
    texto = t(texto)
    local pronta = Atlas.frases[estilo][texto]
    if pronta ~= nil then
        local x0 = if alinhar == "d" then x - pronta[5] elseif alinhar == "c" then x - pronta[5] / 2 else x
        peca(pronta, x0 - 1, y, pronta[3] / ESCALA, pronta[4] / ESCALA, cor)
        return pronta[5]
    end
    local lista, total = letras(estilo, texto)
    local x0 = if alinhar == "d" then x - total elseif alinhar == "c" then x - total / 2 else x
    for _, l in ipairs(lista) do
        if l[3] ~= " " then
            peca(l[1], x0 + l[2] - 1, y, l[1][3] / ESCALA, l[1][4] / ESCALA, cor)
        end
    end
    return total
end

local function suave(x)
    return 1 - (1 - x) ^ 3
end

-- ============================================================================
-- App: ate cinco cartoes (ou sete compactos) no vidro do celular, no visual do Rydeme
-- ============================================================================

local function mesmo_modelo(objeto, modelo)
    return objeto ~= nil
        and vise.native.handle_valid(objeto)
        and tostring(nativo("ENTITY::GET_ENTITY_MODEL", "h->u64", objeto)) == tostring(modelo)
end

local function achar_celular()
    celular.objeto = nil
    local eu = nativo("PLAYER::PLAYER_PED_ID", "->h")
    if eu == nil or not vise.native.handle_valid(eu) then
        return
    end
    local modelo = nativo(MODELO_CELULAR, "h->u64", eu)
    if modelo == nil or modelo == 0 then
        return
    end
    local onde = "nenhum"
    for nome, funcao in pairs({ esquerda = MAO_ESQUERDA, direita = MAO_DIREITA }) do
        local objeto = nativo(funcao, "h->h", eu)
        if mesmo_modelo(objeto, modelo) then
            celular.objeto, onde = objeto, nome
        end
    end
    if celular.objeto == nil then
        local x, y, z = nativo("ENTITY::GET_ENTITY_COORDS", "h,b->v3", eu, true)
        if type(x) == "number" then
            local objeto = nativo(OBJETO_PERTO, "v3,f32,u64,b,b->h", x, y, z, 2.5, modelo, false, false)
            if mesmo_modelo(objeto, modelo) then
                celular.objeto, onde = objeto, "perto"
            end
        end
    end
    local resumo = string.format("celular: %s, modelo %s", onde, tostring(modelo))
    if resumo ~= celular.resumo then
        celular.resumo = resumo
        vise.log("rydeme: " .. resumo)
    end
end

-- Rodape do app: os botoes do aparelho que esta em uso.
local RODAPE = {
    xbox = {
        { glifos = { "bt_direcional" }, texto = "escolher", cor = BRANCO },
        { glifos = { "bt_a" }, texto = "confirmar", cor = { 140, 220, 100 } },
        { glifos = { "bt_b" }, texto = "sair", cor = { 255, 118, 108 } },
    },
    playstation = {
        { glifos = { "bt_direcional" }, texto = "escolher", cor = BRANCO },
        { glifos = { "bt_cruz" }, texto = "confirmar", cor = { 140, 176, 255 } },
        { glifos = { "bt_circulo" }, texto = "sair", cor = { 255, 118, 108 } },
    },
    teclado = {
        { glifos = { "tc_cima", "tc_baixo" }, texto = "escolher", cor = BRANCO },
        { glifos = { "tc_enter" }, texto = "confirmar", cor = BRANCO },
        { glifos = { "tc_voltar" }, texto = "sair", cor = BRANCO },
    },
}

-- Parte de cima em destaque: titulo, valor grande e, se houver, o circulo de concluido e a barra.
-- Devolve onde comeca a lista de cartoes.
local function desenhar_destaque(d)
    escrever("titulo", d.titulo, 160, 50, BRANCO, "c")
    local y = 76
    if d.feito then
        local cresce = suave(math.min(1, tela_s / 0.3))
        local lado = 76 * (0.6 + 0.4 * cresce)
        peca(Atlas.formas.feito, 160 - lado / 2, 118 - lado / 2, lado, lado)
        y = 158
    end
    local valor = d.valor
    if d.feito then
        valor = math.floor(valor * suave(math.min(1, tela_s / 0.7)) + 0.5) -- o dinheiro sobe ate o total
    end
    escrever("grande", "$" .. valor, 160, y, BRANCO, "c")
    y += 44
    if d.legenda ~= nil then
        escrever("linha", d.legenda, 160, y, CLARO, "c")
        y += 24
    end
    if d.barra ~= nil then
        retangulo(12, y + 4, 296, 5, TRILHO)
        local cheia = math.clamp(d.barra, 0, 1)
        if cheia > 0 then
            retangulo(12, y + 4, 296 * cheia, 5, d.cor or MENTA)
        end
        y += 14
    end
    return y + 10
end

local function desenhar_app(linhas, dt, online)
    if not criar_vidro() then
        vidro.sem += dt
        if vidro.sem > 3 then
            vise.log("rydeme: a tela do celular nao ficou disponivel")
            Tela.fechar()
            Tela.notificar({
                titulo = "Aviso",
                linha = "A tela do celular não ligou",
                detalhe = "Guarde o celular e abra de novo",
                icone = "triangle-alert",
            })
        end
        return
    end
    vidro.sem = 0
    local tx, ty = 0, 0
    nativo(FOCO_DESENHO, "i32->", vidro.id)
    no_vidro = true
    retangulo(tx, ty, 320, 560, FUNDO)
    icone("marca_vidro", tx + 14, ty + 10, 30)
    escrever("titulo", "Rydeme DRIVER", tx + 54, ty + 12, BRANCO)
    if online then
        local usa = escrever("mini", "Online", tx + 296, ty + 16, MENTA, "d")
        retangulo(tx + 296 - usa - 11, ty + 22, 6, 6, MENTA)
    end
    tela_s += dt
    local lista_y = if linhas.destaque ~= nil then desenhar_destaque(linhas.destaque) else 52

    -- A lista maior que a tela rola para o cartao escolhido aparecer sempre.
    local cabem = if linhas.compacto then (516 - lista_y + 6) // 66 else 5
    topo = math.clamp(topo, math.max(0, selecao - cabem), math.max(0, selecao - 1))
    topo = math.min(topo, math.max(0, #linhas - cabem))
    if #linhas > cabem then
        local altura = 506 - lista_y
        retangulo(tx + 314, ty + lista_y, 3, altura, TRILHO)
        retangulo(tx + 314, ty + lista_y + altura * topo / #linhas, 3, altura * cabem / #linhas, MENTA)
    end

    -- A moldura desliza ate o cartao escolhido.
    local alvo_y = if linhas.compacto then ty + lista_y + (selecao - topo - 1) * 66 else ty + 50 + (selecao - topo - 1) * 92
    moldura_y = if moldura_y == nil or math.abs(alvo_y - moldura_y) < 1 then alvo_y
        else moldura_y + (alvo_y - moldura_y) * math.min(1, dt * 24)

    for i = topo + 1, if linhas.compacto then math.min(#linhas, topo + cabem) else 0 do
        local l = linhas[i]
        local cx, cy = tx + 12, ty + lista_y + (i - topo - 1) * 66
        forma("compacto", cx, cy)
        icone(l.icone, cx + 12, cy + 19, 22, MENTA)
        escrever("titulo", caber("titulo", l.titulo, l.direita, 239), cx + 45, cy + 5, BRANCO)
        escrever("linha", caber("linha", l.esquerda, l.detalhe or "", if l.barra ~= nil then 162 else 239), cx + 45, cy + 30, CLARO)
        if l.detalhe ~= nil then
            escrever("linha", l.detalhe, cx + 284, cy + 30, CLARO, "d")
        end
        if l.direita ~= nil then
            escrever("linha", l.direita, cx + 284, cy + 7, l.cor or CLARO, "d")
        end
        if l.barra ~= nil then
            retangulo(cx + 212, cy + 39, 72, 4, TRILHO)
            if l.barra > 0 then
                retangulo(cx + 212, cy + 39, 72 * math.min(1, l.barra), 4, MENTA)
            end
        end
        if i == selecao then
            forma("selecao_compacta", cx - 4, moldura_y - 4)
        end
    end
    for i = topo + 1, if linhas.compacto then 0 else math.min(#linhas, topo + cabem) do
        local l = linhas[i]
        local cx, cy = tx + 12, ty + 50 + (i - topo - 1) * 92
        forma("cartao", cx, cy)
        icone(l.icone, cx + 12, cy + 11, 22, MENTA)
        escrever("titulo", caber("titulo", l.titulo, "", 247), cx + 43, cy + 9, BRANCO)
        escrever("linha", caber("linha", l.esquerda, l.direita, 271), cx + 13, cy + 53, CLARO)
        if l.direita ~= nil then
            escrever("linha", l.direita, cx + 284, cy + 53, CLARO, "d")
        end
        if i == selecao then
            forma("selecao", cx - 4, moldura_y - 4)
        end
    end

    local rodape = ty + 524
    local px = tx + 14
    if atual ~= nil and atual.no_app then
        local frase = atual.resumo or atual.linha
        local _, tamanho = letras("linha", t(frase))
        if tamanho < 274 then -- a frase comprida usa tambem o lugar do icone
            icone(atual.icone or "message-square", px, rodape - 1, 20, ROSA)
            px += 28
        end
        escrever("linha", frase, px, rodape - 2, BRANCO)
    else
        for _, b in ipairs(RODAPE[Tela.aparelho()]) do
            for _, g in ipairs(b.glifos) do
                icone(g, px, rodape - 2, 23, b.cor)
                px += 25
            end
            px += 2 + escrever("mini", b.texto, px + 2, rodape, APAGADO) + 13
        end
    end

    no_vidro = false
    nativo(FOCO_DESENHO, "i32->", 0) -- os cartoes voltam para a tela do jogo
    -- Liga so depois do primeiro desenho, para o vidro nunca mostrar uma imagem vazia.
    if vidro.desenhado then
        ligar_vidro(dt)
    end
    vidro.desenhado = true
end

local function andar(linhas, passo)
    local i = selecao
    for _ = 1, #linhas do
        i = (i - 1 + passo) % #linhas + 1
        if linhas.rola or linhas[i].acao ~= nil then
            selecao = i
            return
        end
    end
end

local assinatura_tela = nil
local titulo_escolhido = nil -- as linhas mudam durante a corrida: a moldura segue a linha, nao o numero
local seta_guardada = nil -- seta apertada enquanto o app ainda abria

local function usar_app(linhas, nome_tela, dt)
    if nome_tela == assinatura_tela and titulo_escolhido ~= nil and (linhas[selecao] == nil or linhas[selecao].titulo ~= titulo_escolhido) then
        for i, l in ipairs(linhas) do
            if l.titulo == titulo_escolhido and (linhas.rola or l.acao ~= nil) then
                selecao = i
                break
            end
        end
    end
    -- Tela nova: comeca no primeiro cartao que faz alguma coisa.
    if nome_tela ~= assinatura_tela or linhas[selecao] == nil or not linhas.rola and linhas[selecao].acao == nil then
        if nome_tela ~= assinatura_tela then
            tela_s, moldura_y = 0, nil
        end
        assinatura_tela = nome_tela
        topo = 0
        selecao = 0
        andar(linhas, 1)
        selecao = math.max(selecao, 1)
    end
    titulo_escolhido = linhas[selecao] ~= nil and linhas[selecao].titulo or nil
    local entrada_ = vise.input
    local anterior = entrada_.pad_just_pressed("DPAD_UP") or entrada_.just_pressed("UP")
    local proximo = entrada_.pad_just_pressed("DPAD_DOWN") or entrada_.just_pressed("DOWN")
    local confirmar = entrada_.pad_just_pressed("A") or entrada_.just_pressed("RETURN")
    local voltar = entrada_.pad_just_pressed("B") or entrada_.just_pressed("BACK")
    if voltar then
        Tela.fechar()
        return
    end
    -- O menu do jogo pode nao estar pronto quando o app abre junto com um aviso: insiste.
    segurar_s -= dt
    if not segurando and segurar_s <= 0 then
        segurar_s = 0.5
        segurar_selecao(true)
    end
    foco_inicial = foco_inicial or icone_em_foco()
    if abertura < 0.6 or not vidro.desenhado then
        -- Nada se escolhe sem a tela ligada, mas a seta nao se perde: vale assim que ela liga.
        -- O primeiro instante fica de fora, porque pode ser o toque que abriu o app.
        if abertura > 0.2 and (anterior or proximo) then
            seta_guardada = if anterior then -1 else 1
        end
        return
    end
    if seta_guardada ~= nil and not (anterior or proximo or confirmar) then
        anterior, proximo = seta_guardada < 0, seta_guardada > 0
    end
    seta_guardada = nil
    if confirmar then
        -- Sem o VISE segurando o toque, o jogo abre o icone em foco: este app sai da frente.
        if not segurando and icone_em_foco() ~= foco_inicial then
            Tela.fechar()
            return
        end
        local l = linhas[selecao]
        if l ~= nil and l.acao ~= nil then
            l.acao()
        end
    elseif anterior then
        andar(linhas, -1)
    elseif proximo then
        andar(linhas, 1)
    end
    -- Na lista comprida, segurar a seta continua descendo ou subindo, e para nas pontas.
    local sobe = entrada_.pad_is_down("DPAD_UP") or entrada_.is_down("UP")
    local desce = entrada_.pad_is_down("DPAD_DOWN") or entrada_.is_down("DOWN")
    segura_s = if linhas.rola and sobe ~= desce then segura_s + dt else 0
    if segura_s > 0.45 then
        segura_s -= 0.1
        selecao = math.clamp(selecao + (if sobe then -1 else 1), 1, #linhas)
    end
    titulo_escolhido = linhas[selecao] ~= nil and linhas[selecao].titulo or nil
end

-- ============================================================================
-- Cartoes: oferta, notificacao e corrida em andamento
-- ============================================================================

-- n = { titulo, linha, direita?, detalhe?, icone?, segundos? }
function Tela.notificar(n)
    n.resta = n.segundos or 6
    if #fila >= 3 then
        table.remove(fila, 1)
    end
    table.insert(fila, n)
end

local function fundo_liso(x, y, h)
    retangulo(x, y, 380, h, { 24, 24, 40 })
    retangulo(x + 1, y + 1, 378, h - 2, FUNDO)
    retangulo(x + 16, y + 40, 348, 1, TRILHO)
end

local function cartao_oferta(o, x, y, controle)
    fundo_liso(x, y, 266)
    icone("marca", x + 14, y + 8, 24)
    escrever("titulo", "Nova corrida", x + 48, y + 8, BRANCO)
    local w0 = escrever("linha", string.format("%d s", o.resta), x + 364, y + 9, APAGADO, "d")
    escrever("linha", o.categoria, x + 352 - w0, y + 9, MENTA, "d")

    icone(o.perfil.icone, x + 16, y + 53, 22, MENTA)
    local fim = x + 48 + escrever("titulo", o.nome, x + 48, y + 51, BRANCO)
    if o.perfil.nome ~= nil then
        escrever("linha", o.perfil.nome, fim + 10, y + 53, MENTA)
    end
    escrever("linha", if o.selo ~= nil then o.selo elseif o.ate ~= nil and o.perfil.nome == nil then t("Até %s", o.ate.lugar) else o.perfil.dica, x + 48, y + 78, CLARO)
    local w = escrever("titulo", string.format("%.1f", o.nota), x + 364, y + 51, BRANCO, "d")
    icone("star", x + 364 - w - 28, y + 53, 22, MENTA)

    escrever("grande", "$" .. o.preco, x + 16, if o.tarifa ~= nil then y + 110 else y + 122, BRANCO)
    if o.tarifa ~= nil then
        escrever("mini", o.tarifa, x + 16, y + 158, MENTA)
    end
    icone("map-pin", x + 190, y + 118, 20, MENTA)
    escrever("linha", "Busca", x + 218, y + 117, CLARO)
    escrever("linha", o.busca, x + 364, y + 117, BRANCO, "d")
    icone(if o.ate ~= nil then o.ate.passeio.icone else "route", x + 190, y + 148, 20, MENTA)
    escrever("linha", "Viagem", x + 218, y + 147, CLARO)
    escrever("linha", o.viagem, x + 364, y + 147, BRANCO, "d")

    retangulo(x + 16, y + 188, 348, 4, { 69, 69, 96 })
    retangulo(x + 16, y + 188, 348 * math.clamp(o.fracao, 0, 1), 4, ROSA)

    retangulo(x + 16, y + 210, 168, 38, { 69, 69, 96 })
    escrever("mini", "Aceitar", x + 27, y + 220, BRANCO)
    escrever("mini", if controle then "Buzina" else "F6", x + 173, y + 220, APAGADO, "d")
    retangulo(x + 196, y + 210, 168, 38, { 69, 69, 96 })
    escrever("mini", "Recusar", x + 207, y + 220, BRANCO)
    escrever("mini", if controle then "Espere" else "F5", x + 353, y + 220, APAGADO, "d")
end

local function cartao_aviso(n, x, y)
    fundo_liso(x, y, 118)
    icone(n.icone or "marca", x + 14, y + 8, 24, if n.icone ~= nil then MENTA else BRANCO)
    escrever("titulo", n.titulo, x + 48, y + 8, BRANCO)
    if n.canto ~= nil then
        escrever("linha", n.canto, x + 364, y + 9, APAGADO, "d")
    end
    escrever("linha", n.linha, x + 16, y + 51, BRANCO)
    if n.direita ~= nil then
        escrever("titulo", n.direita, x + 364, y + 50, BRANCO, "d")
    end
    if n.detalhe ~= nil then
        escrever("linha", n.detalhe, x + 16, y + 81, CLARO)
    end
    if n.detalhe_direita ~= nil then
        escrever("linha", n.detalhe_direita, x + 364, y + 81, CLARO, "d")
    end
end

local function texto(s)
    local b = buffer.create(#s + 1)
    buffer.writestring(b, 0, s)
    return b
end

-- Notificacao do proprio celular do jogo, com o icone do app. Ela so aparece com o
-- celular guardado. Devolve false se o jogo nao aceitar. Os nossos cartoes no topo da
-- tela so existem para versoes do jogo sem essa notificacao.
local function celular_notifica()
    return Tela.AJUSTE.NOTIFICACAO_DO_CELULAR and vise.native.resolve("VISE::_PHONE_NOTIFY") ~= nil
end

-- Um cartao por vez: enquanto o ultimo esta na tela, os outros avisos esperam.
local ocupado = 0

local function notificar_no_celular(titulo, corpo, segundos)
    if not celular_notifica() or icone_chave == nil or celular_aberto() then
        return false
    end
    local id = nativo("VISE::_PHONE_NOTIFY", "u32,buf,buf,buf,u32,u64,u32->u32",
        vise.joaat(NOME_APP), texto("Rydeme DRIVER"), texto(t(titulo)), texto(t(corpo)), 0, icone_chave,
        math.floor(segundos * 1000))
    if type(id) ~= "number" or id <= 0 then
        return false
    end
    ocupado = segundos + 0.3
    chamou_s = segundos + 1
    return true
end

local function aviso_no_celular(n)
    if n.celular ~= nil then
        return notificar_no_celular(n.celular[1], n.celular[2], n.segundos or 6)
    end
    local partes = {}
    for _, p in { n.linha, n.direita or "", n.detalhe or "", n.detalhe_direita or "" } do
        if p ~= "" then
            table.insert(partes, t(p))
        end
    end
    local titulo = if n.canto ~= nil then t(n.titulo) .. " · " .. t(n.canto) else n.titulo
    return notificar_no_celular(titulo, table.concat(partes, " · "), n.segundos or 6)
end

-- A oferta avisa ao chegar e de novo quando esta acabando. O jogo nao deixa retirar uma
-- notificacao, entao ela e curta: respondida a oferta, a ultima some logo.
local PARTE_OFERTA = 7
local FIM_OFERTA = 10
local guia = { corrida = nil, vistos = {} }

-- A corrida so avisa o que e importante, e cada coisa uma vez. `aviso.repete` libera de novo
-- o aviso depois que a situacao passa.
local function corrida_no_celular(c)
    if guia.corrida ~= c.id then
        guia.corrida = c.id
        guia.vistos = {}
    end
    local a = c.aviso
    for chave, repete in pairs(guia.vistos) do
        if repete and (a == nil or a.chave ~= chave) then
            guia.vistos[chave] = nil
        end
    end
    if a == nil or guia.vistos[a.chave] ~= nil or ocupado > 0 or #fila > 0 or celular_aberto() then
        return
    end
    if notificar_no_celular(a.titulo, a.linha, 5) then
        guia.vistos[a.chave] = a.repete == true
    end
end

local function oferta_no_celular(o, controle, primeira)
    local titulo = if primeira
        then t("Nova corrida · $%d", o.preco)
        else t("Expira em %d s · $%d", o.resta, o.preco)
    local nome = if o.perfil.nome ~= nil then o.nome .. " (" .. t(o.perfil.nome) .. ")" else o.nome
    local onde = if o.lugar ~= nil then o.lugar else o.viagem
    return notificar_no_celular(titulo, nome .. " · " .. (if o.fiel then t("Cliente fiel") elseif o.selo ~= nil then t(o.selo) else t("Nota %.1f", o.nota)) .. " · " .. onde .. " · " .. t("Buzine para aceitar"), math.min(PARTE_OFERTA, o.resta))
end

local function desenhar_cartoes(dt, d, controle)
    local so_celular = celular_notifica()
    ocupado = math.max(0, ocupado - dt)
    -- Os cartoes no topo da tela so existem se o jogo nao tiver a notificacao do celular.
    celular_s = if celular_aberto() then 0 else math.max(0, celular_s - dt)
    if d.oferta == nil then
        oferta_avisada = nil
        oferta_em_cartao = false
        celular_s = 0
    elseif not celular_aberto() and not oferta_em_cartao and celular_s <= 0 and ocupado <= 0 then
        local primeira = oferta_avisada ~= d.oferta.id
        if primeira or d.oferta.resta >= 3 then
            oferta_avisada = d.oferta.id
            local foi = oferta_no_celular(d.oferta, controle, primeira)
            oferta_em_cartao = not foi and not so_celular
            celular_s = 1
            if foi then
                -- Falta o lembrete do fim, a nao ser que este ja seja ele.
                celular_s = if d.oferta.resta > FIM_OFERTA then d.oferta.resta - FIM_OFERTA else 99
            end
            if not foi and so_celular then
                oferta_avisada = nil -- o jogo recusou agora: tenta de novo em 1 s
            end
        end
    end
    -- A oferta tem prioridade: o cartao que estava na tela espera a vez dele.
    local oferta_na_tela = d.oferta ~= nil and not aberto
    -- Com o app aberto, o aviso sai no rodape dele. Com o celular aberto em outra coisa,
    -- o aviso espera o celular ser guardado, e um aviso velho e descartado.
    if so_celular and not aberto and not oferta_na_tela then
        for i = #fila, 1, -1 do
            fila[i].espera = (fila[i].espera or 0) + dt
            if fila[i].espera > (fila[i].validade or 30) or fila[i].so_no_app then
                table.remove(fila, i)
            end
        end
    end
    if atual ~= nil and (aberto or not oferta_na_tela) then
        atual.resta -= dt
        if atual.resta <= 0 or (#fila > 0 and atual.segundos_vistos > (if atual.no_celular and not aberto then 0.5 else 2.5)) then
            atual = nil
        else
            atual.segundos_vistos += dt
        end
    end
    if atual == nil and #fila > 0 and (aberto or not so_celular or (ocupado <= 0 and not oferta_na_tela)) then
        local n = fila[1]
        n.no_celular = not aberto and aviso_no_celular(n)
        if aberto or n.no_celular or not so_celular then
            atual = table.remove(fila, 1)
            atual.segundos_vistos = 0
            atual.no_app = aberto
        end
    end

    local tipo = nil
    if oferta_na_tela then
        tipo = if oferta_em_cartao then "oferta" else nil
    elseif atual ~= nil and not atual.no_celular and not atual.no_app and not so_celular then
        tipo = atual
    elseif d.corrida ~= nil and not aberto then
        if so_celular then
            corrida_no_celular(d.corrida)
        else
            tipo = "corrida"
        end
    end
    if tipo ~= tipo_cartao then
        tipo_cartao = tipo
        entrada = 0
    end
    if tipo == nil then
        return
    end
    entrada = math.min(1, entrada + dt / 0.28)
    local x = largura - 380 - Tela.AJUSTE.MARGEM + (1 - suave(entrada)) * 420
    local y = Tela.AJUSTE.CARTAO_Y
    if tipo == "oferta" then
        cartao_oferta(d.oferta, x, y, controle)
    elseif tipo == "corrida" then
        cartao_aviso(d.corrida, x, y)
    else
        cartao_aviso(atual, x, y)
    end
end

-- ============================================================================
-- Preparacao: atlas e icone na tela inicial do celular
-- ============================================================================

local function preparar(dt)
    espera -= dt
    if situacao ~= "esperando" or espera > 0 or not Idioma.pronto then
        return
    end
    espera = 1
    local g = vise.gameui
    if type(g) ~= "table" or not g.available() then
        return
    end
    tentativas += 1
    if atlas_chave == nil then
        Atlas = require("rydeme_atlas_" .. Idioma.codigo)
        LADO, ESCALA = Atlas.lado, Atlas.escala
        local chave, motivo = g.picture_load("rydecar/atlas_" .. Idioma.codigo .. ".png", "rydeme_atlas")
        if type(chave) ~= "string" then
            if tentativas >= 10 then
                situacao = "falhou"
                vise.log("rydeme: atlas nao carregou: " .. tostring(motivo))
            end
            return
        end
        atlas_chave = chave
        atlas_hash = vise.joaat("rydeme_atlas")
    end
    if nativo(TEM_TEXTURA, "u64,u32->b", atlas_chave, atlas_hash) == true then
        situacao = "pronta"
        vise.log("rydeme: tela pronta, desenho no quadro do jogo")
    elseif tentativas >= 20 then
        situacao = "falhou"
        vise.log("rydeme: a imagem carregou, mas o jogo nao a encontra")
    end
end

local function registrar_app(dt)
    espera_app -= dt
    if app_id ~= nil or espera_app > 0 then
        return
    end
    espera_app = 5
    local g = vise.gameui
    if type(g) ~= "table" or not g.available() then
        return
    end
    if icone_chave == nil then
        local chave, motivo = g.picture_load("rydecar/icone.png", "rydeme_driver_icone")
        if type(chave) ~= "string" then
            vise.log("rydeme: icone nao carregou: " .. tostring(motivo))
            espera_app = 30
            return
        end
        icone_chave = chave
    end
    local id, motivo = g.phone.app_add(NOME_APP, "Rydeme DRIVER", icone_chave)
    if type(id) == "number" then
        app_id = id
        vise.log("rydeme: app no celular, numero " .. id)
    else
        vise.log("rydeme: app ainda nao entrou no celular: " .. tostring(motivo))
        espera_app = 30
    end
end

-- Bolinha vermelha no icone (oferta ou avaliacao esperando).
local ponto = false
function Tela.marcar_icone(ligado)
    if app_id ~= nil and ponto ~= ligado then
        ponto = ligado
        pcall(vise.gameui.phone.app_dot, app_id, ligado)
    end
end

-- d = { oferta?, corrida?, tela = nome, linhas = funcao, ao_abrir = funcao }
function Tela.tick(dt, d)
    Idioma.tick(dt)
    preparar(dt)
    registrar_app(dt)
    local cel = celular_aberto()
    chamou_s = math.max(0, chamou_s - dt)
    pedido_s = math.max(0, pedido_s - dt)
    if app_id ~= nil then
        local ok, n = pcall(vise.gameui.phone.app_poll, app_id)
        if ok and type(n) == "number" and n > 0 then
            if situacao ~= "pronta" then
                d.ao_abrir()
            elseif aberto and fora_s == 0 then
                vidro.espera = 0 -- ja esta aberto, mas o jogo pos a tela dele por cima
            else
                pedido_s = 3
            end
        elseif cel and not cel_antes and not aberto and situacao == "pronta"
            and (chamou_s > 0 or (d.oferta ~= nil and oferta_vista ~= d.oferta.id))
        then
            pedido_s = 3
            vise.log("rydeme: celular aberto com aviso na tela, abre o app")
        end
    end
    cel_antes = cel
    -- O aviso e o menu do jogo disputam o celular por um instante: o pedido espera, nao se perde.
    if pedido_s > 0 and cel and situacao == "pronta" then
        Tela.fechar()
        pedido_s, chamou_s, fora_s = 0, 0, 0
        d.ao_abrir()
        aberto = true
        abertura = 0
        assinatura_tela = nil
        titulo_escolhido, seta_guardada = nil, nil
        celular.espera = 0
        celular.objeto = nil
        vidro.sem = 0
        vidro.espera = 0
        vidro.original = nil
        vidro.desenhado = false
        segurar_s = 0.5
        foco_inicial = icone_em_foco()
        segurar_selecao(true)
        pcall(vise.gameui.phone.overlay_set, app_id, true, "Rydeme DRIVER")
    end
    if aberto then
        fora_s = if cel then 0 else fora_s + dt
        if fora_s > 0.25 then
            Tela.fechar()
        elseif d.oferta ~= nil then
            oferta_vista = d.oferta.id
        end
    end
    if situacao ~= "pronta" then
        return
    end

    if aberto then
        abertura = math.min(1, abertura + dt / 0.3)
        celular.espera -= dt
        if celular.espera <= 0 then
            achar_celular()
            celular.espera = if celular.objeto ~= nil then 0.5 else 0.1
        end
        if cel then
            usar_app(d.linhas(), d.tela(), dt)
        end
    end

    -- Um desenho dura um quadro do jogo: dois no mesmo quadro sairiam sobrepostos.
    local quadro = nativo(QUADRO, "->i32")
    if quadro ~= nil and quadro == ultimo_quadro then
        return
    end
    ultimo_quadro = quadro
    espera_resolucao -= dt
    if espera_resolucao <= 0 then
        espera_resolucao = 5
        local bw, bh = buffer.create(8), buffer.create(8)
        nativo(RESOLUCAO, "buf,buf->", bw, bh)
        local w, h = buffer.readi32(bw, 0), buffer.readi32(bh, 0)
        if w >= 320 and h >= 200 and w <= 16384 and h <= 16384 then
            largura = 1080 * w / h
        end
    end
    pecas = 0
    ver_aparelho()
    local controle = Tela.aparelho() ~= "teclado"
    desenhar_cartoes(dt, d, controle)
    if aberto and cel then
        desenhar_app(d.linhas(), dt, d.online)
    end
    if pecas > pico + 20 then
        pico = pecas
        vise.log("rydeme: " .. pecas .. " imagens por quadro")
    end
    if falhas > 200 then
        situacao = "falhou"
        Tela.fechar()
        vise.log("rydeme: desenho desligado por excesso de falhas")
    end
end

return Tela
