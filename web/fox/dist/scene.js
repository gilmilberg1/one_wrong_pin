/**
 * Puppet theatre for the web demo. Coordinates are in the painted cave's
 * original pixels. Recompute poses from the playhead so pause, seeking and
 * replay have no detached timers or retained scene state.
 */
import {atlas} from './atlas.js';
const clamp=x=>Math.max(0,Math.min(1,x));
const ease=x=>clamp(x)**2*(3-2*clamp(x));
const jump=x=>4*clamp(x)*(1-clamp(x));
const pins={basket:[155,418,270],bait:[482,594,269],cage:[835,372,-220],gate:[240,732,265]};
const art=new Image();
art.src='./props.webp';
const cave=new Image();
cave.src='./cave.webp';
export const ready=Promise.all([art.decode(),cave.decode()]);

function sprite(c,name,x,y,w,h) {
  const [a,b,width,height]=atlas[name];
  c.drawImage(art,a,b,width,height,x,y,w??width,h??height);
}

/** Draw actual prop miniatures inside DOM buttons and the reply card. */
export function icon(canvas,move){
  const c=canvas.getContext('2d');
  const name=({bait:'fish',gate:'pin_gate',cage:'bars'})[move]||move;
  const [, ,w,h]=atlas[name];
  c.clearRect(0,0,canvas.width,canvas.height);
  const s=Math.min(canvas.width/w,canvas.height/h);
  sprite(c,name,(canvas.width-w*s)/2,(canvas.height-h*s)/2,w*s,h*s);
}

export function theatre(canvas) {
  const c=canvas.getContext('2d');
  const pic=(...args)=>sprite(c,...args);
  function at(x,y,angle,sx,sy,draw){
    c.save(); c.translate(x,y);c.rotate(angle);c.scale(sx,sy);draw();c.restore();
  }
  function glow(x,y,r,color){
    const g=c.createRadialGradient(x,y,0,x,y,r);
    g.addColorStop(0,color);g.addColorStop(1,'transparent');
    c.fillStyle=g;c.fillRect(x-r,y-r,r*2,r*2);
  }
  function ellipse(x,y,w,h,color){
    c.beginPath();c.ellipse(x,y,w,h,0,0,2*Math.PI);c.fillStyle=color;c.fill();
  }
  function eye(x,y,r,dx,dy,blink){
    const h=blink?1:r;
    ellipse(x,y,r,h,'#fff6de');
    if(!blink){
      ellipse(x+dx,y+dy,r*.55,r*.65,'#351914');
      ellipse(x+dx-1.5,y+dy-2,r*.20,r*.2,'white');
    }
  }
  function miner(x,y,t,walk,emotion,shock){
    const phase=walk*13;
    const bounce=Math.abs(Math.sin(phase))*8;
    const sway=Math.sin(t*4)*.018;
    ellipse(x,1001,90,12,'#0a0715a0');
    at(x,y,-.16*shock,.76,.76,()=>{
      // Each boot swings about its own hip under the coat.
      for(const side of [-1,1]){
        const dx=Math.sin(phase)*side*20;
        const dy=Math.min(0,Math.cos(phase)*side)*16*Math.sin(Math.min(1,walk)*Math.PI);
        const [a,b]=atlas.legs;
        const start=side<0?0:145;
        c.drawImage(art,a+start,b+253,141,137,-158+start+dx,-115+dy,141,137);
      }
      at(-8,-88-bounce,sway+shock*.26,1,1,()=>{
        for(const name of ['pack','arm_r','torso'])pic(name,-150,-280);
        at(-2,-102,sway*2-shock*.42,1,1,()=>{
          for(const name of ['head','brow_l','brow_r','helmet'])pic(name,-148,-178);
          const blink=t%3.6<.09;
          eye(12,-67,11,5,-3,blink);eye(40.6,-77.6,7,3,-1,blink);
          if(emotion==='fear')pic('mouth_fear',-148,-178);
          else pic('mouth_'+emotion,18,-54);
          glow(1,-122,76,'#ffca504f');
        });
        at(-52,-90,Math.sin(phase)*.38-shock*.9,1,1,()=>{
          pic('forearm_l',-98,-190);pic('sleeve_l',-98,-190);
        });
      });
    });
  }
  function fox(x,y,size,t,tilt=0,ride=false){
    at(x,y,tilt,size,size,()=>{
      if(!ride){
        at(-44,-25,.15+.24*Math.sin(6*t),1,1,()=>pic('fox_tail',-166,-34));
        pic('fox_sit',-74,-161);
      }
      at(14,-119+Math.sin(t*4)*2,.055*Math.sin(t*3),1,1,()=>pic('fox_head',-46,-100));
    });
  }
  function croc(x,y,t,size,jaw){
    ellipse(x,y,142,14,'#07081199');
    at(x,y,0,size,size,()=>{
      pic('crocodile_lower',-200,-226);
      at(4,-110,-.67*clamp(jaw+.035*Math.sin(6*t)),1,1,()=>{
        pic('crocodile_upper',-204,-116);
        eye(-7,-45,14,-5,1,t%4<.07);
      });
    });
  }
  function pin(move,pull,lit){
    if(pull>=1)return;
    const [x,y,length]=pins[move];
    const vertical=move==='gate';
    const angle=vertical?0:(length>0?-Math.PI/2:Math.PI/2);
    if(lit)glow(x,y,135,'#ffde63d9');
    at(x,y,angle,1,1,()=>{
      c.translate(0,-pull*(vertical?365:470));c.globalAlpha=1-ease((pull-.45)*2);
      if(lit){c.shadowColor='#ffdc69';c.shadowBlur=18}
      const [a,b]=atlas.pin_gate;
      const l=Math.abs(length);
      c.drawImage(art,a,b,120,130,-51,-51,102,110);
      c.drawImage(art,a,b+130,120,300,-51,58,102,l-74);
      c.drawImage(art,a,b+430,120,52,-51,l-18,102,38);
    });
  }
  /** Draw a fractional move index. A missing move stays at its initial pose. */
  return function draw(trace,position,time,highlight=''){
    const actions=trace.steps;
    const progress=move=>{
      const i=actions.findIndex(s=>s.move===move);
      return i<0?0:clamp(position-i);
    };
    const bait=progress('bait'),basket=progress('basket'),gate=progress('gate'),cage=progress('cage');
    const last=actions.at(-1);
    const failed=!!last.reason;
    const fail=failed?progress(last.move):0;
    const delivered=actions.find(s=>s.move==='basket')?.fox==='riding';
    const hiding=delivered?0:Math.max(basket,cage&&!basket?cage:0);
    const safe=ease((basket-.11)/.79);
    const drop=ease((bait-.12)/.6),close=ease((cage-.13)/.56);
    const run=failed?0:ease((gate-.11)/.82);
    const shock=jump((fail-.3)/.62);
    const mx=122+602*run+(failed?34*jump(fail):0);
    const now=highlight||actions[Math.floor(position)]?.move;
    c.clearRect(0,0,941,1080);
    picBackground();
    for(const [x,y] of [[371,766],[571,470]])glow(x,y,130+8*Math.sin(3*time),'#ff9b2442');
    glow(465,280,300,'#ffae3917');
    // The camp window stays lit so a failed rescue always leaves the fox safe.
    pic('burrow',212,548,107,102);
    pic('shelf',190,641);
    glow(261,586,93,'#ff9b384a');
    pic('shelf',685,492);
    pic('chain',609,138,14,Math.max(0,375+205*drop));
    if(bait<.9){
      at(610,546+219*drop,Math.sin(3*time)*.08+drop*.55,1-drop*.35,1-drop*.35,()=>pic('fish',-77,-42));
    }
    // The cage lives inside the arch and descends only after its pin is pulled.
    pic('chain',534,170,14,124+328*close);
    pic('chain',679,170,14,124+328*close);
    const catchUp=ease((bait-.28)/.59);
    const leap=failed?ease((fail-.24)/.55):0;
    const cx=(429+176*catchUp)*(1-leap)+297*leap;
    const cy=1004-17*catchUp-54*jump((bait-.25)/.6)-42*jump(fail);
    const jaw=.38+.38*Math.sin(time*2.8)-.7*jump((bait-.2)/.6)+.67*drop-.9*leap;
    croc(cx,cy,time,.77-.19*catchUp+.14*leap,jaw);
    pic('bars',473,291+327*close,280,370);
    glow(812,894,149,'#ffac2a5e');
    pic('chest',741,850,158,151);
    const bx=321+427*safe, by=385+82*safe+6*Math.sin(3*time)+32*jump(safe);
    pic('rope',bx-48,154,8,by-166);
    pic('rope',bx+41,154,8,by-166);
    const retreat=ease((hiding-.12)/.72);
    if(delivered){
      const leapToPack=ease((gate-.60)/.36);
      fox(bx+(mx-114-bx)*leapToPack,by+25+(837-by-25)*leapToPack-126*jump(leapToPack),
        .93-.23*leapToPack,time,-.14*jump(safe));
    }else{
      const x=321-61*retreat-77*jump(retreat);
      fox(x,by+25+(638-by-25)*retreat-132*jump(retreat),.93-.31*retreat,time,-.32*jump(retreat));
    }
    at(bx,by,Math.sin(time*3)*.035-.27*jump(safe),1,1,()=>pic('basket',-80,-35,160,100));
    for(const move of Object.keys(pins))pin(move,ease(progress(move)/.26),move===now);
    miner(mx,1000-43*shock,time,run,run>.91?(delivered?'grin':'sad'):'fear',shock);
    if(fail>.54){
      const fade=clamp((fail-.54)*3);
      c.save();c.globalAlpha=fade;c.fillStyle='#ffdc77';c.font='bold 84px Georgia';
      c.fillText('!',95,674+15*jump(fade));c.restore();
    }
    if(run>.89&&delivered){
      for(let i=0;i<32;i++){
        const a=i*2.4,r=70+(i*103+time*36)%210;
        const x=728+Math.cos(a)*r,y=826+Math.sin(a)*r;
        glow(x,y,15,'#ffbd3555');ellipse(x,y,4,4,'#ffdd8a');
      }
    }
  };
  function picBackground(){c.drawImage(cave,0,0)}
}
