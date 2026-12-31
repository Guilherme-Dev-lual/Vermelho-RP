#!/usr/bin/env node
/**
 * Verifica a sintaxe de todos os scripts do Vermelho RP no runtime oficial
 * do Luau (build web/Emscripten, porque o binário é x86 e o sandbox é arm64).
 *
 * Diferença para o check_luau.py: aquele faz contagem de blocos em Python, que
 * é heurística. Este compila o código de verdade — se o Luau aceita, o Studio
 * aceita. Pega erro que contagem de bloco não pega (vírgula, nome inválido,
 * uso errado de return, string não fechada...).
 *
 * Uso: node scripts/build/tests/check_syntax.js [arquivo...]
 * Sem argumentos, varre src/**\/*.lua.
 */
const fs = require("fs");
const path = require("path");

const RUNTIME = process.env.LUAU_WEB || "/tmp/Luau.Web.js";

if (!fs.existsSync(RUNTIME)) {
  console.error(`runtime do Luau não encontrado em ${RUNTIME}`);
  console.error("baixe com:");
  console.error("  curl -sL -o /tmp/Luau.Web.js \\");
  console.error("    https://github.com/luau-lang/luau/releases/download/0.751/Luau.Web.js");
  process.exit(2);
}

function listar(pasta, saida = []) {
  for (const item of fs.readdirSync(pasta, { withFileTypes: true })) {
    const completo = path.join(pasta, item.name);
    if (item.isDirectory()) {
      listar(completo, saida);
    } else if (item.name.endsWith(".lua")) {
      saida.push(completo);
    }
  }
  return saida;
}

const arquivos = process.argv.length > 2 ? process.argv.slice(2) : listar("src");

if (arquivos.length === 0) {
  console.error("nenhum arquivo .lua encontrado");
  process.exit(2);
}

const codigo = fs.readFileSync(RUNTIME, "utf8");
const Module = new Function("Module", "require", "__dirname", "__filename", codigo + "\nreturn Module;")(
  {},
  require,
  __dirname,
  __filename
);

Module.onRuntimeInitialized = () => {
  let erros = 0;
  const problemas = [];

  for (const arquivo of arquivos) {
    const fonte = fs.readFileSync(arquivo, "utf8");
    let resultado;
    try {
      resultado = Module.ccall(
        "checkScript",
        "string",
        ["string", "number"],
        [fonte, fonte.length]
      );
    } catch (e) {
      problemas.push({ arquivo, msg: `exceção do runtime: ${e}` });
      erros++;
      continue;
    }

    // O checkScript também devolve avisos de lint ("Unknown global"). O código
    // do Roblox usa dezenas de globais do motor (game, workspace, task…), então
    // esses avisos são ruído aqui: só interessam os erros de compilação.
    const linhas = String(resultado || "")
      .split("\n")
      .map((l) => l.trim())
      .filter(Boolean)
      .filter((l) => !/Unknown (global|type|require)/i.test(l))
      .filter((l) => !/^\[string/.test(l) === true ? true : true);

    const reais = linhas.filter(
      (l) =>
        !/Unknown global/i.test(l) &&
        !/Unknown type/i.test(l) &&
        !/"game"|"workspace"|"task"|"script"|"Instance"|"Enum"|"Vector3"/.test(l)
    );

    if (reais.length > 0) {
      problemas.push({ arquivo, msg: reais.join(" | ") });
      erros++;
    }
  }

  for (const p of problemas) {
    console.log(`ERRO ${p.arquivo}: ${p.msg}`);
  }

  console.log(`\nRESUMO: ${arquivos.length} arquivo(s), ${erros} com erro`);
  process.exit(erros > 0 ? 1 : 0);
};
