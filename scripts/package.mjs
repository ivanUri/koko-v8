import { readFileSync, writeFileSync, mkdirSync, rmSync, copyFileSync, readdirSync, statSync } from 'node:fs';
import { join, resolve, dirname } from 'node:path';
import { spawnSync } from 'node:child_process';
import { identity, platform, assetName, sha256, verify } from './artifact-profile.mjs';
const [archiveArg, sourceArg, mode, distArg] = process.argv.slice(2);
if (!archiveArg || !sourceArg || !distArg || !['debug','release'].includes(mode)) throw Error('usage: package.mjs ARCHIVE V8_SOURCE debug|release DIST');
const root=resolve(import.meta.dirname,'..'), archive=resolve(archiveArg), source=resolve(sourceArg), dist=resolve(distArg);
const p=platform(), id=identity(root);
function run(cmd,args,options={}) { const r=spawnSync(cmd,args,{stdio:'inherit',...options}); if(r.error || r.status!==0) throw r.error || Error(cmd+' failed'); return r.stdout?.trim(); }
const revision=run('git',['-C',source,'rev-parse','HEAD'],{encoding:'utf8',stdio:['ignore','pipe','inherit']});
if(revision!==id.revision) throw Error('source revision mismatch');
const profile=dirname(dirname(dirname(archive)));
const gn=readFileSync(join(profile,'args.gn'),'utf8');
for(const [k,v] of Object.entries({is_debug:mode==='debug',v8_enable_pointer_compression:true,v8_enable_sandbox:false,is_asan:false,is_tsan:false,enable_rust:false,v8_enable_i18n_support:true,v8_enable_ecma402_icu4x:false,v8_enable_temporal_support:false})) if(!new RegExp('^'+k+'\\s*=\\s*'+v+'\\s*$','m').test(gn)) throw Error('GN mismatch: '+k);
const stage=join(dist,'stage-'+mode); rmSync(stage,{recursive:true,force:true}); mkdirSync(stage,{recursive:true});
const a=join(stage,'libc_v8.a'); copyFileSync(archive,a);
const manifest={schema:2,...id,...p,debug:mode==='debug',pointerCompression:true,asan:false,tsan:false,sandbox:false,intl:true,icu4x:false,temporal:false,rust:false,archiveSha256:await sha256(a),snapshotSha256:null,producerCommit:process.env.GITHUB_SHA||run('git',['-C',root,'rev-parse','HEAD'],{encoding:'utf8',stdio:['ignore','pipe','inherit']})};
await verify(root,a,manifest,p,mode);
writeFileSync(a+'.abi.json',JSON.stringify(manifest,null,2)+'\n');
copyFileSync(join(profile,'args.gn'),join(stage,'args.gn'));
for(const f of ['LICENSE','LICENSE-CORE','NOTICE.md']) copyFileSync(join(root,f),join(stage,f));
function collect(dir,rel='') { for(const e of readdirSync(dir,{withFileTypes:true})) {
  if(e.isSymbolicLink() || ['.git','out','.cipd'].includes(e.name)) continue;
  const next=join(rel,e.name), full=join(dir,e.name);
  if(e.isDirectory()) collect(full,next);
  else if(e.isFile() && /^(LICENSE|LICENCE|COPYING|NOTICE|COPYRIGHT)([._-].*)?$/i.test(e.name) && statSync(full).size < 2*1024*1024) {
    const to=join(stage,'v8-notices',next); mkdirSync(dirname(to),{recursive:true}); copyFileSync(full,to);
  }
}}
collect(source);
if(!statSync(join(stage,'v8-notices','LICENSE')).isFile()) throw Error('missing upstream V8 license');
const asset=join(dist,assetName(p,mode));
run('tar',['-cJf',asset,'-C',stage,'libc_v8.a','libc_v8.a.abi.json','args.gn','LICENSE','LICENSE-CORE','NOTICE.md','v8-notices']);
if(statSync(asset).size>=2*1024**3) throw Error('asset exceeds GitHub Releases size limit');
writeFileSync(asset+'.sha256',(await sha256(asset))+'  '+assetName(p,mode)+'\n');
console.log(asset);
