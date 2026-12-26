/**
 * Board 109, fox riding, rules v1. Port of ExpeditionRules and the M3
 * complete-run requirement, verified by tools/test.mjs against the Godot reducer.
 * The four cards are an incident, not the solution. No account or save data.
 */
export const incident = Object.freeze(['basket','bait','cage','gate']);
export const key = 'swap-09-1';

/** Accept the bare demo or exactly the two protocol fields, in either order. */
export function parseLink(address) {
  const url = new URL(address);
  if (url.hash) return false;
  const q = url.searchParams;
  return !url.search || ([...q].length === 2 && q.get('v') === '1' && q.get('id') === key);
}

/** Strip any incoming parameters, fragments and transport tokens from outgoing links. */
export function link(address) {
  const {origin,pathname} = new URL(address);
  return origin + pathname + '?v=1&id=' + key;
}

/** Preview an exchange without mutating the original run or calculating a score. */
export function swap(pair) {
  const order = [...incident];
  if(pair.length===2) {
    const [a,b]=pair;
    if(a===b || ![a,b].every(i=>Number.isInteger(i) && i>=0 && i<4)) throw new RangeError('Invalid cards');
    [order[a],order[b]] = [order[b],order[a]];
  }
  return order;
}

/** Stop at the first loss, illegal card or premature exit. Frames drive the show. */
export function play(order) {
  const seen=new Set(), steps=[];
  let fox='waiting', status='playing', reason='', blocked=0;
  for (const move of order) {
    if(status!=='playing') break;
    if(!incident.includes(move) || seen.has(move) || (move==='basket' && seen.has('cage'))) {
      status='unavailable'; blocked=steps.length+1; break;
    }
    if(move==='basket') fox=seen.has('bait')?'riding':'camp';
    if(move==='cage') {
      if(!seen.has('bait')) reason='empty_cage';
      else if(fox!=='riding') fox='camp';
    }
    if(move==='gate') {
      if(!seen.has('cage')) reason=seen.has('bait')?'distracted_crocodile':'free_crocodile';
      else if(steps.length+1!==order.length) {status='early_win'; blocked=steps.length+2}
      else status=fox==='riding'?'solved':'missed';
    }
    if(reason) status='lost';
    seen.add(move);
    steps.push({move,fox,reason});
  }
  return {steps,reason,status:status==='playing'?'incomplete':status,blocked};
}

/** A friend's local run may be encoded only when it is the same curated incident.
 * Board 109 with passenger 'riding' currently has just one such four-card near-win.
 */
export function invitation(run, address) {
  if(run?.board!==109 || run.entry!=='riding' || !Array.isArray(run.moves) ||
     run.moves.length!==4 || !incident.every((move,i)=>run.moves[i]===move)) return null;
  return link(address);
}
