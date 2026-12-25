const http=require('http'),fs=require('fs'),path=require('path');
const root=path.join(__dirname,'build'),types={'.html':'text/html; charset=utf-8','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png'};
http.createServer((q,r)=>{const f=path.join(root,path.normalize(decodeURIComponent(q.url.split('?')[0])).replace(/[\\/]$/,'/index.html'));
 if(!f.startsWith(root)){r.writeHead(403);return r.end();}
 fs.readFile(f,(e,d)=>{if(e){r.writeHead(404);return r.end();}r.writeHead(200,{'Content-Type':types[path.extname(f)]||'application/octet-stream','Cache-Control':'no-store'});r.end(d);});
}).listen(8937,'127.0.0.1',()=>console.log('http://localhost:8937'));
