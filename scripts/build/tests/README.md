# Testes dos sistemas (agente 4)

Estes testes rodam os módulos Luau **fora do Roblox**, com um stub mínimo das
APIs (Vector3, Color3, Enum, task, DataStore, Players, Remotes). Eles provam a
lógica pura — dinheiro, validação, save/load, clamp, Enums — sem abrir o Studio.

## Como rodar

Precisa do runtime web do Luau (o binário oficial é x86 e o sandbox é arm64):

```bash
# 1. baixa o runtime (uma vez)
curl -sL -o /tmp/Luau.Web.js \
  https://github.com/luau-lang/luau/releases/download/0.751/Luau.Web.js

# 2. roda o checador de sintaxe em todos os arquivos
node scripts/build/tests/check_syntax.js $(find src -name '*.lua')

# 3. roda os testes de dado + config
node scripts/build/tests/run_luau.js scripts/build/tests/test_dataconfig.lua

# 4. roda os testes de serviço (procurado, assalto, enums)
node scripts/build/tests/run_luau.js scripts/build/tests/test_services.lua
```

`run_luau.js` aceita um arquivo `.lua` e imprime tudo que ele der `print`.

## O que NÃO dá para testar aqui

O que depende do motor do Roblox de verdade: física do carro, `VehicleSeat`,
`ProximityPrompt`, UI, `Humanoid`, `DataStore` real e replicação cliente/servidor.
Isso fica para o teste no Studio (ver `docs/05-plano-de-testes.md`).
