<img src="arte/icone-512.png" width="140" alt="Rydeme DRIVER">

# Rydeme DRIVER

**Português** | [English](README.en.md)

Trabalhe como motorista de aplicativo no modo história do GTA VI 1.0.2.1. O mod põe um segundo app no celular do personagem, o **Rydeme DRIVER**; o Rydeme original do jogo continua igual. É escrito em Luau para o [VISE](https://github.com/letilav0/VISE) e funciona somente offline.

**Projeto open source, sob a licença [GNU GPL 3.0](LICENSE).**

## O que o mod faz

- **App de motorista no celular do jogo:** fique online, registre o veículo, veja seus ganhos, avalie passageiros e leia as avaliações.
- **Carros e motos:** quatro categorias (Econômico, Conforto, Luxo e Moto), com tarifas que mudam conforme a categoria.
- **Passageiros diferentes:** uns estão atrasados, outros querem viagem suave, e o VIP exige conforto. O jeito de dirigir decide a sua nota e a gorjeta.
- **Preço dinâmico:** chuva, temporal, noite, horário de pico e ida ao aeroporto aumentam o valor.
- **Passageiros com memória:** quem já andou com você volta, comenta a última viagem e pode virar cliente fiel.
- **Viagens longas:** de vez em quando alguém quer ir para outra cidade e paga 4x a tarifa.
- **Jason e Lucia separados:** cada um tem o próprio veículo, ganhos, nota e avaliações.
- **Lugares de verdade:** cerca de dois terços das corridas comuns terminam em um estabelecimento do mapa.
- **Modo Babydriver:** leve assaltantes mascarados para longe de uma loja ou de um banco, despiste a polícia e chegue ao esconderijo.
- **Quatro idiomas:** português, inglês, espanhol e francês, conforme o idioma do jogo.

## Instalação

1. Instale o [VISE](https://github.com/letilav0/VISE/releases/latest) no seu port: baixe o `VISE-Runner-Bundle-*-windows-x64.zip`, extraia tudo e abra `Install-VISE.cmd`.
2. Abra o jogo uma vez e confira se o `vise.log`, ao lado do `.exe` do port, tem a linha `matched target image: build='1.0.2.1'`.
3. Baixe o `rydeme-driver-*.zip` em [Releases](../../releases/latest) e extraia na pasta do port, a que tem o `.exe` e a pasta `scripts`. Aceite juntar as pastas.
4. Abra o jogo no modo história e abra o celular: **Rydeme DRIVER** aparece como mais um app.

No fim, os arquivos ficam assim:

```text
<pasta do port>/
  scripts/
    rydecar.luau
    lib/rydeme_*.luau
    rydecar/atlas_*.png, icone.png
```

Não use "Download ZIP" do botão Code: ali os arquivos não estão nas pastas certas.
Para remover, apague esses arquivos. O progresso fica em `scripts/.data/rydecar.json`.

## Como atualizar

1. Feche o jogo.
2. Baixe o `rydeme-driver-*.zip` mais novo em [Releases](../../releases/latest).
3. Extraia na mesma pasta do port e aceite substituir os arquivos.

Seu progresso continua: ele fica em `scripts/.data/rydecar.json`, que não vem no ZIP. Se você mudou ajustes dentro dos arquivos `.luau`, anote antes, porque a atualização os substitui.

O mod não avisa quando sai versão nova. Para receber um aviso do GitHub, use **Watch → Custom → Releases** no topo desta página.

## Em quais ports funciona

O mod não depende do port, e sim do VISE. O que foi testado está separado do que só deve funcionar:

| Port | Situação |
|---|---|
| Vodka Continued | testado em jogo com VISE 1.0.1 |
| LARP, CNF-Larp, LarpCity, LARPSLOP, ReVIctory, Vesper, VIctory, Vodka | o VISE informa que foi verificado neles; este mod ainda não |
| LARP More Better, Clancy, Darner e outros que o instalador do VISE reconhece | deve funcionar; ainda não testado |
| Coroq e Kelvaroq | o VISE entra de outro jeito (pacote `VISE-Kelvaroq`); não testado |
| Linux (PengVIn, xmem) | não testado |

Testou em outro port? Conte em Issues, com o `vise.log`. Antes de enviar, apague dele o que mostrar o seu nome de usuário.

## Como usar

1. Entre em um carro ou em uma moto, abra o celular e escolha **Rydeme DRIVER**.
2. Escolha **Ficar online**. Quando a oferta aparecer, aceite ou recuse.
3. Pare no ponto marcado, espere o passageiro entrar e siga até o destino.
4. Depois da corrida, abra o app: o resumo aparece primeiro, com o valor, a gorjeta e o comentário, e dali você avalia o passageiro. Ele continua em **Última corrida**.

| Onde | Controle | Teclado |
|---|---|---|
| App: escolher | Direcional para cima e para baixo | Setas para cima e para baixo |
| App: confirmar | A | Enter |
| App: sair | B | Backspace |
| Oferta: aceitar | tocar a buzina | tocar a buzina ou F6 |
| Oferta: recusar | deixar expirar, ou recusar no app | F5 |

Ficar online, registrar o carro e cancelar a corrida só existem dentro do app.

O app aparece na própria tela do celular do personagem, e a tela normal volta quando ele fecha.

## Registro do carro

O registro é obrigatório para ficar online e vale para o modelo do carro. No app, abra o cartão do carro
para ver a ficha dele ou, dirigindo outro, registrar o novo. A vistoria reprova lataria abaixo de 70%.

| Categoria | Exemplos | Tarifa | Passageiros VIP |
|---|---|---|---|
| Econômico | compactos, sedãs, picapes, vans, clássicos | padrão | não |
| Conforto | SUVs, cupês, esportivos comuns | +25% | sim |
| Luxo | superesportivos e marcas de luxo | +60% | sim, com mais frequência |
| Moto | as 18 motos do jogo que tiverem garupa | padrão | não |

Na moto vai um passageiro só, inclusive nos assaltos. Se ele cair, pare por perto que ele sobe de novo; em 90 s sem ele a corrida acaba.

Ônibus, caminhões, viaturas e quadriciclos não são aceitos. VIP exige nota média 4,5 e lataria acima de 90%.

## Passageiros

| Perfil | O que quer | Efeito |
|---|---|---|
| Atrasado | chegar no prazo, que é menor | gorjeta de 45% no prazo e nenhuma fora dele; atraso pesa o dobro |
| Viagem longa | ir para outra cidade | paga 4x a tarifa normal; prazo folgado; aparece de vez em quando, e nunca com a distância em "Curtas" |
| Tranquilo | viagem suave | reclama acima de 90 km/h; batida pesa mais; prazo folgado |
| VIP | conforto | paga 60% a mais; reclama acima de 119 km/h; batida pesa o dobro |

Na fuga o prazo para. Se ela passar de 12 minutos, ou se a corrida acabar antes, o mod retira as estrelas que criou.

### Passageiros que lembram de você

O mod guarda as últimas 20 pessoas que andaram com você, menos os assaltantes. Até uma em cada quatro corridas é com alguém conhecido, e a última viagem muda a próxima:

| Última viagem | Quando a pessoa volta |
|---|---|
| boa (nota 4.5 ou mais) | a gorjeta aumenta |
| teve batida | bater pesa 50% mais na nota |
| teve atraso | o prazo é 15% menor |
| teve polícia | a polícia pesa 50% mais na nota |

Com 3 viagens boas a pessoa vira **cliente fiel**: paga 10% mais e chama com mais frequência. Depois de duas viagens ruins, ela não chama mais. Quem recebe 1 ou 2 estrelas suas também não volta. A lista fica no app, em **Avaliações → Clientes fiéis**. O rosto pode mudar de uma viagem para outra.

## Jason e Lucia

Cada personagem tem o próprio perfil no app: veículo registrado, corridas, ganhos, nota, avaliações, nível, clientes fiéis e preferências. O perfil muda sozinho quando você troca de personagem, e o app fica offline na troca. Uma corrida em andamento conta para quem começou.

As listas de avaliações, ganhos e clientes rolam com as setas; segurar a seta desce mais rápido. Ficam guardadas as últimas 50 avaliações e as últimas 50 corridas de cada um.

## Idioma

O app segue o idioma do jogo: português, inglês, espanhol ou francês. Outros idiomas usam inglês. A troca vale na próxima vez que o jogo abrir.
Para fixar um, mude `Idioma.AJUSTE` em `rydeme_idioma.luau`; as traduções também ficam lá. Se o jogo cair ao informar o idioma, o mod não pergunta de novo: apague `idioma_jogo` do armazenamento para tentar outra vez.

## Conversa no embarque e na despedida

Ao entrar, o passageiro (ou o assaltante) cumprimenta e o Jason ou a Lucia responde, com as vozes gravadas do jogo. Ao descer, ele agradece ou dá tchau; com nota abaixo de 3, reclama. O jogo sorteia as frases, e as vozes são em inglês.

## Notificações

Os avisos saem na notificação do próprio celular do jogo, com o ícone do app, quando ele está guardado.
Se você abrir o celular (seta para cima) enquanto um aviso está na tela, ou com uma oferta esperando, o app abre direto.
A oferta fica só ali, com um lembrete aos 10 segundos. Durante a corrida, uma notificação sai a cada
etapa, perto da chegada e uma vez por minuto, com distância e prazo. Para ver ao vivo, abra o app. Se o jogo recusar a notificação, o cartão assume. Para usar só os cartões: `NOTIFICACAO_DO_CELULAR = false` em `rydeme_tela.luau`.

## Ajustes

- Preços, distâncias, tempos, categorias e perfis: `CONFIG`, `CATEGORIAS` e `PERFIS`, no começo de `rydecar.luau`.
- Posição dos cartões: `Tela.AJUSTE`, no começo de `rydeme_tela.luau`.
- Lojas e bancos: `arte/lugares.py`, que gera `rydeme_lugares.luau` a partir do catálogo do vise-menu (dados de shyncf-source/gta6-runtime-hashes).
- Categoria de cada modelo: listas em `arte/carros.py`, que gera `rydeme_carros.luau`.
- Comentários das avaliações: `COMENTARIOS`, em `rydecar.luau`.
- Textos e ícones: edite `rydeme_idioma.luau`, `arte/frases.txt` ou `arte/icones.mjs` e, dentro de `arte`, rode
  `npm install lucide-react sharp`, `node icones.mjs _tmp` e `python gerar.py _tmp ../rydecar <dm-sans-latin.woff2>`.

## Tela inicial, nível e preferências

- **Ganhos** abre o resumo da sessão e as cinco últimas corridas.
- **Nível**: Bronze, Prata (10 corridas, +5%), Ouro (30, +10%) e Diamante (75, +15%). O aumento vale no preço de toda corrida.
- **Meta**: a cada 5 corridas concluídas entra um prêmio de $100 junto com o pagamento.
- **Preferências**: distância (todas, curtas ou longas) e se aceita os assaltos do Babydriver.
- Com o app aberto, os avisos aparecem no rodapé dele; com o celular em outra tela, esperam ele ser guardado.
- Nenhuma parada em via com limite acima de 45 mph (`LIMITE_VIA`). Sem rua boa por perto, a oferta espera.

## Preço dinâmico

O preço parte da distância da viagem, da distância até o passageiro, da categoria do carro e do perfil. Por cima, somam:

| Situação | Quanto sobe |
|---|---|
| Chuva | 25% |
| Temporal | 50% |
| Noite (22h às 5h) | 20% |
| Horário de pico (7h às 9h e 17h às 19h) | 15% |
| Ida ao aeroporto | 20% |

A oferta mostra o total e o motivo, como `1.7x temporal, noite`. Assaltos não mudam com isso. Os valores ficam em `CONFIG`, nas linhas `EXTRA_`.

## Estabelecimentos

Cerca de duas em cada três corridas comuns (`CHANCE_LUGAR`) terminam em um lugar de verdade do mapa: restaurantes e bares, lojas, salões e tatuagem, academias, hotéis, lazer e aeroporto. O passageiro desce e anda até a entrada. A lista sai de `arte/lugares.py`.

## Desempenho

A lista de pessoas do mundo custa uns 40 ms por pedido. O mod pede uma por corrida comum e, na fuga, espera cada vez mais entre uma e outra, até 60 segundos. Quadros em que o mod passa de 12 ms aparecem no `vise.log` como `quadros pesados`.

## Modo Babydriver

- **Assalto a loja**: paga 8x, três estrelas. **Assalto a banco**: paga 40x, com mínimo de $4.000 (`minimo`, em `PERFIS`), quatro estrelas, só a partir do nível Prata.
- O ponto de encontro é em frente a uma loja ou um banco de verdade do mapa, até 1,5 km de você (`LUGAR_MAX`). Se não houver banco nessa distância, a busca aumenta para 5, 10 e 20 km (`BANCO_MAIS`). Sem loja por perto, vem outro passageiro.
- Carro de quatro portas leva dois assaltantes; de duas portas, um só. Se o segundo não conseguir entrar, a corrida segue com um.
- São personagens de crime do próprio jogo, sorteados sem repetir os últimos (`MODELOS`, em `rydeme_fuga.luau`): 12 para loja e 6 para banco. Vão sempre de máscara, com a bolsa de dinheiro nas costas, e só entram no carro depois de prontos (até 10 segundos). Se o jogo não criar o sorteado, vem o que sempre funcionou.
- Na loja, atiram do carro com pistola. No banco usam a Wortham W-10, uma metralhadora curta. Se em 3 segundos ela não atirar de dentro do carro, eles trocam para a pistola.
- Quem decide quando você despistou é o próprio jogo. Se for antes de 2 minutos (`FUGA_MIN`), a polícia acha você mais uma vez, 10 segundos depois de um aviso na tela. Na segunda vez, ou depois dos 2 minutos, as estrelas não voltam. O assalto a loja fica no máximo em 3, mesmo se um policial cair. O de banco fica sempre em 4, até você despistar (`estrelas` e `fixas`, em `PERFIS`).
- Uma viatura do mod, com dois policiais, espera perto do local (`VIATURA_NO_LOCAL`) e persegue assim que a fuga começa. O resto da perseguição é da polícia do próprio jogo. Para o mod pôr mais viaturas e mandar reforços, troque `VIATURAS_DO_MOD` para `true`, no começo de `rydecar.luau`.
- Nenhuma viatura é criada a menos de 120 m de você (`LONGE_DE_VOCE`, em `rydeme_viatura.luau`).
- Os assaltantes têm vida infinita do momento em que aparecem até a corrida acabar. O motorista e os outros passageiros têm a vida normal.
- Se mesmo assim o jogo der o passageiro como morto: quem morre no caminho encerra a corrida, sem pagamento nem avaliação. Se morrer logo depois de descer, a corrida é paga, mas ele não avalia e a sua média não muda.
- A bolsa some quando eles sentam, para não atrapalhar os tiros, e volta às costas quando descem no esconderijo (`rydeme_bolsa.luau`). Se o jogo recusar, a corrida segue sem ela.
- Eles alternam a mira: 7 segundos na viatura e 2,5 em quem está dentro dela (`VIATURA_S` e `POLICIAL_S`). A pontaria é 85 de 100 na viatura (`PONTARIA`) e 40 na pessoa (`NO_POLICIAL`), em `rydeme_fuga.luau`. A munição não acaba.
- Policial a menos de 45 m do carro durante a fuga leva tiro dos assaltantes (`PERTO`, `PONTARIA`). A frase de aviso sai uma vez por corrida, quando os tiros começam. Se o jogo ignorar a ordem de atirar, os disparos saem pelo próprio mod. Se um deles cair, a corrida segue com o outro.
- Todo passageiro contorna o carro até a porta certa. Se ela estiver sem acesso, vai direto para o banco; ninguém tira você do volante para passar.
- A polícia vem atrás logo depois do embarque e, depois dos cumprimentos, o rádio do carro liga na estação que já estava; se estiver desligado, sintoniza uma. Depois disso você pode trocar ou desligar.
- Para testar: mude o texto de `TESTE_ASSALTO` em `CONFIG` e toda oferta vira assalto a loja até um embarcar.
- Acima de 80 km/h na fuga o dinheiro da bolsa sobe (8x vira até 16x; 40x vira até 80x), com 45 segundos correndo. Cada minuto de fuga soma mais 10% do preço na loja (`MINUTO_BOLSA`) e 20% no banco (`minuto`). Cada batida tira 8%.
- Os policiais que o mod encontra atiram com pontaria 25 de 100 (`PONTARIA`, em `rydeme_viatura.luau`).
- Primeiro despiste a polícia, depois leve a dupla ao esconderijo. O nome, a distância e a rota do esconderijo só aparecem depois que você despista. Ele é um depósito, garagem, motel ou casa do mapa. Eles descem e correm para lá. Depois de 12 minutos (`FUGA_MAX`) a perseguição acaba sozinha.

## Aceitar a oferta sem abrir o celular

- Toque a buzina para aceitar, no botão que você já usa para ela no jogo. Se ela já estava tocando quando a oferta chegou, solte e toque de novo.
- Para recusar, deixe a oferta expirar ou recuse no app. No teclado, F6 aceita e F5 recusa.
- O rodapé do app mostra botões de Xbox, PlayStation ou teclado conforme o último aparelho usado.

## Limites conhecidos

- Listar as pessoas por perto pode dar uma travada de uns 50 ms. Acontece uma vez na corrida comum e algumas vezes em uma fuga longa.
- A volta da polícia quando você despista cedo e a bolsa reaparecendo no esconderijo ainda não foram confirmadas no jogo.
- O suporte a moto é novo. Cair da moto e subir de novo ainda não foi confirmado no jogo.
- Algumas partes usam funções do jogo que poucos mods testaram. Se o jogo cair duas vezes seguidas enquanto uma delas roda, o mod a desliga.
- Confirmado no jogo: despedida com voz, perfis separados, app no celular do Jason e da Lucia, listas que rolam, passageiros com memória, viagens longas e corridas com a Lucia.

## Licença e créditos

O Rydeme DRIVER é open source, sob a licença [GNU GPL 3.0](LICENSE) (`GPL-3.0-only`). Você pode usar, estudar, modificar e redistribuir o mod. Se distribuir uma versão, modificada ou não, mantenha a mesma licença e os avisos de autoria, e ofereça o código-fonte.

Correções e ideias são bem-vindas em Issues e Pull requests.

Os ícones são do [Lucide](https://lucide.dev), as letras usam DM Sans, e as coordenadas dos lugares vêm de [shyncf-source/gta6-runtime-hashes](https://github.com/shyncf-source/gta6-runtime-hashes), pelo VISE. Os detalhes estão em [TERCEIROS.txt](TERCEIROS.txt).

Projeto de fã, não oficial, sem ligação com a Rockstar Games ou a Take-Two Interactive. Não contém arquivos do jogo; você precisa ter a sua própria cópia.
