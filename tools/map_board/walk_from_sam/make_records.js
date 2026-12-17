const {chromium}=require('playwright');const fs=require('fs');
(async()=>{
const br=await chromium.launch(),pg=await br.newPage({viewport:{width:1580,height:940}});const errs=[];pg.on('pageerror',e=>errs.push(e.message));
await pg.goto('file:///home/user/Pip-ff7/tools/map_board/board.html');await pg.waitForTimeout(800);
const raw=JSON.parse(fs.readFileSync('/tmp/wk/raw.json'));const out={};
for(const [s,r] of Object.entries(raw)){
 out[s]=await pg.evaluate(([s,r])=>{MSK.open({id:'w_'+s,qid:'w_'+s,title:s,src:null,objects:[],walk:{raw:{areas:r.areas,holes:r.holes},smooth:14}});const rec=MSK.walkRecord();MSK.close();return rec},[s,r]);
 const rec=out[s];console.log(s,rec.areas.length,rec.holes.length,rec.areas.reduce((a,x)=>a+x.length,0),'pts', 'godot',rec.godot.WalkArea.slice(0,60));}
fs.writeFileSync('/tmp/wk/records.json',JSON.stringify(out));console.log(errs);await br.close()})();
