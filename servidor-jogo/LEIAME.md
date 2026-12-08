# Servidor dedicado do Arson

O jogo rodando sem tela (`--servidor`) vira o anfitrião fixo do mundo online. Assim nenhum jogador
precisa hospedar: todos entram nele. Se o servidor estiver desligado, tudo volta a funcionar como antes
(o primeiro jogador a entrar hospeda); quando o servidor liga, esse jogador passa o mundo para ele na hora e todos se reconectam no servidor em poucos segundos.

- O personagem do servidor fica invisível na vila, não é alvo e não divide experiência.
- O progresso de cada jogador continua salvo no aparelho dele.
- Usa uns 600 MB de memória (sem tela, as imagens do jogo nem são carregadas): cabe na máquina grátis de 1 GB da Oracle.
- O script reinicia o servidor sozinho quando o site publica versão nova.

## No seu computador (Windows)

Rode `servidor-jogo\rodar.ps1` (botão direito > Executar com o PowerShell) e deixe a janela aberta.
O personagem do servidor usa um perfil separado, longe dos seus personagens.

## Numa máquina Linux (nuvem)

```bash
sudo useradd -m arson && sudo -iu arson
git clone https://github.com/GuigaToledo/arson.git
mkdir godot && cd godot
curl -LO https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip
unzip Godot_v4.4.1-stable_linux.x86_64.zip && mv Godot_v4.4.1-stable_linux.x86_64 godot
exit
sudo cp /home/arson/arson/servidor-jogo/arson.service /etc/systemd/system/
sudo systemctl enable --now arson
journalctl -u arson -f   # acompanhar
```

O servidor imprime a cada 30 s: estado, quantos jogadores, monstros vivos e memória.

Teste em sala separada: `SALA=teste ./servidor-jogo/rodar.sh` e abra o jogo com `?sala=teste`.
