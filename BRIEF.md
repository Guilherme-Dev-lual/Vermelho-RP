# BRIEF — Vermelho RP (projeto de roleplay no Roblox)

Leia este arquivo inteiro antes de começar. Ele vale para todos os agentes.

## O projeto

Um jogo de **RP (roleplay)** para Roblox, em português brasileiro, chamado **Vermelho RP**.
Repositório: `Guilherme-Dev-lual/Vermelho-RP` (público, recém-criado).

Ambiente novo: tudo começa do zero. Não existe código anterior.

## Público e tom

- Jogadores brasileiros de 10 a 16 anos, que já jogam RP no Roblox (Brookhaven, Bloxburg,
  Cidade Alta, VIDA).
- O jogo precisa ser **simples de entender em 30 segundos** e **leve** (rodar em celular fraco).
- Estética: cidade brasileira comum — vermelho como cor de identidade, mas sem exagero.

## Estrutura obrigatória do repositório

Todo agente escreve **somente** dentro de `work/vermelho-rp/`, nas pastas abaixo.
Não invente outras pastas. Não escreva fora de `work/vermelho-rp/`.

```
work/vermelho-rp/
  docs/                 documentos de projeto (markdown)
  src/shared/           módulos Luau compartilhados (servidor + cliente)
  src/server/           scripts do servidor
  src/client/           scripts do cliente (LocalScripts)
  assets/meshes/        arquivos .obj e a documentação das meshes
  scripts/build/        scripts Python que constroem o mapa ou geram assets
```

## Regras técnicas

- Linguagem: **Luau** (Luau, não Lua 5.1 puro). Use `task.wait`, `task.spawn`, tipagem leve
  quando ajudar (`--!strict` só onde for seguro), `Instance.new` com parent por último.
- Sincronização pelo **Rojo**. Cada pasta vira uma instância do Studio:
  - `src/client`  → `StarterPlayer > StarterPlayerScripts > Client`
  - `src/server`  → `ServerScriptService > Server`
  - `src/shared`  → `ReplicatedStorage > Shared`
- Nomes de arquivo: `.client.lua` para LocalScript, `.server.lua` para Script, `.lua` para ModuleScript.
- Código em português nos comentários e nas strings que o jogador vê; nomes de variáveis em
  inglês (padrão Roblox), curtos e legíveis.
- **Nunca** use `while true do` sem `task.wait`. Nunca use `wait()`. Nunca confie em dado do
  cliente para dinheiro, dano ou permissão — valide no servidor.
- Não use RemoteEvent criado em runtime: declare em `ReplicatedStorage` via script de setup ou
  em `src/shared/Remotes.lua`.

## O que cada agente entrega

Cada agente tem um número e uma pasta alvo. Entregue arquivos reais, não esboço.

1. **Pesquisador** → `docs/01-pesquisa-tipos-rp.md`
2. **Meshes 3D** → `assets/meshes/` (arquivos .obj gerados por script + doc)
3. **Builder** → `docs/03-planta-do-mapa.md` + `src/server/BuildMap.server.lua`
4. **Scripter** → `src/server/`, `src/client/`, `src/shared/` (sistemas jogáveis)
5. **Testador** → `docs/05-plano-de-testes.md` + `scripts/build/test_map.py` (validador)

## Conflito de arquivos

Não edite arquivo de outro agente. Se precisar de algo que o outro deveria ter feito, crie um
arquivo próprio com o seu número no nome, por exemplo `docs/04-nota-sobre-meshes.md`, e diga isso
no relatório final.

## Relatório final

Termine com um resumo curto (até 15 linhas): arquivos que criou (caminho completo), decisões
tomadas, o que ficou pendente e o que outro agente precisa saber.
