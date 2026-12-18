// Rebuilds the board from a region spec (tools/map_board/specs/*.json) with board.html's own import, then writes the same wick_specs.json that
// tools/blockout/paint_test/specgen.js writes from a board JSON. usage: NODE_PATH=$(npm root -g) node spec2board.js <spec.json> "<region>" out.json
const { chromium } = require('playwright'); const fs=require('fs'); const path=require('path');
const [specF, region, outF] = process.argv.slice(2);
(async()=>{
  const src=fs.readFileSync(path.join(__dirname,'..','..','map_board','board.html'),'utf8');
  const i=src.indexOf('})();\n</script>', src.indexOf('const boSpec='));
  const html=src.slice(0,i)+'window.__x={load,S:()=>S,boSpec,regionOf,growApply};\n'+src.slice(i);
  const tmp=path.join(__dirname,'.b.html'); fs.writeFileSync(tmp,html);
  const br=await chromium.launch(); const pg=await br.newPage();
  pg.on('pageerror',e=>console.log('PAGEERR',e.message));
  await pg.goto('file://'+tmp); await pg.waitForTimeout(1500);
  const out=await pg.evaluate(([spec,region])=>{
    const X=window.__x; X.load({items:[],links:[]}); X.growApply(null,spec); const S=X.S(); const res={};
    for(const it of Object.values(S.items)){ if(it.type!=='scene')continue; const r=X.regionOf(it); if(!r||r.name!==region)continue;
      const d=S.items[it.parent]; let spec=null,err=null; try{spec=X.boSpec(it)}catch(e){err=String(e)}
      res[it.id]={id:it.id,name:it.name,district:d&&d.name,cam:it.bo&&it.bo.cam,depth:it.bo&&it.bo.depth,props:it.bo&&it.bo.props,central:!!it.central,env:it.env,artPrompt:it.artPrompt,spec,err}; }
    return res;
  },[JSON.parse(fs.readFileSync(specF)),region]);
  fs.writeFileSync(outF,JSON.stringify(out)); fs.unlinkSync(tmp);
  console.log(Object.keys(out).length,'scenes'); for(const v of Object.values(out)) console.log(v.id,'|',v.name,'|',v.district,'|',v.err||(v.spec?'spec ok':'no spec'),'|cam',JSON.stringify(v.cam));
  await br.close();
})();
