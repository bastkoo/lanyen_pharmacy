// Run after: flutter build web --target=test/avatar_picker_browser.dart
// --output=build/avatar-picker-check --no-web-resources-cdn --no-wasm-dry-run
// Uses a private headless Chrome and fixture files. No live uploads or login.
import assert from 'node:assert/strict';
import http from 'node:http';
import path from 'node:path';
import {spawn} from 'node:child_process';
import {readFile, writeFile, mkdtemp, stat} from 'node:fs/promises';

const root=path.resolve('build/avatar-picker-check');
const review=path.resolve('build/review');
const profile=await mkdtemp(path.join(review,'avatar-chrome-'));
const png=path.join(review,'avatar-fixture.png');
await writeFile(png,Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/l1EAAAAASUVORK5CYII=','base64'));
const txt=path.join(review,'avatar-fixture.txt'); await writeFile(txt,'not an image');
const mime={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.json':'application/json','.otf':'font/otf','.ttf':'font/ttf'};
let uploadedBytes=null, savedAvatar=null, profileWrites=0, meReads=0, avatarReads=0;
const fixtureUser={MaNguoiDung:42,HoTen:'Profile fixture',SDT:'+84901234567',VaiTro:0,TrangThai:false,AnhDaiDien:null};
const avatarUrl='https://res.cloudinary.com/fixture/image/upload/v1/avatar.png';
const server=http.createServer(async(req,res)=>{
  try {
    const route=decodeURIComponent(new URL(req.url,'http://localhost').pathname);
    if(route.startsWith('/api/')) {
      res.setHeader('Content-Type','application/json');res.setHeader('Cache-Control','no-store');
      if(req.headers.authorization!=='Bearer isolated-fixture-access'){res.writeHead(401);res.end('{"code":"UNAUTHENTICATED"}');return;}
      const json=data=>res.end(JSON.stringify(data));
      if(route==='/api/mobile/auth/me'){meReads++;json({code:'AUTHENTICATED',user:fixtureUser});return;}
      if(route==='/api/mobile/account'){json({code:'ACCOUNT_READ',user:fixtureUser,balance:'922'});return;}
      if(route==='/api/mobile/cart'){json({code:'CART_READ',items:[],count:0,total:'0',original_total:'0'});return;}
      if(route==='/api/mobile/account/avatar'&&req.method==='POST') {
        const chunks=[];for await(const chunk of req)chunks.push(chunk);
        const body=Buffer.concat(chunks), boundary=req.headers['content-type']?.match(/boundary=([^;]+)/)?.[1];
        assert.ok(boundary,'Missing multipart boundary');
        const headersEnd=body.indexOf('\r\n\r\n');
        assert.match(body.subarray(0,headersEnd).toString(),/name="image"/);
        assert.match(body.subarray(0,headersEnd).toString(),/filename="avatar-fixture.png"/);
        assert.match(body.subarray(0,headersEnd).toString(),/content-type: image\/png/i);
        const end=body.indexOf(Buffer.from('\r\n--'+boundary),headersEnd+4);
        uploadedBytes=body.subarray(headersEnd+4,end);
        assert.deepEqual(uploadedBytes,await readFile(png));
        json({code:'UPLOAD_SUCCESS',data:{url:avatarUrl}});return;
      }
      if(route==='/api/mobile/account/profile'&&req.method==='POST') {
        let body='';for await(const chunk of req)body+=chunk;
        const data=JSON.parse(body);assert.deepEqual(Object.keys(data).sort(),['AnhDaiDien','HoTen']);
        assert.equal(data.AnhDaiDien,avatarUrl);savedAvatar=data.AnhDaiDien;profileWrites++;
        Object.assign(fixtureUser,data);json({code:'PROFILE_UPDATED',user:fixtureUser});return;
      }
      res.writeHead(404);json({code:'NOT_FOUND'});return;
    }
    const file=path.resolve(root,'.'+(route==='/'?'/index.html':route));
    if(!file.startsWith(root+path.sep)) throw Error('Invalid path');
    res.setHeader('Content-Type',mime[path.extname(file)]||'application/octet-stream');
    res.end(await readFile(file));
  } catch {res.writeHead(404);res.end();}
});
await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
const chrome=spawn(process.env.CHROME_PATH||'C:/Program Files/Google/Chrome/Application/chrome.exe',[
  '--headless=new','--disable-gpu','--no-first-run','--no-default-browser-check',
  '--disable-background-networking','--disable-component-update','--disable-extensions',
  '--remote-debugging-port=0',`--user-data-dir=${profile}`,'about:blank'
],{windowsHide:true,stdio:'ignore'});
let socket;
async function until(read, message) {
  const end=Date.now()+30000;
  while(Date.now()<end) {try {const result=await read();if(result)return result;}catch{}
    await new Promise(resolve=>setTimeout(resolve,100));}
  throw Error(message);
}
try {
  const port=await until(async()=>Number((await readFile(path.join(profile,'DevToolsActivePort'),'utf8')).split('\n')[0]),'Chrome not ready');
  const version=await(await fetch(`http://127.0.0.1:${port}/json/version`)).json();
  socket=new WebSocket(version.webSocketDebuggerUrl);
  await new Promise((resolve,reject)=>{socket.onopen=resolve;socket.onerror=reject;});
  let id=0;const pending=new Map();const choosers=[];
  socket.onmessage=event=>{const data=JSON.parse(event.data);if(data.method==='Page.fileChooserOpened')choosers.push(data.params);
    if(pending.has(data.id)){const {resolve,reject,timer}=pending.get(data.id);clearTimeout(timer);pending.delete(data.id);
      if(data.error)reject(Error(data.error.message));else resolve(data.result);}};
  function call(method,params={},sessionId){return new Promise((resolve,reject)=>{const key=++id;
    const timer=setTimeout(()=>{pending.delete(key);reject(Error(method+' timed out'));},15000);
    pending.set(key,{resolve,reject,timer});socket.send(JSON.stringify({id:key,method,params,sessionId}));});}
  const {targetId}=await call('Target.createTarget',{url:'about:blank'});
  const {sessionId}=await call('Target.attachToTarget',{targetId,flatten:true});
  const command=(method,params)=>call(method,params,sessionId);
  async function evaluate(expression){const result=await command('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true});
    if(result.exceptionDetails)throw Error(result.exceptionDetails.text);return result.result.value;}
  await command('Page.enable');
  await command('Fetch.enable',{patterns:[{urlPattern:'https://res.cloudinary.com/fixture/*'}]});
  const originalMessage=socket.onmessage;
  socket.onmessage=event=>{const data=JSON.parse(event.data);if(data.method==='Fetch.requestPaused'){
    avatarReads++;
    assert.equal(data.params.request.headers.Authorization,undefined,'Avatar image must not receive JWT');
    readFile(png).then(bytes=>command('Fetch.fulfillRequest',{requestId:data.params.requestId,responseCode:200,
      responseHeaders:[{name:'Content-Type',value:'image/png'},{name:'Access-Control-Allow-Origin',value:'*'}],body:bytes.toString('base64')}));
  }else originalMessage(event);};
  await command('Emulation.setDeviceMetricsOverride',{width:390,height:1000,deviceScaleFactor:1,mobile:true});
  await command('Page.setInterceptFileChooserDialog',{enabled:true});
  await command('Page.navigate',{url:`http://127.0.0.1:${server.address().port}/`});
  async function hasText(value) {
    const {nodes}=await command('Accessibility.getFullAXTree');
    return nodes.some(node=>node.name?.value?.includes(value));
  }
  async function clickText(value) {
    const node=await until(async()=>{const {nodes}=await command('Accessibility.getFullAXTree');return nodes.find(node=>node.name?.value===value&&node.backendDOMNodeId);},'Missing '+value);
    const {model}=await command('DOM.getBoxModel',{backendNodeId:node.backendDOMNodeId});
    const point={x:(model.content[0]+model.content[4])/2,y:(model.content[1]+model.content[5])/2};
    await command('Input.dispatchMouseEvent',{type:'mousePressed',...point,button:'left',clickCount:1});
    await command('Input.dispatchMouseEvent',{type:'mouseReleased',...point,button:'left',clickCount:1});
  }
  await until(()=>hasText('Xin chào, Profile fixture'),'Fixture session not restored');
  await clickText('Tài khoản'); await clickText('Thông tin cá nhân');
  const input=`(()=>{function find(root){for(const el of root.querySelectorAll('*')){if(el.matches('input[type=file]'))return el;const nested=el.shadowRoot&&find(el.shadowRoot);if(nested)return nested;}return null;}return find(document);})()`;
  await until(()=>evaluate(`Boolean(${input})`),'HTML file input not rendered');
  async function click(){const count=choosers.length;const rect=await evaluate(`(()=>{const r=${input}.getBoundingClientRect();return {x:r.x+r.width/2,y:r.y+r.height/2};})()`);
    await command('Input.dispatchMouseEvent',{type:'mousePressed',...rect,button:'left',clickCount:1});
    await command('Input.dispatchMouseEvent',{type:'mouseReleased',...rect,button:'left',clickCount:1});
    return until(()=>choosers.length>count&&choosers.at(-1),'User click did not open file chooser');}
  const validPng=await evaluate(`(()=>{const canvas=document.createElement('canvas');canvas.width=96;canvas.height=96;const ctx=canvas.getContext('2d');ctx.fillStyle='#16865B';ctx.fillRect(0,0,96,96);ctx.fillStyle='white';ctx.fillRect(24,24,48,48);return canvas.toDataURL('image/png').split(',')[1];})()`);
  await writeFile(png,Buffer.from(validPng,'base64'));
  // Exercise the real ProfileScreen: selecting toggles busy/rebuild, preview
  // must decode, and saving must send the same bytes then the returned URL.
  const canceled=await click();
  await command('DOM.setFileInputFiles',{backendNodeId:canceled.backendNodeId,files:[]});
  const invalid=await click();
  await command('DOM.setFileInputFiles',{backendNodeId:invalid.backendNodeId,files:[txt]});
  await until(()=>hasText('Chọn ảnh JPEG'),'Invalid image not rejected');
  const valid=await click();
  // Real browser visibility/focus lifecycle while returning from a picker.
  const previousReads=meReads;
  const {targetId:other}=await call('Target.createTarget',{url:'about:blank'});
  await command('Page.bringToFront');
  await until(()=>meReads>previousReads,'App did not revalidate when resumed');
  await call('Target.closeTarget',{targetId:other});
  await command('DOM.setFileInputFiles',{backendNodeId:valid.backendNodeId,files:[png]});
  await until(()=>hasText('Đã chọn: avatar-fixture.png'),'Profile did not accept/decode selected image');
  assert.equal(uploadedBytes,null,'Image uploaded before Save');
  const {nodes}=await command('Accessibility.getFullAXTree');
  const save=nodes.find(node=>node.role?.value==='button'&&node.name?.value?.includes('Lưu thay đổi'));
  assert.ok(save?.backendDOMNodeId,'Save button not accessible');
  const {model}=await command('DOM.getBoxModel',{backendNodeId:save.backendDOMNodeId});
  const point={x:(model.content[0]+model.content[4])/2,y:(model.content[1]+model.content[5])/2};
  await command('Input.dispatchMouseEvent',{type:'mousePressed',...point,button:'left',clickCount:1});
  await command('Input.dispatchMouseEvent',{type:'mouseReleased',...point,button:'left',clickCount:1});
  await until(async()=>profileWrites===1 && !(await evaluate(`Boolean(${input})`)),'Profile did not return to Account after upload');
  assert.equal(uploadedBytes.length,(await stat(png)).size);assert.equal(savedAvatar,avatarUrl);assert.equal(profileWrites,1);
  await until(()=>avatarReads>0,'Account did not load the saved avatar URL');
  await call('Browser.close');
  process.stdout.write('PASS: whole app survives picker resume; real Dio multipart bytes + profile URL saved over local HTTP, returns to Account. No live data or Cloudinary upload.\n');
} finally {socket?.close();chrome.kill();await new Promise(resolve=>server.close(resolve));}
