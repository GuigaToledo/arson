# Servidor do Arson

O mundo online do jogo mora numa máquina Linux que fica ligada o tempo todo. Ela roda o próprio jogo, sem tela
(`--servidor`): calcula os monstros, confere tudo o que os jogadores pedem e avisa cada um do que acontece perto dele.
Ninguém precisa hospedar: quem abre o jogo entra direto nele.

Se a máquina estiver desligada, o jogo não para. Depois de 3 minutos sem ela, o primeiro jogador a entrar hospeda o mundo,
como antes. Quando ela volta, toma o lugar e todos entram nela sozinhos em poucos segundos.

O progresso de cada um continua salvo no computador da pessoa. Só o leilão fica guardado no servidor.

## Como as peças se ligam

| Peça | Onde | Para que serve |
|---|---|---|
| Servidor de salas (`servidor/`) | Cloudflare | Apresenta os jogadores ao servidor do jogo. Os dados do jogo não passam por ele. |
| Servidor do jogo (`servidor-jogo/`) | Máquina Ubuntu 24.04, ARM ou x86 | O mundo. |
| Pacote do jogo | Lançamento `pc` do GitHub | O mesmo que os jogadores baixam. O servidor se atualiza por ele. |

## Instalar ou atualizar a máquina

Copie a pasta `servidor-jogo` para a máquina e, dentro dela:

```bash
sudo ./instalar.sh --principal        # o mundo de todos
sudo ./instalar.sh --sala=testes      # ou uma sala separada, para experimentar
```

Pode rodar de novo quando quiser: ele só troca o que mudou.

O lugar de anfitrião é reservado por uma senha que nasce na máquina (`/etc/arson/sinal.token`). O servidor de salas precisa
conhecê-la. De um computador que já tenha acesso aos dois, sem mostrar a senha na tela:

```bash
ssh maquina 'sudo cat /etc/arson/sinal.token' | npx wrangler secret put SERVIDOR_TOKEN     # dentro da pasta servidor/
```

Na nuvem, só duas entradas precisam estar abertas: TCP 22 (administração) e UDP 40000 a 44999 (jogo).

## O comando `arson`

Na máquina, `arson` mostra a lista completa e `arson menu` abre um menu. Os mais usados:

```bash
arson status                      # como está agora
arson jogadores                   # quem está online
arson aviso "Evento às 20h!"      # faixa na tela de todos
arson banir Fulano 7d "motivo"    # 30m, 2h, 7d ou sempre
arson xp 2 1h                     # experiência em dobro por uma hora
arson registro 50                 # o que GMs fizeram, trocas, vendas, expulsões e suspeitas
arson protecao                    # ataques barrados e estado das defesas
```

O jogo não abre porta nenhuma para receber essas ordens: o comando deixa um arquivo numa pasta que só o administrador da
máquina alcança, e o jogo responde ali.

## Game Masters

`arson gm criar NOME` cria a chave de um GM; com `admin` no fim, a de um administrador. A pessoa digita uma vez no chat do
jogo a linha que aparece (`/gm chave NOME:...`). Daí em diante, `/gm` liga e desliga o modo GM, e F2 abre o painel. A aba
Servidor tem jogadores online, expulsar, silenciar, bloquear, presentes, eventos, criaturas, clima e hora.

| Pode | GM | Administrador |
|---|---|---|
| Avisos, expulsar, silenciar | sim | sim |
| Bloquear | até 7 dias | sem limite |
| Curar, levantar, levar um jogador | sim | sim |
| Criaturas de evento, clima, hora, parar monstros | sim | sim |
| Dar ouro, item, nível ou experiência | não | sim |
| Evento de experiência, reiniciar | não | sim |

A chave nunca passa pela internet: o servidor sorteia um número e o jogo devolve a conta feita com ela. Três erros seguidos
expulsam por 30 minutos. `arson gm revogar NOME` tira o acesso na hora.

## Proteções

- **Entrada na máquina:** só com chave SSH, sem senha e sem root. Quem insiste é barrado, cada vez por mais tempo.
- **Jogo isolado:** roda num usuário sem acesso a nada, com o sistema só para leitura. Uma falha nele não alcança a máquina.
- **Mensagens:** cada jogador tem limite de quantidade e tamanho. Só passam campos conhecidos, no tipo certo. Quem insiste cai.
- **Golpes:** o servidor confere distância, nível e ritmo, corta o que passa do possível e anota em `arson suspeitos`.
- **Identidade:** ninguém usa o nome nem a identificação de outro. Quem carimba quem entrou é o servidor de salas.
- **Bloqueios:** valem para a instalação do jogo e para o endereço. O servidor recebe só uma marca do endereço, nunca ele.
- **Atualizações:** o pacote novo só entra se a assinatura conferir. As correções do sistema são instaladas sozinhas.
- **Cópias:** todo dia às 4h30, guardadas por 14 dias em `/var/backups/arson`.

O que ele não protege: como o progresso fica no computador de cada um, quem altera o próprio jogo ainda pode mudar o próprio
personagem. O servidor limita o que essa pessoa consegue fazer com os outros. Para impedir isso de vez, os personagens
precisariam morar no servidor, com conta e senha.

## Testar no computador

Na pasta `godot/` do projeto, com um perfil separado do seu:

```bash
godot --headless --path . -- --servidor --sala=minha-sala --prof       # o servidor
godot --headless --path . -- --rede --sala=minha-sala --teste-servidor # um jogador que prova tudo e diz "SERVTESTE ok"
```
