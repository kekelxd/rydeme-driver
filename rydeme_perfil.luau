-- SPDX-License-Identifier: GPL-3.0-only
-- Cada protagonista tem o proprio perfil no app: corridas, ganhos, nota, veiculo, clientes e
-- preferencias. O do Jason usa os nomes de sempre, e por isso nada do que ja foi salvo se perde.
local Perfil = { dono = "jason", sessoes = {} }

local function chave(nome)
    return if Perfil.dono == "jason" then nome else nome .. "_" .. Perfil.dono
end

function Perfil.ler(nome)
    return vise.storage.get(chave(nome))
end

function Perfil.gravar(nome, valor)
    vise.storage.set(chave(nome), valor)
end

return Perfil
