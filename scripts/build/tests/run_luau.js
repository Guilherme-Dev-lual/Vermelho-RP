const fs = require('node:fs');
let Module = { print: (s)=>process.stdout.write(s+'\n'), printErr: (s)=>process.stderr.write(s+'\n') };
global.Module = Module;
const src = fs.readFileSync(process.env.LUAU_WEB || "/tmp/Luau.Web.js","utf8");
const factory = new Function('Module','require','__dirname','__filename', src + '\nreturn Module;');
const M = factory(Module, require, '/tmp', '/tmp/Luau.Web.js');
M.onRuntimeInitialized = () => {
  const path = process.argv[2];
  const code = fs.readFileSync(path,'utf8');
  try {
    const r = M.ccall("executeScript","string",["string","number"],[code, code.length]);
    if (typeof r === 'string' && r.length) console.log('RESULT:', r);
  } catch (e) { console.log('THREW:', e.message.slice(0,400)); }
  process.exit(0);
};
