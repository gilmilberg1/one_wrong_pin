/** Run from the project root with node web/fox/tools/test.mjs . (Godot 4.8). */
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {incident,swap,play,invitation,link,parseLink} from '../dist/rules.js';
const root = 'https://demo.example/play/';
const url = link(root+'?profile=private#secret');
assert.equal(url,root+'?v=1&id=swap-09-1');
assert.ok(parseLink(url) && parseLink(root));
for (const bad of ['?v=1','?id=swap-09-1','?v=2&id=swap-09-1','?v=1&id=no',
  '?v=1&id=swap-09-1&v=1','?v=1&id=swap-09-1&answer=1','#secret'])assert.ok(!parseLink(root+bad));
assert.equal(invitation({board:109,entry:'riding',moves:incident},root),url);
assert.equal(invitation({board:13,entry:'none',moves:incident},root),null);
assert.equal(invitation({board:109,entry:'riding',moves:swap([0,1])},root),null);
assert.throws(()=>swap([1,1]));
assert.equal(play(incident).status,'missed');
const pairs=[];
for(let i=0;i<4;i++)for(let j=i+1;j<4;j++)pairs.push(play(swap([i,j])).status);
assert.equal(pairs.filter(x=>x==='solved').length,1);
const output=execFileSync('godot',['--headless','--path',process.argv[2]||'.','--script',
  fileURLToPath(new URL('./parity.gd',import.meta.url))],{encoding:'utf8'});
const rows=output.split('\n').filter(line=>line.startsWith('ROW '));
assert.equal(rows.length,24);
for(const row of rows) {
  const [order,...want]=JSON.parse(row.slice(4));
  const r=play(order);
  assert.deepEqual([r.status,r.steps.length,r.reason,r.blocked],want,String(order));
}
console.log('All 24 orders match Godot. Link checks and all six exchanges passed.');
