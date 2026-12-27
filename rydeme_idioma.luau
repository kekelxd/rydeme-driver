--!nonstrict
-- SPDX-License-Identifier: GPL-3.0-only
-- Rydeme DRIVER: idioma do app. O texto em portugues e a chave; as traducoes vem na ordem
-- ingles, espanhol, frances. Quem escreve na tela passa por Idioma.t, entao o resto do mod
-- so trabalha com a frase em portugues. Depois de mudar um texto, gere os atlas (arte/gerar.py).

local Idioma = { codigo = "en", pronto = false }

-- "auto" segue o jogo; ou fixe "pt", "en", "es" ou "fr".
Idioma.AJUSTE = "auto"

-- O jogo devolve o joaat da sigla: "pt" (0xBCC4F740) foi conferido no jogo em portugues.
-- As outras siglas seguem o mesmo padrao, com as variantes de pais. O que sobrar usa ingles.
local DO_JOGO = {}
for codigo, siglas in pairs({
    pt = { "pt", "pt-br", "pt_br" },
    en = { "en", "en-us", "en_us", "en-gb" },
    es = { "es", "es-es", "es_es", "es-mx", "es_mx", "es-419", "mx" },
    fr = { "fr", "fr-fr", "fr_fr", "fr-ca" },
}) do
    for _, sigla in ipairs(siglas) do
        DO_JOGO[vise.joaat(sigla)] = codigo
    end
end
local COLUNA = { en = 1, es = 2, fr = 3 }

local FRASES = {
    -- Inicio e carro
    ["Ficar online"] = { "Go online", "Conectarse", "Se connecter" },
    ["Você está online"] = { "You're online", "Estás en línea", "Vous êtes en ligne" },
    ["Você está offline"] = { "You're offline", "Estás desconectado", "Vous êtes hors ligne" },
    ["Toque para receber corridas"] = { "Tap to get rides", "Toca para recibir viajes", "Touchez pour des courses" },
    ["Procurando passageiros"] = { "Looking for riders", "Buscando pasajeros", "Recherche de clients" },
    ["Voltar"] = { "Back", "Volver", "Retour" },
    ["Voltar para o início"] = { "Back to home", "Volver al inicio", "Retour à l'accueil" },
    ["Registrar moto"] = { "Register bike", "Registrar moto", "Enregistrer une moto" },
    ["Registrar esta moto"] = { "Register this bike", "Registrar esta moto", "Enregistrer cette moto" },
    ["Moto registrada"] = { "Bike registered", "Moto registrada", "Moto enregistrée" },
    ["Moto em uso"] = { "Current bike", "Moto en uso", "Moto en service" },
    ["Registre sua moto primeiro"] = { "Register your bike first", "Primero registra tu moto", "Enregistrez d'abord la moto" },
    ["Esta moto não é a registrada"] = { "This isn't your registered bike", "Esta no es tu moto registrada", "Ce n'est pas la moto déclarée" },
    ["Pare a moto primeiro"] = { "Stop the bike first", "Primero detén la moto", "Arrêtez-vous d'abord" },
    ["Pare a moto para cancelar"] = { "Stop the bike to cancel", "Detén la moto para cancelar", "Arrêtez-vous pour annuler" },
    ["Pare a moto para ele subir"] = { "Stop so the rider can get on", "Detente para que suba", "Arrêtez-vous, il doit monter" },
    ["Pare a moto"] = { "Stop the bike", "Detén la moto", "Arrêtez-vous" },
    ["Volte para a moto"] = { "Get back on the bike", "Vuelve a la moto", "Remontez en moto" },
    ["Você saiu da moto"] = { "You left the bike", "Bajaste de la moto", "Vous avez quitté la moto" },
    ["Sua moto foi destruída"] = { "Your bike was destroyed", "Tu moto fue destruida", "Votre moto est détruite" },
    ["Não há lugar na moto"] = { "No free seat on the bike", "No hay lugar en la moto", "Aucune place sur la moto" },
    ["Categoria Moto"] = { "Motorcycle class", "Categoría Moto", "Catégorie Moto" },
    ["Moto"] = { "Bike", "Moto", "Moto" },
    ["Esta moto não leva passageiro"] = { "This bike has no rear seat", "Esta moto no lleva pasajero", "Cette moto est monoplace" },
    ["Busque o passageiro caído"] = { "Go back for your rider", "Recoge a tu pasajero", "Récupérez votre passager" },
    ["O passageiro caiu da moto"] = { "Your rider fell off", "Tu pasajero se cayó", "Votre passager est tombé" },
    ["O passageiro ficou para trás"] = { "You left your rider behind", "Dejaste atrás al pasajero", "Passager laissé derrière" },
    ["Nunca mais peço com você."] = { "Never riding with you again.", "No viajo más contigo.", "Plus jamais avec vous." },
    ["Registrar carro"] = { "Register car", "Registrar auto", "Enregistrer une auto" },
    ["Registrar este carro"] = { "Register this car", "Registrar este auto", "Enregistrer celle-ci" },
    ["Carro registrado"] = { "Car registered", "Auto registrado", "Auto enregistrée" },
    ["Carro em uso"] = { "Current car", "Auto en uso", "Auto en service" },
    ["Em uso"] = { "In use", "En uso", "Active" },
    ["Obrigatório para trabalhar"] = { "Required to drive", "Obligatorio para trabajar", "Requis pour travailler" },
    ["Pronto para trabalhar"] = { "Ready to drive", "Listo para trabajar", "Prête à rouler" },
    ["Entre em um carro"] = { "Get in a car", "Sube a un auto", "Montez dans une voiture" },
    ["Entre em um carro para ficar online"] = { "Get in a car to go online", "Sube a un auto para conectarte", "Montez en voiture d'abord" },
    ["Entre no carro que quer registrar"] = { "Get in the car to register", "Sube al auto a registrar", "Montez dans l'auto voulue" },
    ["Registre seu carro primeiro"] = { "Register your car first", "Primero registra tu auto", "Enregistrez d'abord l'auto" },
    ["Este carro não é o registrado"] = { "This isn't your registered car", "Este no es tu auto registrado", "Ce n'est pas l'auto déclarée" },
    ["Este veículo não é aceito"] = { "Vehicle not accepted", "Vehículo no aceptado", "Véhicule refusé" },
    ["Reprovado na vistoria"] = { "Inspection failed", "Inspección fallida", "Contrôle raté" },
    ["Conserte a lataria primeiro"] = { "Fix the bodywork first", "Primero repara la carrocería", "Réparez la carrosserie" },
    ["Desconhecido"] = { "Unknown", "Desconocido", "Inconnu" },
    ["Econômico"] = { "Economy", "Económico", "Éco" },
    ["Conforto"] = { "Comfort", "Confort", "Confort" },
    ["Luxo"] = { "Luxury", "Lujo", "Luxe" },
    ["Categoria Econômico"] = { "Economy class", "Categoría Económico", "Catégorie Éco" },
    ["Categoria Conforto"] = { "Comfort class", "Categoría Confort", "Catégorie Confort" },
    ["Categoria Luxo"] = { "Luxury class", "Categoría Lujo", "Catégorie Luxe" },
    ["Tarifa padrão"] = { "Standard fare", "Tarifa estándar", "Tarif normal" },
    ["Tarifa 25% maior"] = { "Fares up 25%", "Tarifa 25% mayor", "Tarif majoré de 25%" },
    ["Tarifa 60% maior"] = { "Fares up 60%", "Tarifa 60% mayor", "Tarif majoré de 60%" },
    ["Passageiros VIP"] = { "VIP riders", "Pasajeros VIP", "Clients VIP" },
    ["Precisa de nota %.1f"] = { "Needs a %.1f rating", "Requiere nota %.1f", "Note de %.1f requise" },
    ["Precisa de nota 4.5"] = { "Needs a 4.5 rating", "Requiere nota 4.5", "Note de 4.5 requise" },
    ["Só em Conforto e Luxo"] = { "Comfort and Luxury only", "Solo Confort y Lujo", "Confort et Luxe seulement" },
    ["Liberados para você"] = { "Unlocked for you", "Disponibles para ti", "Débloqués pour vous" },

    -- Ganhos, nivel e preferencias
    ["Ganhos"] = { "Earnings", "Ganancias", "Gains" },
    ["Ver últimas corridas"] = { "See recent rides", "Ver últimos viajes", "Voir les courses" },
    ["Nesta sessão"] = { "This session", "Esta sesión", "Cette session" },
    ["Sem corridas"] = { "No rides", "Sin viajes", "Aucune course" },
    ["Faça sua primeira corrida"] = { "Do your first ride", "Haz tu primer viaje", "Faites votre 1re course" },
    ["1 corrida"] = { "1 ride", "1 viaje", "1 course" },
    ["%d corridas"] = { "%d rides", "%d viajes", "%d courses" },
    ["Nota %.1f"] = { "Rating %.1f", "Nota %.1f", "Note %.1f" },
    ["Nível %s"] = { "%s level", "Nivel %s", "Niveau %s" },
    ["Bronze"] = { "Bronze", "Bronce", "Bronze" },
    ["Prata"] = { "Silver", "Plata", "Argent" },
    ["Ouro"] = { "Gold", "Oro", "Or" },
    ["Diamante"] = { "Diamond", "Diamante", "Diamant" },
    ["Próximo: %s"] = { "Next: %s", "Siguiente: %s", "Suivant : %s" },
    ["Faltam %s"] = { "%s to go", "Faltan %s", "Encore %s" },
    ["Meta: %d de %d"] = { "Goal: %d of %d", "Meta: %d de %d", "Objectif : %d sur %d" },
    ["%d de %d"] = { "%d of %d", "%d de %d", "%d sur %d" },
    ["Meta de %d corridas"] = { "%d-ride goal", "Meta de %d viajes", "Objectif : %d courses" },
    ["Meta batida"] = { "Goal reached", "Meta cumplida", "Objectif atteint" },
    ["Prêmio por %d corridas"] = { "Bonus for %d rides", "Premio por %d viajes", "Prime pour %d courses" },
    ["Corridas pagam %d%% a mais"] = { "Rides pay %d%% more", "Los viajes pagan %d%% más", "Courses payées %d%% de plus" },
    ["Total de corridas"] = { "Total rides", "Total de viajes", "Total des courses" },
    ["Desde o começo"] = { "All time", "Desde el inicio", "Depuis le début" },
    ["Preferências"] = { "Preferences", "Preferencias", "Préférences" },
    ["Escolher suas corridas"] = { "Choose your rides", "Elige tus viajes", "Choisir vos courses" },
    ["Distância"] = { "Distance", "Distancia", "Distance" },
    ["Tamanho das viagens"] = { "Trip length", "Duración de los viajes", "Longueur des trajets" },
    ["Todas"] = { "All", "Todas", "Toutes" },
    ["Curtas"] = { "Short", "Cortas", "Courtes" },
    ["Longas"] = { "Long", "Largas", "Longues" },
    ["Fugas, 8x ou mais"] = { "Getaways, 8x or more", "Fugas, 8x o más", "Fuites, 8x ou plus" },
    ["Aceitar"] = { "Accept", "Aceptar", "Accepter" },
    ["Recusar"] = { "Decline", "Rechazar", "Refuser" },

    -- Avaliacoes
    ["Avaliações"] = { "Reviews", "Reseñas", "Avis" },
    ["Ver o que disseram"] = { "See what they said", "Mira qué dijeron", "Voir les avis" },
    ["Sem avaliações"] = { "No reviews", "Sin reseñas", "Aucun avis" },
    ["Sem avaliação"] = { "No review", "Sin reseña", "Sans avis" },
    ["Avaliar passageiro"] = { "Rate rider", "Calificar pasajero", "Noter le client" },
    ["Toque para dar uma nota"] = { "Tap to rate", "Toca para calificar", "Touchez pour noter" },
    ["Obrigado pela avaliação"] = { "Thanks for the rating", "Gracias por calificar", "Merci pour la note" },
    ["5 estrelas"] = { "5 stars", "5 estrellas", "5 étoiles" },
    ["4 estrelas"] = { "4 stars", "4 estrellas", "4 étoiles" },
    ["3 estrelas"] = { "3 stars", "3 estrellas", "3 étoiles" },
    ["2 estrelas"] = { "2 stars", "2 estrellas", "2 étoiles" },
    ["1 estrela"] = { "1 star", "1 estrella", "1 étoile" },
    ["Excelente"] = { "Excellent", "Excelente", "Excellent" },
    ["Boa"] = { "Good", "Buena", "Bien" },
    ["Normal"] = { "Okay", "Normal", "Moyen" },
    ["Ruim"] = { "Bad", "Mala", "Mauvais" },
    ["Péssima"] = { "Terrible", "Pésima", "Horrible" },

    -- Oferta e corrida
    ["Nova corrida"] = { "New ride", "Nuevo viaje", "Nouvelle course" },
    ["Nova corrida · $%d"] = { "New ride · $%d", "Nuevo viaje · $%d", "Nouvelle course · $%d" },
    ["Expira em %d s · $%d"] = { "Expires in %d s · $%d", "Expira en %d s · $%d", "Expire dans %d s · $%d" },
    ["Buzine para aceitar"] = { "Honk to accept", "Toca el claxon para aceptar", "Klaxonnez pour accepter" },
    ["Corrida de $%d. Buzine para aceitar"] = { "$%d ride. Honk to accept", "Viaje de $%d. Toca el claxon para aceptar", "Course à $%d. Klaxonnez pour accepter" },
    ["Buzina"] = { "Horn", "Claxon", "Klaxon" },
    ["Espere"] = { "Wait", "Espera", "Attendre" },
    ["Até %s"] = { "To %s", "Hasta %s", "Vers %s" },
    ["Aceitar corrida"] = { "Accept ride", "Aceptar viaje", "Accepter la course" },
    ["Recusar corrida"] = { "Decline ride", "Rechazar viaje", "Refuser la course" },
    ["Cancelar corrida"] = { "Cancel ride", "Cancelar viaje", "Annuler la course" },
    ["Expira em"] = { "Expires in", "Expira en", "Expire dans" },
    ["Aguardar a próxima"] = { "Wait for the next one", "Esperar el siguiente", "Attendre la suivante" },
    ["Pare o carro primeiro"] = { "Stop the car first", "Primero detén el auto", "Arrêtez-vous d'abord" },
    ["Pare o carro para cancelar"] = { "Stop the car to cancel", "Detén el auto para cancelar", "Arrêtez-vous pour annuler" },
    ["Busca"] = { "Pickup", "Recogida", "Départ" },
    ["Viagem"] = { "Trip", "Viaje", "Trajet" },
    ["Destino"] = { "Destination", "Destino", "Destination" },
    ["Fuga"] = { "Getaway", "Fuga", "Fuite" },
    ["Esconderijo"] = { "Hideout", "Escondite", "Planque" },
    ["Prazo"] = { "Time left", "Plazo", "Délai" },
    ["No prazo"] = { "On time", "A tiempo", "À l'heure" },
    ["Atrasado"] = { "Late", "Con retraso", "En retard" },
    ["Sua nota"] = { "Your rating", "Tu nota", "Votre note" },
    ["Nesta corrida"] = { "This ride", "En este viaje", "Cette course" },
    ["Na bolsa"] = { "In the bag", "En la bolsa", "Dans le sac" },
    ["Corra para encher"] = { "Drive fast to fill it", "Corre para llenarla", "Foncez pour le remplir" },
    ["Distância até você"] = { "Distance to you", "Distancia hasta ti", "Distance jusqu'à vous" },
    ["Distância até o destino"] = { "Distance to destination", "Distancia al destino", "Distance restante" },
    ["Passageiro te esperando"] = { "Rider is waiting", "El pasajero te espera", "Le client attend" },
    ["Passageiro entrando"] = { "Rider getting in", "Pasajero subiendo", "Le client monte" },
    ["Passageiro a bordo"] = { "Rider on board", "Pasajero a bordo", "Client à bord" },
    ["Passageiro descendo"] = { "Rider getting out", "Pasajero bajando", "Le client descend" },
    ["Assaltante a bordo"] = { "Robber on board", "Asaltante a bordo", "Braqueur à bord" },
    ["Assaltantes a bordo"] = { "Robbers on board", "Asaltantes a bordo", "Braqueurs à bord" },
    ["Siga até o destino marcado"] = { "Drive to the marked spot", "Ve al destino marcado", "Allez au point indiqué" },
    ["A polícia ainda procura você"] = { "The cops are still looking", "La policía aún te busca", "La police te cherche encore" },
    ["Ela te acha em alguns segundos. Corra!"] = { "They'll find you in seconds. Go!", "Te encuentra en segundos. ¡Corre!", "Elle te trouve dans un instant. Fonce !" },
    ["Primeiro despiste a polícia"] = { "Lose the cops first", "Primero despista a la policía", "Semez d'abord la police" },
    ["Despiste a polícia"] = { "Lose the cops", "Despista a la policía", "Semez la police" },
    ["Corrida aceita, vá até o ponto"] = { "Ride accepted, go to pickup", "Aceptado, ve al punto", "Acceptée, allez au point" },
    ["Corrida aceita"] = { "Ride accepted", "Viaje aceptado", "Course acceptée" },
    ["Busque %s no ponto marcado"] = { "Pick up %s at the marked spot", "Recoge a %s en el punto marcado", "Récupérez %s au point indiqué" },
    ["Busque %s: %s"] = { "Pick up %s: %s", "Recoge a %s: %s", "Récupérez %s : %s" },
    ["Encoste no ponto marcado"] = { "Pull over at the marked spot", "Detente en el punto marcado", "Garez-vous au point indiqué" },
    ["Espere, o passageiro está a caminho"] = { "Wait, your rider is coming", "Espera, el pasajero ya viene", "Attendez, le client arrive" },
    ["Fique parado enquanto entra"] = { "Stay still while they get in", "No te muevas mientras sube", "Ne bougez pas, il monte" },
    ["Pare o carro para o passageiro entrar"] = { "Stop so the rider can get in", "Detente para que suba", "Arrêtez-vous, il doit monter" },
    ["Pare o carro"] = { "Stop the car", "Detén el auto", "Arrêtez-vous" },
    ["O passageiro quer entrar"] = { "Your rider wants to get in", "El pasajero quiere subir", "Le client veut monter" },
    ["Espere o passageiro descer"] = { "Wait for the rider to get out", "Espera a que baje", "Attendez qu'il descende" },
    ["Chegando"] = { "Almost there", "Llegando", "Bientôt arrivé" },
    ["Você está atrasado"] = { "You're late", "Vas con retraso", "Vous êtes en retard" },
    ["Sua nota está caindo"] = { "Your rating is dropping", "Tu nota está bajando", "Votre note baisse" },
    ["Volte para o carro"] = { "Get back in the car", "Vuelve al auto", "Remontez en voiture" },
    ["A corrida vai ser cancelada"] = { "The ride will be canceled", "El viaje se cancelará", "La course sera annulée" },
    ["Corrida concluída"] = { "Ride complete", "Viaje completado", "Course terminée" },
    ["Corrida encerrada"] = { "Ride ended", "Viaje terminado", "Course interrompue" },
    ["Corrida recusada"] = { "Ride declined", "Viaje rechazado", "Course refusée" },
    ["Corrida cancelada"] = { "Ride canceled", "Viaje cancelado", "Course annulée" },
    ["Última corrida"] = { "Last ride", "Último viaje", "Dernière course" },
    ["Pagamento recebido"] = { "Payment received", "Pago recibido", "Paiement reçu" },
    ["Gorjeta de $%d"] = { "$%d tip", "Propina de $%d", "Pourboire de $%d" },
    ["Avaliar"] = { "Rate", "Calificar", "Noter" },
    ["Online"] = { "Online", "En línea", "En ligne" },
    ["O esconderijo aparece depois"] = { "The hideout shows up after", "El escondite aparece después", "La planque apparaît ensuite" },
    ["Esconderijo revelado"] = { "Hideout revealed", "Escondite revelado", "Planque révélée" },
    ["Com gorjeta"] = { "With tip", "Con propina", "Avec pourboire" },
    ["Sem gorjeta"] = { "No tip", "Sin propina", "Sans pourboire" },
    ["O pagamento falhou"] = { "Payment failed", "El pago falló", "Paiement échoué" },
    ["A oferta expirou"] = { "Offer expired", "La oferta expiró", "L'offre a expiré" },
    ["Você saiu do carro"] = { "You left the car", "Saliste del auto", "Vous avez quitté l'auto" },
    ["Você abandonou a corrida"] = { "You abandoned the ride", "Abandonaste el viaje", "Course abandonnée" },
    ["Você morreu"] = { "You died", "Moriste", "Vous êtes mort" },
    ["O carro da corrida sumiu"] = { "Your car is gone", "Tu auto desapareció", "Votre auto a disparu" },
    ["A moto da corrida sumiu"] = { "Your bike is gone", "Tu moto desapareció", "Votre moto a disparu" },
    ["Seu carro foi destruído"] = { "Your car was destroyed", "Tu auto fue destruido", "Votre auto est détruite" },
    ["O passageiro não pode continuar"] = { "The rider can't continue", "El pasajero no puede seguir", "Le client ne peut continuer" },
    ["O passageiro não sobreviveu"] = { "Your rider didn't make it", "El pasajero no sobrevivió", "Le client n'a pas survécu" },
    ["O passageiro cansou de esperar"] = { "The rider got tired of waiting", "El pasajero se cansó", "Le client en a eu assez" },
    ["O passageiro não apareceu"] = { "The rider didn't show up", "El pasajero no apareció", "Le client n'est pas venu" },
    ["O passageiro não conseguiu entrar"] = { "The rider couldn't get in", "El pasajero no pudo subir", "Le client n'a pas pu monter" },
    ["Não há banco livre no carro"] = { "No free seat in the car", "No hay asiento libre", "Aucun siège libre" },
    ["Mensagem do passageiro"] = { "Message from rider", "Mensaje del pasajero", "Message du client" },
    ["Aviso"] = { "Notice", "Aviso", "Avis" },
    ["A tela do celular não ligou"] = { "The phone screen didn't turn on", "La pantalla no encendió", "L'écran ne s'allume pas" },
    ["Guarde o celular e abra de novo"] = { "Put the phone away and retry", "Guarda el celular y reintenta", "Rangez le téléphone, réessayez" },
    ["temporal"] = { "storm", "tormenta", "orage" },
    ["chuva"] = { "rain", "lluvia", "pluie" },
    ["noite"] = { "night", "noche", "nuit" },
    ["pico"] = { "rush hour", "hora pico", "pointe" },
    ["aeroporto"] = { "airport", "aeropuerto", "aéroport" },
    ["escolher"] = { "choose", "elegir", "choisir" },
    ["confirmar"] = { "confirm", "confirmar", "valider" },
    ["sair"] = { "exit", "salir", "quitter" },

    -- Perfis
    ["Viagem normal"] = { "Regular trip", "Viaje normal", "Trajet normal" },
    ["Com pressa, dá boa gorjeta"] = { "In a hurry, tips well", "Con prisa, buena propina", "Pressé, bon pourboire" },
    ["Tranquilo"] = { "Relaxed", "Tranquilo", "Tranquille" },
    ["Quer uma viagem suave"] = { "Wants a smooth trip", "Quiere un viaje suave", "Veut un trajet doux" },
    ["Exige conforto, paga bem"] = { "Wants comfort, pays well", "Exige confort, paga bien", "Exigeant, paie bien" },
    ["Viagem longa"] = { "Long trip", "Viaje largo", "Long trajet" },
    ["Outra cidade, paga 4x"] = { "Another town, pays 4x", "Otra ciudad, paga 4x", "Autre ville, paie 4x" },
    ["Assalto a loja"] = { "Store robbery", "Asalto a tienda", "Braquage" },
    ["Assalto a banco"] = { "Bank robbery", "Asalto a banco", "Gros casse" },
    ["Fuga, paga 8x ou mais"] = { "Getaway, pays 8x or more", "Fuga, paga 8x o más", "Fuite, paie 8x ou plus" },
    ["Fuga, paga 40x ou mais"] = { "Getaway, pays 40x or more", "Fuga, paga 40x o más", "Fuite, paie 40x ou plus" },

    -- Passageiros conhecidos
    ["Já andou com você"] = { "Rode with you before", "Ya viajó contigo", "Déjà monté avec vous" },
    ["Cliente fiel"] = { "Regular", "Cliente fiel", "Client fidèle" },
    ["Cliente fiel, paga 10% mais"] = { "Regular, pays 10% more", "Cliente fiel, paga 10% más", "Fidèle, paie 10 % de plus" },
    ["Clientes fiéis"] = { "Regulars", "Clientes fieles", "Clients fidèles" },
    ["Quem já andou com você"] = { "Who has ridden with you", "Quién ya viajó contigo", "Qui est déjà monté" },
    ["Novo cliente fiel"] = { "New regular", "Nuevo cliente fiel", "Nouveau client fidèle" },
    ["Paga 10% mais e chama sempre"] = { "Pays 10% more, calls often", "Paga 10% más y llama seguido", "Paie 10 % de plus" },
    ["Voltar para avaliações"] = { "Back to reviews", "Volver a reseñas", "Retour aux avis" },
    ["Ninguém ainda"] = { "Nobody yet", "Nadie todavía", "Personne encore" },
    ["3 viagens boas criam um fiel"] = { "3 good trips make a regular", "3 viajes buenos crean uno", "3 bons trajets suffisent" },
    ["Você de novo! Que sorte."] = { "You again! Lucky me.", "¡Tú otra vez! Qué suerte.", "Encore vous ! Quelle chance." },
    ["Opa, meu motorista preferido!"] = { "Hey, my favorite driver!", "¡Ey, mi conductor favorito!", "Mon chauffeur préféré !" },
    ["Hoje sem bater, tá?"] = { "No crashing today, okay?", "Hoy sin chocar, ¿sí?", "Sans accident cette fois ?" },
    ["Vê se desvia do poste hoje."] = { "Try to miss the pole today.", "Hoy esquiva el poste, ¿eh?", "Évitez le poteau, cette fois." },
    ["Vê se chega na hora dessa vez."] = { "Be on time this time, okay?", "A ver si llegas a tiempo.", "Soyez à l'heure, cette fois." },
    ["Hoje sem turismo, hein?"] = { "No sightseeing today, huh?", "Hoy sin turismo, ¿eh?", "Pas de tourisme aujourd'hui !" },
    ["Sem polícia hoje, por favor."] = { "No cops today, please.", "Hoy sin policía, por favor.", "Pas de police aujourd'hui." },
    ["Cadê a viatura? Brincadeira!"] = { "Where's the cop car? Kidding!", "¿Y la patrulla? ¡Es broma!", "Et la police ? Je plaisante !" },
    ["Vou te dar mais uma chance."] = { "I'll give you one more chance.", "Te doy otra oportunidad.", "Je vous laisse une chance." },
    ["Capricha hoje, viu?"] = { "Do it right today, okay?", "Hoy hazlo bien, ¿sí?", "Faites mieux aujourd'hui." },
    ["Com você eu vou tranquilo!"] = { "I feel safe with you!", "¡Contigo voy tranquilo!", "Avec vous, je suis serein !" },
    ["Já falei de você pra geral!"] = { "I told everyone about you!", "¡Le hablé de ti a todos!", "J'ai parlé de vous à tous !" },

    -- Falas durante a corrida
    ["Estou atrasado, pode acelerar!"] = { "I'm late, step on it!", "¡Voy tarde, acelera!", "Je suis en retard, foncez !" },
    ["A viagem é longa, bora!"] = { "Long way to go, let's roll!", "El viaje es largo, ¡vamos!", "La route est longue, allons-y !" },
    ["Dá pra ir mais rápido?"] = { "Can you go any faster?", "¿Puedes ir más rápido?", "On peut accélérer ?" },
    ["Vou perder meu compromisso!"] = { "I'll miss my appointment!", "¡Voy a perder mi cita!", "Je vais rater mon rendez-vous !" },
    ["Isso, continua assim!"] = { "Yes, keep it up!", "¡Eso, sigue así!", "Oui, continuez !" },
    ["Sem pressa, vá com calma."] = { "No rush, take it easy.", "Sin prisa, con calma.", "Rien ne presse, doucement." },
    ["Calma aí, vai devagar!"] = { "Easy there, slow down!", "¡Tranquilo, más despacio!", "Du calme, ralentissez !" },
    ["Que viagem boa!"] = { "What a nice ride!", "¡Qué buen viaje!", "Quel bon trajet !" },
    ["Boa viagem. Cuidado com o carro."] = { "Good trip. Mind the car.", "Buen viaje. Cuida el auto.", "Bonne route. Prudence." },
    ["Mais devagar, por favor."] = { "Slower, please.", "Más despacio, por favor.", "Moins vite, s'il vous plaît." },
    ["Muito confortável, obrigado."] = { "Very comfortable, thank you.", "Muy cómodo, gracias.", "Très confortable, merci." },
    ["Acelera! Eles estão vindo!"] = { "Step on it! They're coming!", "¡Acelera! ¡Ya vienen!", "Fonce ! Ils arrivent !" },
    ["Despistou! Vamos para o esconderijo."] = { "Lost them! To the hideout.", "¡Los perdimos! Al escondite.", "Semés ! À la planque." },
    ["Cuidado! Caiu dinheiro da bolsa!"] = { "Careful! We dropped some cash!", "¡Cuidado! ¡Se cayó dinero!", "Attention ! On perd du fric !" },
    ["Cuidado com essa direção!"] = { "Watch your driving!", "¡Cuidado cómo manejas!", "Attention à la conduite !" },
    ["A polícia está atrás de você?!"] = { "Are the cops after you?!", "¿Te sigue la policía?", "La police vous suit ?!" },
    ["Colaram! Segura firme que eu atiro!"] = { "On our tail! Steady, I'll shoot!", "¡Nos siguen! ¡Firme, yo disparo!", "Ils nous collent ! Je tire !" },
    ["Menos uma viatura na cola!"] = { "One less cop car!", "¡Una patrulla menos!", "Une voiture de flics en moins !" },
    ["Estou morrendo de fome, vamos lá!"] = { "I'm starving, let's go!", "¡Me muero de hambre, vamos!", "Je meurs de faim, allons-y !" },
    ["Hoje é dia de gastar!"] = { "Today is spending day!", "¡Hoy toca gastar!", "Aujourd'hui, je dépense !" },
    ["Tenho horário marcado."] = { "I have an appointment.", "Tengo cita.", "J'ai rendez-vous." },
    ["Dia de treino, bora!"] = { "Gym day, let's go!", "¡Día de gym, vamos!", "Jour de sport, allez !" },
    ["Só quero chegar e descansar."] = { "I just want to get there and rest.", "Solo quiero llegar y descansar.", "Je veux juste me reposer." },
    ["Hoje eu mereço me divertir!"] = { "I deserve some fun today!", "¡Hoy merezco divertirme!", "J'ai bien mérité de m'amuser !" },
    ["Meu voo sai daqui a pouco."] = { "My flight leaves soon.", "Mi vuelo sale pronto.", "Mon vol part bientôt." },

    -- Comentarios nas avaliacoes
    ["Viagem perfeita, recomendo!"] = { "Perfect ride, recommended!", "¡Viaje perfecto, lo recomiendo!", "Trajet parfait, je valide !" },
    ["Motorista muito gentil."] = { "Very kind driver.", "Conductor muy amable.", "Chauffeur très sympa." },
    ["Mandou bem demais, parça!"] = { "Nailed it, homie!", "¡Te luciste, compa!", "T'as géré, mon pote !" },
    ["Brabo no volante, sem caô."] = { "Beast behind the wheel, no cap.", "Un crack al volante, en serio.", "Un boss au volant, sans mentir." },
    ["Que nave! Voltaria fácil."] = { "Sick ride! I'd go again.", "¡Qué nave! Repito seguro.", "Quelle caisse ! Je reviens." },
    ["Suave na nave, nota mil."] = { "Smooth as hell, ten out of ten.", "Suavecito, un diez.", "Tranquille, dix sur dix." },
    ["Chegamos bem, obrigado."] = { "Got there fine, thanks.", "Llegamos bien, gracias.", "Bien arrivés, merci." },
    ["Foi tudo certo."] = { "All good.", "Todo en orden.", "Rien à signaler." },
    ["De boa, sem estresse."] = { "Chill ride, no stress.", "Todo tranqui, sin estrés.", "Tranquille, sans stress." },
    ["Deu bom, valeu!"] = { "It worked out, thanks!", "Salió bien, ¡gracias!", "Ça l'a fait, merci !" },
    ["Firmeza, cheguei inteiro."] = { "Solid, got there in one piece.", "Bien, llegué enterito.", "Nickel, arrivé entier." },
    ["Fiquei com medo no caminho."] = { "I was scared the whole way.", "Pasé miedo en el camino.", "J'ai eu peur tout du long." },
    ["Bate mais que baterista."] = { "Hits more than a drummer.", "Pega más que un baterista.", "Il tape plus qu'un batteur." },
    ["Mano, o poste tava parado!"] = { "Bro, the pole wasn't moving!", "¡Bro, el poste no se movía!", "Frère, le poteau bougeait pas !" },
    ["Quase fui de arrasta pra cima."] = { "Almost met my maker, bro.", "Casi no la cuento, bro.", "J'ai failli y passer, frère." },
    ["Dirige rápido demais."] = { "Drives way too fast.", "Maneja demasiado rápido.", "Il roule beaucoup trop vite." },
    ["Deu ruim, veio até a polícia."] = { "It went south, even cops came.", "Se armó, vino la policía.", "Même les flics ont débarqué." },
    ["Chamou os cana no meu rolê!"] = { "Brought the cops to my ride!", "¡Trajo a la poli a mi viaje!", "Il a ramené les flics !" },
    ["Demorou bastante."] = { "Took quite a while.", "Tardó bastante.", "C'était bien long." },
    ["A pé eu chegava antes, hein."] = { "Walking would've been faster.", "A pie llegaba antes, ¿eh?", "J'allais plus vite à pied." },
    ["Maior rolê pra chegar, credo."] = { "Took the scenic route, ugh.", "Menuda vuelta dio, uf.", "Sacré détour, la vache." },
    ["Nunca mais entro nesse carro."] = { "Never getting in that car again.", "No me subo más a ese auto.", "Plus jamais dans cette auto." },
    ["Comprou a carta, só pode."] = { "Must've bought that license.", "Compró la licencia, seguro.", "Permis acheté, c'est sûr." },
    ["Tá maluco? Que barbeiro!"] = { "You nuts? Awful driver!", "¿Estás loco? ¡Qué peligro!", "T'es fou ? Un vrai danger !" },
    ["Chegou na hora, me salvou!"] = { "On time, you saved me!", "¡A tiempo, me salvaste!", "À l'heure, tu m'as sauvé !" },
    ["Voou baixo, salvou meu trampo!"] = { "Flew here, saved my job!", "¡Voló, salvó mi trabajo!", "Il a volé, mon job est sauvé !" },
    ["Perdi meu compromisso."] = { "I missed my appointment.", "Perdí mi cita.", "J'ai raté mon rendez-vous." },
    ["Meu chefe vai me matar, mano."] = { "My boss will kill me, bro.", "Mi jefe me va a matar, bro.", "Mon patron va me tuer, frère." },
    ["Cruzou o mapa e nem cansei."] = { "Crossed the map, felt great.", "Cruzó el mapa y ni me cansé.", "Toute la carte, sans fatigue." },
    ["Longe pra caramba, valeu!"] = { "Crazy far, thanks!", "¡Lejísimos, gracias!", "Super loin, merci !" },
    ["Viagem tranquila, adorei."] = { "Quiet ride, loved it.", "Viaje tranquilo, me encantó.", "Trajet calme, j'ai adoré." },
    ["Paz total, quase dormi."] = { "So peaceful, I nearly slept.", "Paz total, casi me duermo.", "Trop calme, j'ai failli dormir." },
    ["Corre demais para o meu gosto."] = { "Too fast for my taste.", "Corre mucho para mi gusto.", "Trop rapide à mon goût." },
    ["Calma, piloto! Quase infartei."] = { "Easy, racer! My poor heart.", "¡Calma, piloto! Casi infarto.", "Doucement, pilote ! Mon cœur !" },
    ["Serviço de primeira."] = { "First-class service.", "Servicio de primera.", "Service de première classe." },
    ["Chique demais, meu bem."] = { "So classy, darling.", "Qué elegancia, cariño.", "Quelle classe, mon cher." },
    ["Esperava mais conforto."] = { "Expected more comfort.", "Esperaba más confort.", "J'attendais plus de confort." },
    ["Luxo só no preço, viu?"] = { "Only the price was luxury.", "De lujo, solo el precio.", "Du luxe que dans le prix." },
    ["Que fuga! Você é um piloto."] = { "What a getaway! Real racer.", "¡Qué fuga! Eres un piloto.", "Quelle fuite ! Un vrai pilote." },
    ["Melhor motorista de fuga!"] = { "Best getaway driver ever!", "¡El mejor para las fugas!", "Le meilleur pour les fuites !" },
    ["Dirige igual o mano do Drive!"] = { "Drives like that dude in Drive!", "¡Como el tipo de la peli Drive!", "Comme le mec du film Drive !" },
    ["Sumiu dos cana na maciota."] = { "Lost the cops like nothing.", "Perdió a la poli como si nada.", "Flics semés, trop facile." },
    ["Esse é cria, despistou geral!"] = { "Real one, shook them all!", "¡Un crack, los perdió a todos!", "Il a semé tout le monde !" },
    ["Amassou tudo, mas fugimos."] = { "Wrecked it, but we got away.", "Lo destrozó, pero huimos.", "Tout cabossé, mais on a filé." },
    ["Quase rodamos, vacilão!"] = { "Nearly got busted, man!", "¡Casi nos agarran, compa!", "On a failli se faire choper !" },
    ["Demorou, mas escapamos."] = { "Took a while, but we made it.", "Tardó, pero escapamos.", "C'était long, mais on a filé." },
    ["Suei frio, mas deu bom."] = { "Cold sweat, but we made it.", "Sudé frío, pero salió bien.", "Sueurs froides, mais c'est bon." },
}

-- Texto no idioma atual; o que nao esta na lista (nomes, numeros) volta igual.
-- Com valores, preenche os %s e %d depois de traduzir.
-- De moto, estas frases trocam de palavra antes de traduzir.
local MOTO = {
    ["Registrar carro"] = "Registrar moto",
    ["Registrar este carro"] = "Registrar esta moto",
    ["Carro registrado"] = "Moto registrada",
    ["Carro em uso"] = "Moto em uso",
    ["Registre seu carro primeiro"] = "Registre sua moto primeiro",
    ["Este carro não é o registrado"] = "Esta moto não é a registrada",
    ["Pare o carro primeiro"] = "Pare a moto primeiro",
    ["Pare o carro para cancelar"] = "Pare a moto para cancelar",
    ["Pare o carro para o passageiro entrar"] = "Pare a moto para ele subir",
    ["Pare o carro"] = "Pare a moto",
    ["Volte para o carro"] = "Volte para a moto",
    ["Você saiu do carro"] = "Você saiu da moto",
    ["Seu carro foi destruído"] = "Sua moto foi destruída",
    ["O carro da corrida sumiu"] = "A moto da corrida sumiu",
    ["Não há banco livre no carro"] = "Não há lugar na moto",
}
Idioma.moto = false

-- Com a Lucia, quem fala da motorista concorda com ela. So os idiomas que mudam.
local ELA = {
    ["Você está offline"] = { es = "Estás desconectada" },
    ["Você morreu"] = { fr = "Vous êtes morte" },
    ["Opa, meu motorista preferido!"] = {
        pt = "Opa, minha motorista preferida!", es = "¡Ey, mi conductora favorita!", fr = "Ma conductrice préférée !",
    },
    ["Motorista muito gentil."] = { es = "Conductora muy amable.", fr = "Conductrice très sympa." },
    ["Mandou bem demais, parça!"] = { en = "Nailed it, girl!", fr = "T'as trop bien géré !" },
    ["Brabo no volante, sem caô."] = {
        pt = "Braba no volante, sem caô.", es = "Una crack al volante, en serio.", fr = "Une boss au volant, sans mentir.",
    },
    ["Bate mais que baterista."] = { fr = "Elle tape plus qu'un batteur." },
    ["Dirige rápido demais."] = { fr = "Elle roule beaucoup trop vite." },
    ["Chamou os cana no meu rolê!"] = { fr = "Elle a ramené les flics !" },
    ["Tá maluco? Que barbeiro!"] = {
        pt = "Tá maluca? Que barbeira!", es = "¿Estás loca? ¡Qué peligro!", fr = "T'es folle ? Un vrai danger !",
    },
    ["Voou baixo, salvou meu trampo!"] = { fr = "Elle a volé, mon job est sauvé !" },
    ["Calma, piloto! Quase infartei."] = { pt = "Calma, pilota! Quase infartei." },
    ["Chique demais, meu bem."] = { fr = "Quelle classe, ma chère." },
    ["Que fuga! Você é um piloto."] = {
        pt = "Que fuga! Você é uma pilota.", es = "¡Qué fuga! Eres una piloto.", fr = "Quelle fuite ! Une vraie pilote.",
    },
    ["Melhor motorista de fuga!"] = { es = "¡La mejor para las fugas!", fr = "La meilleure pour les fuites !" },
    ["Esse é cria, despistou geral!"] = {
        pt = "Essa é cria, despistou geral!", es = "¡Una crack, los perdió a todos!", fr = "Elle a semé tout le monde !",
    },
    ["Quase rodamos, vacilão!"] = { pt = "Quase rodamos, vacilona!", en = "Nearly got busted, girl!" },
}
Idioma.ela = false

function Idioma.t(texto, ...)
    if Idioma.moto then
        texto = MOTO[texto] or texto
    end
    local coluna = COLUNA[Idioma.codigo]
    local linha = FRASES[texto]
    local saida = if coluna ~= nil and linha ~= nil then linha[coluna] else texto
    if Idioma.ela and ELA[texto] ~= nil then
        saida = ELA[texto][Idioma.codigo] or saida
    end
    return if select("#", ...) > 0 then string.format(saida, ...) else saida
end

local function definir(codigo, motivo)
    Idioma.codigo = codigo
    Idioma.pronto = true
    vise.storage.set("idioma", codigo)
    vise.log(string.format("rydeme: idioma %s (%s)", codigo, motivo))
end

local ultimo = vise.storage.get("idioma")
if ultimo == "pt" or COLUNA[ultimo] ~= nil then
    Idioma.codigo = ultimo -- ate o jogo responder
end

-- Pergunta o idioma ao jogo uma vez por sessao. Na primeira, uma marca em disco: se o jogo cair
-- nessa hora, o mod nao pergunta mais e fica em ingles, ou no idioma de AJUSTE.
local espera = nil
function Idioma.tick(dt)
    if Idioma.pronto then
        return
    end
    if Idioma.AJUSTE == "pt" or COLUNA[Idioma.AJUSTE] ~= nil then
        definir(Idioma.AJUSTE, "escolhido no arquivo")
        return
    end
    local marca = vise.storage.get("idioma_jogo")
    if espera == nil then
        if marca == "tentando" or marca == "desligado" then
            vise.storage.set("idioma_jogo", "desligado")
            definir(Idioma.codigo, "o jogo caiu ao perguntar")
            return
        elseif vise.native.resolve("LOCALIZATION::GET_CURRENT_LANGUAGE") == nil then
            definir("en", "o jogo nao informa")
            return
        end
        espera = 0
        if marca ~= "ok" then
            vise.storage.set("idioma_jogo", "tentando")
            espera = 1.5 -- tempo para a marca chegar ao disco
        end
    end
    espera -= dt
    if espera > 0 then
        return
    end
    local ok, numero = pcall(vise.native.call, "LOCALIZATION::GET_CURRENT_LANGUAGE", "->u32")
    vise.storage.set("idioma_jogo", "ok")
    definir(if ok then DO_JOGO[numero] or "en" else "en", if ok and type(numero) == "number" then string.format("o jogo respondeu 0x%08X", numero) else "o jogo nao respondeu")
end

return Idioma
