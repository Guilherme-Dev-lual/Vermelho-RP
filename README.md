# Vermelho RP

Cidade vermelha, duas escolhas: **farda ou máscara**.

Projeto de roleplay (RP) brasileiro para Roblox. O jogador vive uma vida normal na cidade — trabalha, compra, dirige — e escolhe o outro lado: entrar para a polícia ou para a facção. O conflito entre os dois lados é o motor do jogo.

> Estado: **MVP em construção.** O repositório tem o projeto completo em código e documento; falta a publicação no Roblox.

## O que tem aqui

| Pasta | Conteúdo |
| --- | --- |
| `docs/` | Pesquisa de tipos de RP, planta do mapa, arquitetura dos sistemas, plano de testes |
| `src/shared/` | Módulos usados pelo servidor e pelo cliente (`GameConfig`, `Remotes`, `Enums`, `Util`) |
| `src/server/` | Serviços do servidor: dados, lados, empregos, veículos, roubo, procurado, polícia e o builder do mapa |
| `src/client/` | Interface: HUD, escolha de lado, empregos, loja de carros, roubo, comandos |
| `assets/meshes/` | Malhas 3D geradas por script (`.obj`) e a documentação de cada uma |
| `scripts/build/` | Geradores de mesh e o verificador estático de Luau |

## Por onde começar

1. **Entender o jogo** → [`CONCEITO.md`](CONCEITO.md)
2. **Ver a pesquisa que decidiu o gênero** → [`docs/01-pesquisa-tipos-rp.md`](docs/01-pesquisa-tipos-rp.md)
3. **Ver a planta da cidade** → [`docs/03-planta-do-mapa.md`](docs/03-planta-do-mapa.md)
4. **Entender o código** → [`docs/04-arquitetura.md`](docs/04-arquitetura.md)
5. **Testar no Studio** → [`docs/05-plano-de-testes.md`](docs/05-plano-de-testes.md)

## Jeito mais rápido: abrir o arquivo pronto

O jogo já vem montado em **`Vermelho-RP.rbxlx`** (194 KB), na **raiz deste
repositório**. Baixe, dê dois cliques e ele abre no Studio com todos os scripts
no lugar — sem instalar Rojo nem nada.

Link direto para baixar:
<https://github.com/Guilherme-Dev-lual/Vermelho-RP/raw/main/Vermelho-RP.rbxlx>

Antes de apertar Play, ligue o save: **Home → Game Settings → Security →
Enable Studio Access to API Services**.

O guia passo a passo com imagens é o PDF que acompanha esta entrega no chat.

## Rodar pelo Rojo (para editar o código)

O projeto também sincroniza pelo **Rojo**: a pasta `src/` vira as instâncias do Studio.

```bash
git clone https://github.com/Guilherme-Dev-lual/Vermelho-RP.git
cd Vermelho-RP

# instala o plugin do Rojo no Studio (uma vez)
rojo plugin install

# sobe o servidor de sync
rojo serve
```

No Studio, com um place vazio aberto: aba **Rojo** → **Connect**. Depois aperte **Play**, o mapa se constrói sozinho e a tela de escolha de lado aparece.

Para o `DataStore` funcionar no Studio: **Game Settings** → **Security** → ligar **Enable Studio Access to API Services**. Sem isso, o progresso não salva (o jogo avisa no Output e continua rodando).

## Requisitos

- Roblox Studio
- [Rojo](https://rojo.space/docs/) 7.x
- Python 3.10+ (só para os geradores de mesh e o verificador)
- VS Code com a extensão `rojo-rbx.vscode-rojo` (opcional, mas facilita)

## Verificar o código

Duas camadas, e as duas rodam sem o Studio:

```bash
# 1. sintaxe de verdade: compila cada script no runtime oficial do Luau
curl -sL -o /tmp/Luau.Web.js \
  https://github.com/luau-lang/luau/releases/download/0.751/Luau.Web.js
node scripts/build/tests/check_syntax.js

# 2. regras do projeto (blocos, wait() proibido, cliente no servidor)
python scripts/build/check_luau.py

# 3. a lógica dos sistemas, com stub das APIs do Roblox
node scripts/build/tests/run_luau.js scripts/build/tests/test_dataconfig.lua
node scripts/build/tests/run_luau.js scripts/build/tests/test_services.lua
```

O `check_syntax.js` é o que importa para "vai abrir no Studio ou não": ele compila
no mesmo compilador que o Roblox usa. O `check_luau.py` é heurístico e pega coisa
que compila mas quebra na execução.

Resultado atual: **22 arquivos, 0 erro** · **2 suítes de teste passando**.

## Gerar as malhas

```bash
python scripts/build/gen_vehicles.py
python scripts/build/gen_city_props.py
python scripts/build/gen_buildings.py
python scripts/build/gen_characters.py
```

Os `.obj` são gravados em `assets/meshes/`. A escala é **1 stud = 1 unidade**.

## Escopo do MVP

Entra: mapa de 1.200 × 1.200 studs, escolha de lado, 3 empregos, loja de 3 carros, roubo e entrega, sistema de procurado, abordagem policial, HUD e salvamento.

Não entra (fica para depois): casa própria, família, celular, armas com combate complexo, empregos avançados, anti-cheat elaborado.

## Como foi produzido

Cinco frentes de trabalho em paralelo: pesquisa de gênero, malhas 3D, construção do mapa, programação dos sistemas e revisão/QA. Cada uma escreveu só na sua pasta, e os pontos de contato estão nos documentos de `docs/`.
