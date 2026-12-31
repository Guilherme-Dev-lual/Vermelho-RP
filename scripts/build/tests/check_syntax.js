const fs = require('node:fs');
let Module = { print: ()=>{}, printErr: ()=>{} };
global.Module = Module;
const src = fs.readFileSync(process.env.LUAU_WEB || "/tmp/Luau.Web.js","utf8");
const factory = new Function('Module','require','__dirname','__filename', src + '\nreturn Module;');
const M = factory(Module, require, '/tmp', '/tmp/Luau.Web.js');

const LINT = /Unknown global|Unknown type|Unknown require|Deprecated|W000|Import of|unused|Implicitly returns|unknown symbol|Type '.*' could not be/i;

M.onRuntimeInitialized = () => {
  const files = process.argv.slice(2);
  let bad = 0;
  for (const f of files) {
    const code = fs.readFileSync(f,'utf8');
    const res = M.ccall("checkScript","string",["string","number"],[code, code.length]);
    if (typeof res === 'string' && res.trim().length > 0) {
      const lines = res.trim().split('\n').filter(l => l.trim() && !LINT.test(l));
      if (lines.length) { console.log('SYNTAX FAIL ' + f + '\n  ' + lines.join('\n  ')); bad++; }
      else console.log('ok   ' + f);
    } else console.log('ok   ' + f);
  }
  console.log(bad ? ('\n' + bad + ' arquivo(s) com erro de sintaxe') : '\nTodos os arquivos compilam (sem erro de sintaxe)');
  process.exit(bad?1:0);
};
