/** One phone, one local attempt at a time. Nothing is sent on page load. */
import {play,swap,incident,parseLink,link} from './rules.js';
import {theatre,ready,icon} from './scene.js';

const $=id=>document.getElementById(id);
const draw=theatre($('room'));
const names={basket:'Basket',bait:'Bait',cage:'Cage',gate:'Gate'};
const reduce=matchMedia('(prefers-reduced-motion: reduce)');
const original=play(incident);
let submitted=null, order=incident, pair=[], attempt=1, preview=null;
let mode='loading', run=original, cursor=0, previous=-1, paused=false, clock=0, last=0, held=null;
const cards=incident.map((_,index)=>{
  const card=document.createElement('button');
  card.className='card';
  card.innerHTML='<b>'+(index+1)+'</b><canvas width="160" height="112" aria-hidden="true"></canvas><span></span><i aria-hidden="true"></i>';
  card.addEventListener('click',()=>choose(index));
  card.addEventListener('pointerdown',event=>{
    if(mode!=='edit'||!event.isPrimary)return;
    held=setTimeout(()=>{preview=order[index]},240);
  });
  card.addEventListener('contextmenu',event=>event.preventDefault());
  card.disabled=true;
  $('strip').append(card);
  return card;
});
function release(){clearTimeout(held);preview=null}
for(const type of ['pointerup','pointercancel','blur'])window.addEventListener(type,release);
function story(title,hint){
  $('heading').textContent=title;
  $('hint').textContent=hint;
}
function label(id,text,symbol,enabled=true){
  const button=$(id);
  button.disabled=!enabled;
  button.querySelector('span').textContent=text;
  button.querySelector('use').setAttribute('href','#'+symbol);
}
function deck(moves){
  cards.forEach((card,i)=>{
    const marked=mode==='edit'&&pair.includes(i);
    card.disabled=mode!=='edit';
    card.setAttribute('aria-pressed',String(marked));
    card.setAttribute('aria-label','Move '+(i+1)+', '+names[moves[i]]);
    card.classList.remove('active','bad');
    card.querySelector('span').textContent=names[moves[i]];
    card.querySelector('i').textContent=marked?'✓':'';
    icon(card.querySelector('canvas'),moves[i]);
  });
}
function watchLabel(){
  const playing=mode==='playing'&&!paused;
  $('watch').querySelector('use').setAttribute('href',playing?'#pause':mode==='playing'?'#play':'#repeat');
  const title=playing?'Pause replay':mode==='playing'?'Resume replay':'Replay original';
  $('watch').setAttribute('aria-label',title);
  $('sceneToggle').setAttribute('aria-label',title);
  $('sceneToggle').hidden=mode!=='playing';
}
function edit(){
  mode='edit';watchLabel();deck(order);
  $('ribbon').textContent='Fox rescue';
  story(pair.length===2?'Ready to try it?':'Bring them both home',
    ['Swap two moves to save the fox.','Choose a second card to swap.','The cards show your new order.'][pair.length]);
  label('secondary',pair.length?'Undo':'Replay','repeat');
  label('primary','Play swap','play',pair.length===2);
}
function choose(i){
  if(mode!=='edit')return;
  release();
  if(pair.includes(i))pair=pair.filter(v=>v!==i);
  else if(pair.length<2)pair.push(i);
  else return;
  order=swap(pair);edit();
  if(pair.length===2&&!reduce.matches){
    for(const idx of pair){
      const delta=cards[pair.find(v=>v!==idx)].offsetLeft-cards[idx].offsetLeft;
      cards[idx].animate([{transform:'translate('+delta+'px,-12px)'},{transform:'translateY(-5px)'}],{duration:260,easing:'ease-out'});
    }
  }
}
function playRun(trace){
  release();
  run=trace;mode='playing';paused=false;cursor=0;previous=-1;
  $('again').hidden=$('other').hidden=true;
  deck(run===original?incident:order);
  watchLabel();
  $('ribbon').textContent=run===original?'Original rescue':'Your swap';
  story(run===original?'The miner escaped alone':'Will they both make it?',run===original?'Watch the four moves.':'Watch your new order.');
  label('primary','Skip replay','play');
  label('secondary','Pause','pause');
}
function result(){
  mode='result';watchLabel();
  const win=submitted.status==='solved', viewing=run===original;
  deck(viewing?incident:order);
  const failure={
    empty_cage:'The cage closed before the croc went in.',
    free_crocodile:'The gate opened while the croc was loose.',
    distracted_crocodile:'The fish distracted the croc, but it got out.'
  };
  if(viewing)story('The fox went back to camp','You’re watching the original rescue.');
  else if(win)story('Both made it home!',attempt===1?'One swap. First try!':'Rescued in '+attempt+' tries.');
  else{
    const blocked=run.blocked;
    if(run.status==='early_win')story('You left too early','The miner left before move '+blocked+'.');
    else story(blocked?'Move '+blocked+' is blocked':'So close!',failure[run.reason]||'The cage blocked the basket.');
    cards[(blocked||run.steps.length)-1].classList.add('bad');
  }
  $('ribbon').textContent=viewing?'Original rescue':win?'Rescued!':'Try another swap';
  label('secondary',viewing?'My swap':'Original','repeat');
  label('primary',win?'Share result':'Try again',win?'send':'repeat');
  $('again').hidden=!win;
  $('other').hidden=false;
  $('other').textContent=win?'Challenge a friend':'Share result';
}
function retry(){
  attempt++;pair=[];submitted=null;order=incident;run=original;cursor=original.steps.length;
  $('again').hidden=$('other').hidden=true;edit();
}
function finish(){
  cursor=run.steps.length;paused=false;
  if(submitted)result();else edit();
}
function toggle(){
  if(mode!=='playing'){playRun(original);return}
  paused=!paused;watchLabel();
  label('secondary',paused?'Resume':'Pause',paused?'play':'pause');
  $('ribbon').textContent=paused?'Paused':run===original?'Original rescue':'Your swap';
}
$('watch').onclick=$('sceneToggle').onclick=toggle;
$('secondary').onclick=()=>{
  if(mode==='playing')toggle();
  else if(mode==='edit'&&pair.length){pair=[];order=incident;edit()}
  else playRun(mode==='result'&&run===original?submitted:original);
};
$('primary').onclick=()=>{
  if(mode==='playing'){finish();return}
  if(mode==='result'){
    if(submitted.status==='solved')share(true);else retry();
  }else if(mode==='edit'&&pair.length===2&&!submitted){
    submitted=play(order);playRun(submitted);
  }
};
$('again').onclick=retry;
$('other').onclick=()=>share(submitted.status!=='solved');
$('invite').onclick=()=>share(false);
document.addEventListener('visibilitychange',()=>{
  if(document.hidden&&mode==='playing'&&!paused)toggle();
  last=0;release();
});
/** Advance one bounded step, never dropping an entire move after backgrounding. */
function frame(ms){
  requestAnimationFrame(frame);
  if(document.hidden||$('share').open||paused){last=0;return}
  const dt=last?Math.min(.24,(ms-last)/1000):0;
  if(last&&dt<.030)return;
  last=ms;clock+=dt;
  if(mode==='playing'){
    cursor+=dt/(run.steps[Math.floor(cursor)]?.move==='gate'?1.62:1.28);
    if(cursor>=run.steps.length)finish();
    else if(Math.floor(cursor)!==previous){
      previous=Math.floor(cursor);
      cards.forEach((card,i)=>card.classList.toggle('active',i===previous));
    }
  }
  const pos=preview?0:reduce.matches?Math.floor(cursor):cursor;
  draw(run,pos,reduce.matches?1:clock,preview||'');
}

/** A reply contains the outcome and attempt count only, never a sequence or hint. */
let payload;
function responseCard(win){
  const canvas=document.createElement('canvas');
  canvas.width=960;canvas.height=720;
  const c=canvas.getContext('2d');
  c.fillStyle='#0d2034';c.fillRect(0,0,960,720);
  c.strokeStyle='#deab58';c.lineWidth=4;c.strokeRect(22,22,916,676);
  c.textAlign='center';c.fillStyle='#ffdc89';c.font='bold 44px Georgia';
  c.fillText('ONE WRONG PIN',480,115);
  const face=document.createElement('canvas');face.width=300;face.height=262;icon(face,'fox_head');
  c.drawImage(face,330,156);
  c.fillStyle='#fff0cc';c.font='bold 60px Georgia';
  c.fillText(win?'Both made it home!':'The fox is still waiting.',480,515);
  c.font='36px sans-serif';c.fillStyle='#b6d8ed';
  c.fillText('Fox Rescue  ·  Try '+attempt+'  ·  Your turn!',480,614);
  return canvas;
}
function share(reply){
  const win=reply&&submitted.status==='solved';
  const msg=reply?('🦊 '+(win?'I saved them both!':'I missed the rescue!')+' · Try '+attempt+'. Your turn!'):
    '🦊 I got the miner out, but left the fox behind. Can you fix it in one swap?';
  payload={title:'One Wrong Pin',text:msg,url:link(location.href)};
  $('shareTitle').textContent=reply?'Share result':'Challenge a friend';
  $('message').textContent=msg;
  $('notice').textContent='';
  $('manual').hidden=true;
  $('native').hidden=typeof navigator.share!=='function';
  $('saveCard').hidden=!reply;
  if(reply){
    const save=$('saveCard');
    save.hidden=true;
    responseCard(win).toBlob(blob=>{
      if(!blob || !$('share').open)return;
      save.href=URL.createObjectURL(blob);
      save.hidden=false;
    });
  }
  $('share').showModal();
}
$('share').addEventListener('close',()=>{
  URL.revokeObjectURL($('saveCard').href);
  $('saveCard').removeAttribute('href');
});
$('dismiss').onclick=()=>$('share').close();
$('native').onclick=async()=>{
  try{await navigator.share(payload);$('share').close()}
  catch(e){if(e.name!=='AbortError')$('notice').textContent='Copy the link instead.'}
};
$('copy').onclick=async()=>{
  const text=payload.text+'\n'+payload.url;
  try{await navigator.clipboard.writeText(text);$('notice').textContent='Message and link copied.'}
  catch{
    $('manual').value=text;$('manual').hidden=false;$('manual').select();
    $('notice').textContent='Select and copy the message above.';
  }
};
function error(title,hint){
  $('strip').hidden=$('secondary').hidden=true;
  story(title,hint);label('primary','Open Fox Rescue','repeat');
  $('primary').onclick=()=>location.replace(link(location.href));
}
if(!parseLink(location.href))error('This link is out of date','Open a fresh fox challenge.');
else ready.then(()=>{
  $('watch').disabled=$('invite').disabled=false;
  playRun(original);requestAnimationFrame(frame);
}).catch(()=>error('Could not load the cave','Check your connection and try again.'));
