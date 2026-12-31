#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""check_luau.py — verificador estatico dos scripts Luau do Vermelho RP.

Nao usa nenhuma dependencia externa (so a biblioteca padrao), porque o ambiente
de build nao tem `lua`, `luajit` nem `luac` instalados. O tokenizador aqui
respeita comentarios de linha (`--`), comentarios longos (`--[[ ]]`,
`--[==[ ]==]`), strings curtas (`"..."`, `'...'` com escape) e strings longas
(`[[ ]]`, `[==[ ]==]`).

O que ele verifica:
  1. balanceamento de blocos (function/end, if/end, for/end, while/end,
     do/end, repeat/until) com pilha, apontando a linha de abertura;
  2. balanceamento de parenteses, colchetes e chaves;
  3. uso de `wait(` / `wait()` puro (proibido pelo BRIEF: usar `task.wait`);
  4. `while true do` sem `task.wait` nem `task.spawn` nas 10 linhas seguintes;
  5. `Instance.new("Part"/"MeshPart"/...)` sem `Anchored` nas 15 linhas seguintes;
  6. `print(` em arquivo de cliente (aviso: sobra de debug);
  7. `game.Players.LocalPlayer` em src/server (erro grave);
  8. `require(... :GetService ...)` em src/client (aviso de performance);
  9. `Instance.new("RemoteEvent"/"RemoteFunction")` em runtime (proibido pelo BRIEF).

Formato da saida, uma linha por achado:
    ARQUIVO: linha — [SEVERIDADE] mensagem

Codigo de saida: 1 se houver pelo menos um ERRO; 0 caso contrario.

Uso:
    python3 scripts/build/check_luau.py            # varre ./src
    python3 scripts/build/check_luau.py src        # varre ./src
    python3 scripts/build/check_luau.py caminho/a caminho/b
"""

from __future__ import print_function

import os
import re
import sys

# ---------------------------------------------------------------------------
# Tokenizador
# ---------------------------------------------------------------------------

MULTI_OPS = (
    "...", "..=", "//=", "<<=", ">>=", "==", "~=", "<=", ">=", "::",
    "+=", "-=", "*=", "/=", "//", "..", "->",
)

# classes que precisam de Anchored para nao cair / virar fisica instavel
PART_CLASSES = (
    "Part", "WedgePart", "CornerWedgePart", "MeshPart", "TrussPart",
    "UnionOperation", "NegateOperation", "PartOperation", "SpawnLocation",
    "Seat", "VehicleSeat",
)


def _long_bracket_level(src, i):
    """Se src[i:] comeca um [[ / [=[ / [==[ -> devolve o nivel; senao None."""
    if i >= len(src) or src[i] != "[":
        return None
    j = i + 1
    while j < len(src) and src[j] == "=":
        j += 1
    if j < len(src) and src[j] == "[":
        return j - i - 1
    return None


def _long_bracket_end(src, i, level):
    """Indice logo depois do fechamento ]] / ]=] da long bracket aberta em i."""
    close = "]" + ("=" * level) + "]"
    k = src.find(close, i)
    if k == -1:
        return len(src)
    return k + len(close)


def tokenize(src):
    """Devolve (tokens, comment_spans).

    tokens: lista de (texto, linha, tipo) com tipo em ('ident','num','str','op').
    comment_spans: lista de (inicio, fim) dos comentarios, para poder apagar
    os comentarios do texto e rodar checagens por regex sem falso positivo.
    """
    tokens = []
    comment_spans = []
    i = 0
    n = len(src)
    line = 1

    while i < n:
        c = src[i]

        if c == "\n":
            line += 1
            i += 1
            continue
        if c in " \t\r\f\v":
            i += 1
            continue

        # comentario de linha ou longo
        if c == "-" and src.startswith("--", i):
            j = i + 2
            level = _long_bracket_level(src, j)
            if level is not None:
                end = _long_bracket_end(src, j, level)
                line += src.count("\n", i, end)
                comment_spans.append((i, end))
                i = end
                continue
            while i < n and src[i] != "\n":
                i += 1
            comment_spans.append((j - 2, i))
            continue

        # string longa [[ ]]
        level = _long_bracket_level(src, i)
        if level is not None:
            end = _long_bracket_end(src, i, level)
            text = src[i:end]
            tokens.append(("[[str]]", line, "str"))
            line += text.count("\n")
            i = end
            continue

        # string curta "..." ou '...'
        if c in "\"'":
            quote = c
            j = i + 1
            while j < n:
                if src[j] == "\\":
                    j += 2
                    continue
                if src[j] == quote:
                    j += 1
                    break
                if src[j] == "\n":
                    break
                j += 1
            text = src[i:j]
            tokens.append((text, line, "str"))
            line += text.count("\n")
            i = j
            continue

        # numero
        if c.isdigit():
            j = i
            while j < n:
                ch = src[j]
                if ch.isalnum() or ch == "_":
                    j += 1
                elif ch == ".":
                    if src.startswith("..", j):
                        break
                    j += 1
                else:
                    break
            tokens.append((src[i:j], line, "num"))
            i = j
            continue

        # identificador / palavra-chave
        if c.isalpha() or c == "_":
            j = i
            while j < n and (src[j].isalnum() or src[j] == "_"):
                j += 1
            tokens.append((src[i:j], line, "ident"))
            i = j
            continue

        # operador conhecido (maior primeiro)
        matched = None
        for op in MULTI_OPS:
            if src.startswith(op, i):
                matched = op
                break
        if matched is not None:
            tokens.append((matched, line, "op"))
            i += len(matched)
            continue

        tokens.append((c, line, "op"))
        i += 1

    return tokens, comment_spans


def strip_comments(src, comment_spans):
    """Troca os comentarios por espacos, preservando \n e o numero de linhas."""
    if not comment_spans:
        return src
    out = list(src)
    for start, end in comment_spans:
        for k in range(start, min(end, len(out))):
            if out[k] != "\n":
                out[k] = " "
    return "".join(out)


# ---------------------------------------------------------------------------
# Checagens
# ---------------------------------------------------------------------------

BLOCK_END_WORDS = ("function", "if", "for", "while", "do", "repeat")

# Token anterior que prova que o `if` e uma EXPRESSAO do Luau
# (`local x = if c then a else b`), e nao um bloco `if ... end`.
IF_EXPR_PREV = {
    "=", "(", ",", "[", "{", "..", "+", "-", "*", "/", "//", "%", "^",
    "==", "~=", "<", ">", "<=", ">=", "->", "and", "or", "not", "return",
}


def check_blocks(tokens, path, msg):
    """Pilha de blocos: function/if/for/while/do -> end ; repeat -> until."""
    stack = []
    pending_do = 0  # 'do' que fecha a cabeca de um for/while, nao abre bloco
    prev = ""

    for idx, (text, line, kind) in enumerate(tokens):
        if kind != "ident":
            prev = text
            continue

        prev_token, prev = prev, text
        if text == "for":
            stack.append(("for", line))
            pending_do += 1
        elif text == "while":
            stack.append(("while", line))
            pending_do += 1
        elif text == "do":
            if pending_do > 0:
                pending_do -= 1
            else:
                stack.append(("do", line))
        elif text == "function":
            stack.append(("function", line))
        elif text == "if":
            # `if` de EXPRESSAO do Luau (local x = if c then a else b) nao abre
            # bloco e nao leva `end`. Diferente do `elseif`, que continua bloco.
            if prev_token in IF_EXPR_PREV:
                pass
            else:
                stack.append(("if", line))
        elif text == "repeat":
            stack.append(("repeat", line))
        elif text == "end":
            if not stack:
                msg(path, line, "erro", "`end` sem bloco aberto para fechar")
                continue
            word, open_line = stack.pop()
            if word == "repeat":
                msg(path, line, "erro",
                    "`end` fechando um `repeat` aberto na linha %d "
                    "(repeat termina com `until`)" % open_line)
        elif text == "until":
            if not stack:
                msg(path, line, "erro", "`until` sem `repeat` correspondente")
            elif stack[-1][0] == "repeat":
                stack.pop()
            else:
                word, open_line = stack[-1]
                msg(path, line, "erro",
                    "`until` aparece com `%s` (linha %d) ainda aberto"
                    % (word, open_line))

    for word, open_line in stack:
        msg(path, open_line, "erro",
            "bloco `%s` aberto aqui nunca fechado (falta `%s`)"
            % (word, "until" if word == "repeat" else "end"))


PAIRS = {")": "(", "]": "[", "}": "{"}
CLOSERS = {"(": ")", "[": "]", "{": "}"}


def check_brackets(tokens, path, msg):
    stack = []
    for text, line, kind in tokens:
        if kind != "op":
            continue
        if text in CLOSERS:
            stack.append((text, line))
        elif text in PAIRS:
            if not stack:
                msg(path, line, "erro", "`%s` fecha sem abrir" % text)
                continue
            opener, open_line = stack.pop()
            if opener != PAIRS[text]:
                msg(path, line, "erro",
                    "`%s` fecha `%s` aberto na linha %d"
                    % (text, opener, open_line))
    for opener, open_line in stack:
        msg(path, open_line, "erro",
            "`%s` aberto aqui nunca fechado (falta `%s`)"
            % (opener, CLOSERS[opener]))


def check_wait(tokens, path, msg):
    """`wait(...)` puro. `task.wait`/`obj.wait` nao contam."""
    for idx, (text, line, kind) in enumerate(tokens):
        if kind != "ident" or text != "wait":
            continue
        if idx + 1 >= len(tokens) or tokens[idx + 1][0] != "(":
            continue
        prev = tokens[idx - 1][0] if idx > 0 else ""
        if prev in (".", ":"):
            continue  # task.wait / algo.wait
        msg(path, line, "erro",
            "`wait()` puro e proibido no projeto — use `task.wait()`")


def check_while_true(tokens, lines, path, msg):
    """while true do sem task.wait/task.spawn nas 10 linhas seguintes."""
    for idx in range(len(tokens) - 2):
        if tokens[idx][0] != "while" or tokens[idx][2] != "ident":
            continue
        if tokens[idx + 1][0] != "true":
            continue
        if tokens[idx + 2][0] != "do":
            continue
        line = tokens[idx][1]
        window = "\n".join(lines[line - 1: line + 10])
        if "task.wait" in window or "task.spawn" in window or "task.delay" in window:
            continue
        msg(path, line, "erro",
            "`while true do` sem `task.wait`/`task.spawn` nas 10 linhas "
            "seguintes — trava o servidor/cliente")


def check_instance_new_parts(clean, lines, path, msg):
    """Part criada sem Anchored por perto (heuristica de 15 linhas)."""
    pat = re.compile(r"Instance\s*\.\s*new\s*\(\s*[\"']([A-Za-z]+)[\"']")
    for m in pat.finditer(clean):
        cls = m.group(1)
        if cls not in PART_CLASSES:
            continue
        line = clean.count("\n", 0, m.start()) + 1
        window = "\n".join(lines[line - 1: line + 15])
        if "Anchored" in window:
            continue
        msg(path, line, "aviso",
            "`Instance.new(\"%s\")` sem `Anchored` nas 15 linhas seguintes "
            "— a peca pode cair / empurrar o jogador" % cls)


def check_prints(clean, path, msg):
    """print( em arquivo de cliente: sobra de debug."""
    for m in re.finditer(r"(?<![\w.:])print\s*\(", clean):
        line = clean.count("\n", 0, m.start()) + 1
        msg(path, line, "aviso",
            "`print(` sobrando em codigo de cliente — use `warn` com "
            "contexto/remova antes de publicar")


def check_localplayer_in_server(clean, path, msg):
    for m in re.finditer(r"game\s*\.\s*Players\s*\.\s*LocalPlayer", clean):
        line = clean.count("\n", 0, m.start()) + 1
        msg(path, line, "erro",
            "`game.Players.LocalPlayer` em codigo de SERVIDOR — so existe no "
            "cliente; use `player` do evento/`Players:GetPlayerFromCharacter`")
    for m in re.finditer(r"(?<![\w.])Players\s*\.\s*LocalPlayer", clean):
        line = clean.count("\n", 0, m.start()) + 1
        msg(path, line, "erro",
            "`Players.LocalPlayer` em codigo de SERVIDOR — so existe no cliente")


def check_require_getservice(clean, path, msg):
    pat = re.compile(r"require\s*\([^)\n]*:GetService")
    for m in pat.finditer(clean):
        line = clean.count("\n", 0, m.start()) + 1
        msg(path, line, "aviso",
            "`require(...:GetService(...)...)` a cada uso custa caro no "
            "cliente — guarde o servico numa variavel local no topo")


def check_runtime_remotes(clean, path, msg):
    pat = re.compile(
        r"Instance\s*\.\s*new\s*\(\s*[\"'](RemoteEvent|RemoteFunction)[\"']")
    for m in pat.finditer(clean):
        line = clean.count("\n", 0, m.start()) + 1
        msg(path, line, "aviso",
            "`Instance.new(\"%s\")` em runtime — o BRIEF pede os remotes "
            "fixos em `src/shared/Remotes.lua`" % m.group(1))


# ---------------------------------------------------------------------------
# Driver
# ---------------------------------------------------------------------------

def file_kind(path):
    p = path.replace("\\", "/")
    if p.endswith(".server.lua") or "/server/" in p:
        return "server"
    if p.endswith(".client.lua") or "/client/" in p:
        return "client"
    return "shared"


def collect(root):
    found = []
    if os.path.isfile(root):
        if root.endswith(".lua"):
            found.append(root)
        return found
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames.sort()
        for name in sorted(filenames):
            if name.endswith(".lua"):
                found.append(os.path.join(dirpath, name))
    return found


def main(argv):
    roots = argv[1:] or ["src"]
    files = []
    for root in roots:
        files.extend(collect(root))

    findings = []

    def msg(path, line, severity, text):
        findings.append((path, line, severity, text))

    for path in files:
        try:
            with open(path, "r", encoding="utf-8", errors="replace") as fh:
                src = fh.read()
        except IOError as exc:
            findings.append((path, 0, "erro", "nao consegui ler: %s" % exc))
            continue

        tokens, spans = tokenize(src)
        clean = strip_comments(src, spans)
        lines = clean.split("\n")
        kind = file_kind(path)

        check_blocks(tokens, path, msg)
        check_brackets(tokens, path, msg)
        check_wait(tokens, path, msg)
        check_while_true(tokens, lines, path, msg)
        check_instance_new_parts(clean, lines, path, msg)
        check_runtime_remotes(clean, path, msg)

        if kind == "client":
            check_prints(clean, path, msg)
            check_require_getservice(clean, path, msg)
        if kind == "server":
            check_localplayer_in_server(clean, path, msg)

    findings.sort(key=lambda f: (f[0], f[1]))

    errors = 0
    warnings = 0
    for path, line, severity, text in findings:
        if severity == "erro":
            errors += 1
        else:
            warnings += 1
        print("%s: %d — [%s] %s" % (path, line, severity.upper(), text))

    print("")
    if not files:
        print("AVISO: nenhum arquivo .lua encontrado em: %s" % ", ".join(roots))
        print("RESUMO: 0 arquivos, 0 erros, 0 avisos")
        return 0

    print("RESUMO: %d arquivo(s), %d erro(s), %d aviso(s)"
          % (len(files), errors, warnings))
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
