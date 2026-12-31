// Package Godot 4.7's single-threaded Web export without a local HTTP server.
// Patch only the packaged copy's loader. The hosted export stays unchanged.
import {readFileSync, writeFileSync} from 'node:fs';
import {gzipSync} from 'node:zlib';
import {fileURLToPath} from 'node:url';
process.chdir(fileURLToPath(new URL('../output/web/',import.meta.url)));
let html=readFileSync('index.html','utf8');
let js=readFileSync('index.js','utf8');
if(!js.includes('return fetch(file).then') || !html.includes('<script src="index.js"></script>')) {
  throw new Error('Export loader has changed. Check the Godot version.');
}
js=js.replace('if("serviceWorker"in navigator){','if(location.protocol!=="file:"&&"serviceWorker"in navigator){');
// The HTML already contains the icon. Avoid a transient blob:null favicon
// when leaving a file origin for the hosted game.
js=js.replace('function _godot_js_display_window_icon_set(p_ptr,p_len){',
  'function _godot_js_display_window_icon_set(p_ptr,p_len){return;');
const assets={};
for(const file of ['index.wasm','index.pck'])assets[file]=gzipSync(readFileSync(file),{level:7}).toString('base64');
for(const file of ['index.png','index.icon.png','index.apple-touch-icon.png']){
  html=html.replace('"'+file+'"','"data:image/png;base64,'+readFileSync(file).toString('base64')+'"');
}
for(const name of ['audio.worklet.js','audio.position.worklet.js']){
  const match='return `'+'${loadPath}.'+name+'`;';
  const b64=readFileSync('index.'+name).toString('base64');
  if(!js.includes(match)) throw new Error('Missing worklet path for '+name);
  // Local file origins cannot reliably load blob URLs inside AudioWorklet.
  js=js.replace(match,"return 'data:text/javascript;base64,"+b64+"';");
}
js=js.replace('return fetch(file).then','return packedAsset(file).then');
const loader=`
const packed=${JSON.stringify(assets)};
async function packedAsset(file) {
  const raw=atob(packed[file]);
  const bytes=new Uint8Array(raw.length);
  for(let i=0;i<raw.length;i++)bytes[i]=raw.charCodeAt(i);
  const stream=new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
  return new Response(stream,{headers:{'Content-Type':file.endsWith('.wasm')?'application/wasm':'application/octet-stream'}});
}
`;
html=html.replace('<script src="index.js"></script>',()=>'<script>'+loader+js.replaceAll('</script','<\\/script')+'</script>');
writeFileSync('../FractalDescent.html',html);
