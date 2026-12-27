'use strict';
// A state is shareable when the game can read it. Its URL only stores public
// identifiers, route letters and guide preferences, never anything from a save.
(() => {
  const $ = id => document.getElementById(id);
  const el = (tag, text, cls) => {
    const node = document.createElement(tag);
    if (text !== undefined) node.textContent = text;
    if (cls) node.className = cls;
    return node;
  };
  const make = (parent, tag, text, cls) => {
    const node = el(tag, text, cls);
    parent.append(node);
    return node;
  };
  const press = (parent, id, label, action, selected) => {
    const button = make(parent,'button',label);
    button.type = 'button';
    button.id = id;
    if (selected !== undefined) button.setAttribute('aria-pressed',String(selected));
    button.onclick = () => {
      action();
      if (!button.isConnected && $(id)) $(id).focus({preventScroll:true});
    };
    return button;
  };
  const colours = {line:'#73f1ff',off:'#91b2d8',mint:'#8effbc',gold:'#ffd558',lane:'#ff84ac',violet:'#eca1ff',dark:'#091426',white:'#f7ffff',warn:'#ff9c6c'};
  const {order,regions,raids,letters} = atlas;
  const routes = new Map();
  order.forEach(z => regions[z].routes.forEach((route,index) => routes.set(route.id,{z,index,route})));
  const map=$('map'), choices=$('choices'), options=$('options'), targets=$('targets'), svg=$('route');
  const terrain=$('terrain'), ctx=terrain.getContext('2d',{alpha:false});
  const extent = atlas.limit, radius = extent+50;
  const floor = document.createElement('canvas');
  const paint = floor.getContext('2d');
  const lengths = new Intl.NumberFormat('fr-FR',{maximumFractionDigits:2,minimumFractionDigits:2});
  const number = n => String(n+1).padStart(2,'0');
  const distance = (a,b) => Math.hypot(a[0]-b[0],a[1]-b[1]);
  const metres = path => path.reduce((sum,p,i) => sum+(i?distance(path[i-1],p):0),0);
  const km = path => lengths.format(metres(path)/1000)+' km';
  const letter = i => letters[i];
  const prefix = z => z.slice(0,2).toUpperCase()+'-';
  const state = {z:'oree',mode:'race',index:5,alt:'',zoom:1,x:0,y:0,mission:0,raid:0,leg:0};
  const cards = new Map(), orders = new Map(), missions = new Map();
  let active='', renderTerrain='', ticket='', href='', drag=null, stroke=null;
  const world = () => regions[state.z];
  const chart = () => world().routes[state.index];
  const picks = () => orders.get(chart().id) || (chart().kind==='rush'?'ABCD':'BBB');
  const currentCard = () => cards.has(state.z) ? cards.get(state.z) : world().models[0];
  const validOrder = (r,s) => r.kind==='delta'?/^[BO]{3}$/.test(s):r.kind==='rush' && [...s].sort().join('')==='ABCD';
  const pathFor = (r,s) => {
    const p=r.path;
    if (r.kind==='delta') return p.map((a,i)=>s[(i-2)/3]==='O' && r.forks[i] ? r.forks[i]:a);
    if (r.kind==='rush') return [p[0],...[...s].map(c=>p[1+letters.indexOf(c)]),p[5]];
    return p;
  };
  const permutations = list => list.length===1 ? [list] : [...list].flatMap(c=>permutations(list.replace(c,'')).map(rest=>c+rest));
  const rushOrders=permutations('ABCD');
  // Same link graph and turn limit as FrontierRoadbook.possible in Godot.
  function possible(w,path,i) {
    if (i<0 || i>=letters.length || path.length>=atlas.max || path.includes(letter(i))) return false;
    if (!path) return true;
    const tail=letters.indexOf(path.at(-1));
    if (!w.links[tail].includes(i)) return false;
    if (path.length===1) return true;
    const a=w.nodes[letters.indexOf(path.at(-2))], b=w.nodes[tail], c=w.nodes[i];
    return (b[0]-a[0])*(c[0]-b[0])+(b[1]-a[1])*(c[1]-b[1]) >= -0.84*distance(a,b)*distance(b,c);
  }
  function allowed(w,path) {
    return path.length>=atlas.min && path.length<=atlas.max &&
      [...path].every((c,i)=>possible(w,path.slice(0,i),letters.indexOf(c)));
  }
  function parseCard(code) {
    const raw=code.trim().toUpperCase();
    const z=order.find(k=>raw.startsWith(prefix(k)));
    if (!z || !allowed(regions[z],raw.slice(3))) return null;
    return {z,path:raw.slice(3)};
  }
  function activities(z) {
    if (missions.has(z)) return missions.get(z);
    const w=regions[z], items=[];
    const free='free.'+z;
    const add=(name,group,id,point,intro,tips,link,path=[],stats='')=>items.push({name,group,id,point,intro,tips,link,path,stats});
    add('Exploration libre','Repérage',0,null,w.intro,'Les triangles signalent les passages entre territoires. Les cercles indiquent les six relais. Touchez un repère pour le sélectionner.',free);
    add(w.story[1],'La treizième place',0,w.sites[w.story[0]][0],w.story[2]+' vous attend à '+w.sites[w.story[0]][1]+'. Retrouvez ce relais et la porte de '+regions[w.ports[0][1]].name+'.','Dans le journal, choisissez de suivre la trace pour afficher la prochaine étape.','story.'+z,[w.sites[w.story[0]][0],w.ports[0][0]]);
    add(w.fauna[1],'Carnet du ciel',0,w.sites[w.fauna[0]][0],w.fauna[3],'À moins de 105 m du site, ouvrez le studio photo depuis la pause. Sélectionnez Faune, puis '+w.fauna[2].toLowerCase()+'. Cadrez le corps entier et validez avec Carnet.','wild.'+z,[],w.fauna[2]);
    add(w.freight.name,'Escorte',0,null,w.freight.intro,'Tenez le sillage de chacun des trois cargos pendant '+w.freight.link+' s. Or en '+w.freight.goal+' s ou moins.','ship.'+z,w.freight.path,km(w.freight.path));
    w.mail.forEach((j,i)=>{
      const p=j.sites.map(k=>w.sites[k][0]);
      add(j.name,'Courrier',i,p[0],j.client+' · '+j.intro,'Sceau · '+j.seal+'.','mail.'+z+'.'+j.id,p,km(p));
    });
    w.wells.forEach(([p,name,goal],i)=>add(name,w.phenomenon,i,p,'Traversez le centre du phénomène à plus de '+atlas.windMin+' km/h. Un passage propre recharge le réacteur.','Choisissez la météo sur la carte de pause pour changer de cible. Hors livraison et escorte.',free+'.'+(30+i),[],'Or · '+goal+' km/h'));
    w.gaps.forEach(([p,name,goal],i)=>add(name,'Sauts',i,p,'Traversez la rampe violette à plus de 87 km/h pour décoller.','Préparez votre accélération avant la rampe et visez une réception sans contact.',free+'.'+(12+i),[],'Or · '+goal+' m'));
    w.lanes.forEach(([a,b,name,id],i)=>add(name,'Voies hautes',i,a,'Cette voie surélevée longe '+routes.get(id).route.name+'.','Entrez par l’une des deux extrémités, puis traversez la voie entière pour recharger le réacteur.',free+'.'+(18+i),[a,b],Math.round(distance(a,b))+' m'));
    w.ports.forEach(([p,to],i)=>add('Vers '+regions[to].name,'Portes',i,p,'Entrez sous la porte au sol pour traverser vers '+regions[to].name+'.','Une fois sur place, utilisez la commande d’action, puis confirmez Franchir. Terminez tout courrier ou escorte en cours.',free+'.'+(26+i)));
    w.sites.forEach(([p,name,intro],i)=>add(name,'Relais',i,p,intro,'Rejoignez le faisceau dans un rayon de 48 m. Collectez les six signaux de ce monde pour gagner sa peinture.',free+'.'+i));
    missions.set(z,items);
    return items;
  }
  function openToken(raw) {
    if (!raw || raw.length>48) return false;
    const card=parseCard(raw);
    if (card) {
      state.z=card.z; cards.set(card.z,card.path); state.mode='special'; return true;
    }
    const [mode,id,extra,...unknown]=raw.split('.');
    if (unknown.length) return false;
    if (mode==='race' && routes.has(id)) {
      const match=routes.get(id);
      if (extra!==undefined && !validOrder(match.route,extra)) return false;
      state.z=match.z; state.index=match.index; state.mode='race';
      if (extra) orders.set(id,extra); else orders.delete(id);
      return true;
    }
    if (mode==='raid' && Object.hasOwn(raids,id)) {
      if (extra!==undefined && !/^[0-3]$/.test(extra)) return false;
      state.mode='raid'; state.raid=raidIds.indexOf(id); state.leg=Number(extra||0);
      selectLeg(); return true;
    }
    if (!order.includes(id)) return false;
    const index=activities(id).findIndex(m=>m.link===raw);
    if (index<0) return false;
    state.mode='free';state.z=id;state.mission=index;
    return true;
  }
  const raidIds=atlas.raidOrder;
  function selectLeg() {
    const stage=routes.get(raids[raidIds[state.raid]][2][state.leg]);
    state.z=stage.z; state.index=stage.index;
  }
  function recenter() { state.x=state.y=0;state.zoom=1; }
  function pickWorld(z) {
    if (state.z!==z) recenter();
    state.z=z;
    if (state.mode==='raid') state.mode='race';
    if (state.mode==='free') state.mission=0;
    render();
  }
  function setMode(mode) {
    if (mode==='raid') selectLeg();
    state.mode=mode; recenter(); render();
  }
  function showTip(label,text) {
    const wrap=$('tip');
    wrap.replaceChildren();
    make(wrap,'strong',label);
    wrap.append(document.createTextNode(text));
  }
  function selectList(items,current,action,title) {
    const pick=()=>action(Number(list.value));
    press(options,'prev','‹',()=>action((current+items.length-1)%items.length)).setAttribute('aria-label','Précédent');
    const list=make(options,'select');
    list.id='itinerary';
    list.setAttribute('aria-label',title);
    items.forEach((word,index)=>{
      const option=make(list,'option',word);
      option.value=String(index);option.selected=current===index;
    });
    list.onchange=()=>{pick();$('itinerary').focus({preventScroll:true})};
    press(options,'next','›',()=>action((current+1)%items.length)).setAttribute('aria-label','Suivant');
    $('prev').className=$('next').className='number';
  }
  function title(type,name,intro,stats) {
    $('kind').textContent=type;$('task').textContent=name;$('intro').textContent=intro;$('distance').textContent=stats;
  }
  function setOrder(value) { orders.set(chart().id,value);render(); }
  function fork(i) {
    const current=[...picks()];
    current[i]=current[i]==='O'?'B':'O';
    setOrder(current.join(''));
  }
  const first=c=>setOrder(c+picks().replace(c,''));
  function itinerary() {
    const r=chart(), plan=picks(), path=pathFor(r,plan);
    selectList(world().routes.map((item,k)=>number(k)+'   '+item.name),state.index,i=>{state.index=i;render()},'Itinéraire');
    ticket='race.'+r.id;
    if (r.kind!=='sprint') ticket+='.'+plan;
    const kind=({sprint:'Sprint',delta:'Delta',rush:'Ruée'})[r.kind];
    title(kind+'   /   '+(r.kind==='sprint'?(path.length-1)+' balises':r.kind==='delta'?'3 fourches':'4 signaux'),r.name,r.intro,km(path));
    const row=make(choices,'div',undefined,'line');
    if (r.kind==='delta') {
      [2,5,8].forEach((k,i)=>{
        const alt=plan[i]==='O', line=[r.path[k-1],r.path[k],r.path[k+1]];
        const gain=Math.round(metres([line[0],r.forks[k],line[2]])-metres(line));
        const btn=press(row,'fork'+i,number(i)+'   '+(alt?'Or':'Bleue'),()=>fork(i),alt);
        btn.className='fork';make(btn,'small',alt?'+'+gain+' m · boost':'Court');
        btn.title=alt?'Prendre la voie courte':'Recharger en passant par la porte or';
      });
      showTip('Votre ligne · '+[...plan].join('  ›  '),'Touchez une fourche pour alterner entre la voie courte et la recharge. Le radar suivra ce choix. En piste, vous pourrez passer par l’autre porte.');
    } else if (r.kind==='rush') {
      [...'ABCD'].forEach(c=>press(row,'rush'+c,c+'  ·  '+(plan.indexOf(c)+1),()=>first(c),plan[0]===c));
      const tools=make(choices,'div',undefined,'line');
      press(tools,'reverse','Inverser',()=>setOrder([...plan].reverse().join('')));
      press(tools,'fast','Au plus court',()=>setOrder(rushOrders.reduce((a,b)=>metres(pathFor(r,a))<=metres(pathFor(r,b))?a:b)));
      showTip('Signaux · '+[...plan].join('  ›  '),'Touchez une lettre pour la placer en tête. Dans le jeu, Cible modifie la prochaine direction. Le dernier signal ouvre l’arrivée.');
    } else {
      const crossing=world().fords.find(f=>f[2]===r.id);
      if (crossing) {
        const label=make(row,'label','Horloge de marée · ','clock');
        const readout=make(label,'output');
        const slider=make(label,'input');slider.type='range';slider.min=0;slider.max=crossing[5];slider.value=0;
        slider.setAttribute('aria-label','Temps de course en secondes');
        const update=()=>{
          const t=Number(slider.value),high=-Math.cos(2*Math.PI*(t+crossing[4])/crossing[5])>=-1e-10;
          readout.textContent=t+' s · '+(high?'Haute':'Basse');
          showTip(crossing[1],(high?'À marée haute, la digue dorée évite le chenal.':'À marée basse, la ligne directe redevient rapide.')+' Le curseur simule l’heure de passage.');
          state.high=high;draw();
        };
        slider.oninput=update;update();
      } else {
        const lane=world().lanes.find(l=>l[3]===r.id);
        showTip('Niveau '+r.grade+' sur 4',lane?'Recherchez la voie rose « '+lane[2]+' ». Parcourez-la en entier pour gagner une recharge à la sortie.':'Les portes imposent un ordre de passage. Entre deux balises, la trajectoire est libre.');
      }
    }
  }
  function raid() {
    const id=raidIds[state.raid],r=raids[id],route=chart();
    selectList(raidIds.map((key,i)=>number(i)+'   '+raids[key][0]),state.raid,i=>{state.raid=i;state.leg=0;selectLeg();recenter();render()},'Raid');
    ticket='raid.'+id;
    const total=r[2].reduce((dist,key)=>dist+metres(routes.get(key).route.path),0);
    title('Raid  /  4 étapes',r[0],r[1],lengths.format(total/1000)+' km');
    const steps=make(choices,'div',undefined,'legs');
    r[2].forEach((key,i)=>{
      const item=routes.get(key);
      const button=press(steps,'leg'+i,'',()=>{state.leg=i;selectLeg();recenter();render()},i===state.leg);
      make(button,'small',number(i)+'  /  '+regions[item.z].name);
      button.append(document.createTextNode(item.route.name));
    });
    showTip('Peinture · '+r[3],route.name+'   ·   '+km(route.path)+' sur la ligne de référence. Les quatre étapes se courent dans la même catégorie.');
  }
  function explore(){
    const items=activities(state.z),m=items[state.mission];
    selectList(items.map(it=>it.group+'   /   '+it.name),state.mission,i=>{state.mission=i;recenter();render()},'Sortie libre et missions');
    title(m.group,m.name,m.intro,m.stats);
    ticket=m.link;
    if (m.link.startsWith('mail.')) {
      const job=world().mail[m.id];
      make(choices,'p',job.sites.map(i=>world().sites[i][1]).join('   ›   '),'footpath');
    } else {
      const row=make(choices,'div',undefined,'line edit');
      const list=[['Repérage','Relais'],['Escorte','Escorte'],['Courrier','Courrier'],[world().phenomenon,'Météo'],['Sauts','Sauts']];
      for(const [group,name] of list) {
        const k=items.findIndex(i=>i.group===group);
        press(row,'tab'+k,name,()=>{state.mission=k;recenter();render()},m.group===group);
      }
    }
    showTip(m.group==='Carnet du ciel'?world().sites[world().fauna[0]][1]:'En exploration',m.tips);
  }
  function draft(next){
    cards.set(state.z,next); render();
  }
  function routeCode(){
    const w=world(),p=currentCard(), points=[...p].map(c=>w.nodes[letters.indexOf(c)]), valid=allowed(w,p);
    const models=['Courte','Sinueuse','Longue'];
    const row=make(options,'div',undefined,'line');
    models.forEach((name,i)=>press(row,'model'+i,name,()=>draft(w.models[i]),p===w.models[i]));
    title('Atelier  /  '+p.length+' sur '+atlas.max,'Tracer une spéciale','Touchez les lettres ou faites glisser le doigt de point en point. Les pointillés indiquent les liaisons possibles.',km(points));
    const actions=make(choices,'div',undefined,'line edit');
    press(actions,'undo','Retirer',()=>draft(p.slice(0,-1))).disabled=!p.length;
    press(actions,'reverse','Inverser',()=>draft([...p].reverse().join(''))).disabled=p.length<2;
    press(actions,'clear','Vider',()=>draft('')).disabled=!p.length;
    const input=make(choices,'div',undefined,'line code');
    const code=make(input,'input');code.maxLength=22;code.autocomplete='off';code.id='routecode';code.spellcheck=false;code.value=prefix(state.z)+p;
    code.setAttribute('aria-label','Code de spéciale à copier ou à charger');
    const load=()=>{
      const card=parseCard(code.value);
      if (!card){
        showTip('Code refusé','Vérifiez la région, les lettres, les obstacles et l’angle du virage. Votre tracé est conservé.');
        code.focus();code.select();return;
      }
      state.z=card.z; recenter();draft(card.path);
    };
    code.onkeydown=e=>{if(e.key==='Enter') load()};
    press(input,'load','Charger',load);
    press(input,'copycode','Copier',()=>copy(prefix(state.z)+p,'Code copié.')).disabled=!valid;
    const next=w.nodes.map((q,i)=>possible(w,p,i)?letter(i):'').join('');
    let tip='En jeu, vous pourrez choisir un chrono solo ou une grille de huit. Le tracé restera un brouillon jusqu’à son enregistrement.';
    if(p.length===atlas.max) tip='Le parcours atteint la limite de 15 points. Vous pouvez le tester ou le partager.';
    else if(!next) tip='Plus de sortie possible. Retirez le dernier point pour ouvrir une autre voie.';
    else if(!valid) tip='Il manque '+(atlas.min-p.length)+' point'+(p.length<atlas.min-1?'s':'')+' pour ouvrir le tracé en jeu.';
    showTip(valid?'Code compatible avec le jeu':'Minimum 4 points',tip);
    ticket=valid?prefix(state.z)+p:'';
  }
  async function copy(value,success) {
    const result=$('status');
    try{
      await navigator.clipboard.writeText(value);
      result.textContent=success;
    } catch {
      result.textContent='Copiez le texte sélectionné.';
      const manual=make(result,'input');
      manual.readOnly=true;manual.value=value;manual.setAttribute('aria-label','Texte à copier');
      manual.focus();manual.select();
    }
  }
  // Raster hill shading from the 96 × 96 survey sampled by the game. No
  // downloaded tiles, third-party maps or parallel procedural terrain.
  function relief(){
    if (renderTerrain===state.z) return;
    renderTerrain=state.z;
    const n=atlas.resolution,binary=atob(world().relief),s=(n-1)*6;
    floor.width=floor.height=s;
    const layer=paint.createImageData(s,s), array=layer.data;
    const at=(x,y)=>(binary.charCodeAt(y*n+x)-128)*.25;
    const hue=world().tint.match(/[0-9a-f]{2}/ig).map(word=>parseInt(word,16));
    const wet=['nacre','vesper','ione'].includes(state.z), band=state.z==='kharis'?6:3.75;
    for(let j=0;j<s;j++)for(let i=0;i<s;i++){
      const x=Math.floor(i/6),y=Math.floor(j/6),u=(i%6)/6,v=(j%6)/6;
      const a=at(x,y),b=at(x+1,y),c=at(x,y+1),d=at(x+1,y+1);
      const h=(a*(1-u)+b*u)*(1-v)+(c*(1-u)+d*u)*v;
      const slope=(a-b)*.128+(a-c)*.16;
      const contour=Math.abs(h/band-Math.round(h/band));
      const l=.08+.054*Math.tanh(h/11)+.046*Math.tanh(slope)+(contour<.05?.114*(1-contour/.05):0);
      const shade=wet&&h<0, k=4*(i+j*s);
      array[k]=shade?10:9+l*hue[0];array[k+1]=shade?57-h:24+l*hue[1];array[k+2]=shade?82-h:42+l*hue[2];array[k+3]=255;
    }
    paint.putImageData(layer,0,0);
  }
  function clamp(x,min,max){return Math.max(min,Math.min(x,max))}
  function draw(){
    const r=chart(), w=world(), bounds=radius/state.zoom;
    const rect=map.getBoundingClientRect();
    if (!rect.width) return; // ResizeObserver retries after layout.
    const dpr=Math.min(2,window.devicePixelRatio || 1);
    const width=Math.max(1,Math.round(rect.width*dpr));
    if(terrain.width!==width) terrain.width=terrain.height=width;
    const ratio=width/(2*bounds), small=1/state.zoom;
    const x0=state.x-bounds,y0=state.y-bounds;
    ctx.setTransform(ratio,0,0,ratio,-x0*ratio,-y0*ratio);
    ctx.fillStyle='#061322';ctx.fillRect(-radius,-radius,2*radius,2*radius);
    relief();ctx.drawImage(floor,-extent,-extent,2*extent,2*extent);
    ctx.strokeStyle='#cafaff28';ctx.lineWidth=1.6*small;
    for(let i=-extent;i<=extent;i+=240){
      ctx.beginPath();ctx.moveTo(i,-extent);ctx.lineTo(i,extent);ctx.moveTo(-extent,i);ctx.lineTo(extent,i);ctx.stroke();
    }
    ctx.lineWidth=3.5*small;ctx.strokeStyle=w.tint+'72';ctx.strokeRect(-extent,-extent,2*extent,2*extent);
    for(const [x,y,size] of w.rocks) {
      ctx.beginPath();ctx.arc(x,y,size,0,2*Math.PI);
      ctx.fillStyle='#081223b9';ctx.fill();ctx.strokeStyle=w.tint+'65';ctx.stroke();
    }
    svg.setAttribute('viewBox',[x0,y0,2*bounds,2*bounds].join(' '));
    svg.replaceChildren();targets.replaceChildren();$('legend').replaceChildren();
    function shape(tag,attrs) {
      const node=document.createElementNS('http://www.w3.org/2000/svg',tag);
      for(const [name,value] of Object.entries(attrs))node.setAttribute(name,String(value));
      svg.appendChild(node);
      return node;
    }
    const ink=colours.dark,c=colours;
    function line(points,col,width=9,dash=false,opacity=1,solid=false) {
      if(points.length<2)return;
      const data={points:points.map(p=>p.join(',')).join(' '),fill:'none','stroke-linecap':'round','stroke-linejoin':'round',opacity};
      if(dash)data['stroke-dasharray']=(20*small)+' '+(18*small);
      if(!solid)shape('polyline',{...data,stroke:ink,'stroke-width':(width+10)*small});
      shape('polyline',{...data,stroke:col,'stroke-width':width*small});
    }
    function marker(p,tint,txt='',size=17,square=false){
      const [x,y]=p,rad=size*small;
      const data={stroke:ink,'stroke-width':7*small,fill:tint};
      if(square) shape('rect',{...data,x:x-rad,y:y-rad,width:rad*2,height:rad*2,transform:'rotate(45 '+x+' '+y+')'});
      else shape('circle',{...data,cx:x,cy:y,r:rad});
      if(txt){
        const t=shape('text',{x,y});t.style.fontSize=44*small+'px';t.textContent=txt;
      }
    }
    // Unlike the letter A, the chequered flag is not a selectable signal.
    function arrival(p) {
      const px=small*Math.max(1,370/rect.width);
      const group=shape('g',{transform:'translate('+p.join(' ')+') scale('+px+')'});
      group.append(shape('circle',{r:44,stroke:ink,'stroke-width':6,fill:c.white}));
      for (let i=0;i<9;i+=2)group.append(shape('rect',{x:(i%3)*16-24,y:Math.floor(i/3)*16-24,width:16,height:16,fill:ink}));
    }
    function target(id,p,text,why,col,action,flags={}){
      const left=(p[0]-x0)/(bounds*2),top=(p[1]-y0)/(bounds*2);
      if(left<.024||left>.976||top<.024||top>.976)return;
      const b=press(targets,'pin'+id,text,action,flags.pressed);
      b.style.setProperty('--ic',col);
      b.style.left=left*100+'%';b.style.top=top*100+'%';
      b.className=flags.cls||'';b.disabled=!!flags.disabled;
      b.title=why;b.setAttribute('aria-label',why);
    }
    function guide(path,tone=c.line){
      line(path,tone,12);
      path.slice(1).forEach((p,k)=>{
        const a=path[k],ox=(p[0]+a[0])*.5,oy=(p[1]+a[1])*.5;
        if(distance(p,a)*state.zoom<110)return;
        shape('path',{d:'M -19 -18 L 25 0 L -19 18 L -8 0 Z',transform:'translate('+ox+' '+oy+') rotate('+Math.atan2(p[1]-a[1],p[0]-a[0])*180/Math.PI+') scale('+small+')',fill:c.white,stroke:ink,'stroke-width':4});
      });
    }
    function legend(swatch,text,symbol='●'){
      const l=make($('legend'),'span');const i=make(l,'i',symbol);i.style.setProperty('--swatch',swatch);
      l.append(document.createTextNode(text));
    }
    const race=state.mode==='race'||state.mode==='raid';
    const sprint=race&&r.kind==='sprint', flight=state.mode==='free', route=state.mode==='special';
    if (!route) {
      w.lanes.forEach(([a,b])=>line([a,b],c.lane,7,false,.77));
      w.caves.forEach(([p])=>shape('circle',{cx:p[0],cy:p[1],r:32,fill:'none',stroke:'#c7b5ee92','stroke-width':7*small,'stroke-dasharray':'12 9'}));
      w.fords.forEach(([p,label,id,path])=>{
        const isCurrent=sprint && r.id===id;
        line(path,c.gold,8,true,isCurrent?1:.42);
        marker(p,isCurrent && state.high?c.warn:c.mint,'',21,true);
      });
    }
    $('note').textContent='Distances entre balises, hors relief et évitements. Utilisez + pour agrandir, puis faites glisser la carte.';
    if (race) {
      const shared=state.mode==='race', plan=shared?picks():r.kind==='rush'?'ABCD':'BBB', path=pathFor(r,plan);
      r.pads.forEach(p=>marker(p,c.gold,'',13,true));
      if(r.kind==='delta') {
        [2,5,8].forEach((k,i)=>{
          const extra=plan[i]==='O';
          line([r.path[k-1],extra?r.path[k]:r.forks[k],r.path[k+1]],extra?c.line:c.gold,9,true,.95);
        });
      }
      guide(path);
      if(r.kind==='rush') {
        [...'ABCD'].forEach((key,i)=>{
          const p=r.path[i+1];
          if (shared) target(key,p,key,'Viser '+key+' en premier',plan[0]===key?c.gold:c.line,()=>first(key),{pressed:plan[0]===key});
          else marker(p,c.line,key,37);
        });
        legend(c.gold,'Premier signal');legend(c.line,'Ordre proposé','↝');
      }else{
        path.slice(1,-1).forEach((p,i)=>{
          if (!r.forks[i+1]) marker(p,c.line,'',18);
        });
      }
      if(r.kind==='delta'){
        [2,5,8].forEach((k,i)=>{
          [r.path[k],r.forks[k]].forEach((p,o)=>{
            const shade=o?c.gold:c.line;
            if(shared)target(i+'-'+o,p,String(i+1),'Fourche '+(i+1)+' · '+(o?'Or':'Bleue'),shade,()=>{
              if(plan[i]!==('BO'[o]))fork(i);
            },{pressed:plan[i]==='BO'[o]});
            else marker(p,shade,'',24,!!o);
          });
        });
        legend(c.line,'Voie courte');legend(c.gold,'Recharge');
      }else if(sprint)legend(c.gold,'Induction','◆');
      marker(path[0],c.mint,r.kind==='rush'?'▶':'D',42);arrival(path.at(-1));
      legend(c.mint,'Départ');legend(c.white,'Arrivée','⚑');legend(c.lane,'Voie haute','━');
    } else if (flight) {
      const items=activities(state.z),m=items[state.mission];
      if (m.path.length) {
        if (m.group==='Escorte') line(m.path,c.gold,12);
        else guide(m.path,c.mint);
        if (m.link.startsWith('mail.') || m.link.startsWith('story.'))m.path.forEach((p,k)=>marker(p,c.gold,String(k+1),40));
        else if(m.point)marker(m.path.at(-1),c.white,'A',36);
      }
      const show=(point,tag,item,col)=>{
        target(tag+item.id,point,tag==='P'?'▲':String(item.id+1),item.name,col,()=>{state.mission=items.indexOf(item);render()},{cls:item===m?'current':''});
      };
      if (m.group==='Repérage'||m.group==='Relais'||m.group==='Portes'){
        items.filter(it=>it.group==='Portes').forEach(it=>show(it.point,'P',it,c.line));
        items.filter(it=>it.group==='Relais').forEach(it=>show(it.point,'R',it,c.gold));
        legend(c.gold,'Relais');legend(c.line,'Porte','▲');
      } else if(m.group===w.phenomenon||m.group==='Sauts'||m.group==='Voies hautes'){
        const colour=m.group==='Sauts'?c.violet:m.group===w.phenomenon?c.warn:c.lane;
        items.filter(it=>it.group===m.group).forEach(it=>show(it.point,'W',it,colour));
        legend(colour,m.group);
      } else if(!m.path.length && m.point){
        marker(m.point,w.tint,'◎',44);legend(w.tint,'Site d’observation');
      } else if (m.group==='Escorte') { marker(m.path[0],c.gold,'1',36);legend(c.gold,'Trajectoire du convoi'); }
      else legend(c.mint,'Étapes de la mission','↝');
      if (m.group!=='Voies hautes') legend(c.lane,'Voies hautes','━');
    } else {
      const path=stroke?.preview ?? currentCard(),points=[...path].map(c=>w.nodes[letters.indexOf(c)]);
      if(path.length)w.nodes.forEach((p,i)=>{if(possible(w,path,i))line([points.at(-1),p],c.off,6,true,.83,true)});
      $('trace').textContent=prefix(state.z)+path+'  ·  '+km(points);
      $('stepback').disabled=!path.length;
      guide(points);
      w.nodes.forEach((p,i)=>{
        const key=letter(i),last=path.endsWith(key),past=path.includes(key),can=possible(w,path,i);
        target(key,p,key,last?'Retirer '+key:'Ajouter '+key,last?c.gold:can?c.line:c.off,()=>draft(last?path.slice(0,-1):path+key),{cls:last?'end':past?'past':'',disabled:!can&&!last});
      });
      legend(c.line,'Tracé');legend(c.gold,'Dernier point');legend(c.off,'Prochain passage','┄');
      $('note').textContent='4 à 15 points différents. Chaque liaison mesure au plus 870 m, évite les obstacles et permet le virage.';
    }
    const span=state.zoom>=2?125:250;
    $('scale').textContent=span+' m';$('scale').style.width=100*span/(bounds*2)+'%';
    $('in').disabled=state.zoom>=3;$('out').disabled=state.zoom<=1;$('home').textContent=state.zoom+'×';
    map.classList.toggle('drag',state.zoom>1);
  }
  function render() {
    stroke=null;
    const w=world();
    $('sketch').hidden=state.mode!=='special';
    map.classList.toggle('sketching',state.mode==='special');
    if(active!==state.z){
      active=state.z;
      document.documentElement.style.setProperty('--accent',w.tint);
      $('landscape').style.setProperty('--art','url("'+new URL('../media/rivages/'+state.z+'.webp',document.baseURI).href+'")');
      $('region').textContent=number(order.indexOf(state.z))+'   /   '+w.region;
      $('zone').textContent=w.name;
      $('surface').textContent=w.surface;
    }
    for(const z of order) $('zone'+z).setAttribute('aria-pressed',String(z===state.z));
    for(const b of $('modes').children)b.setAttribute('aria-pressed',String(b.id==='mode'+state.mode));
    options.replaceChildren();choices.replaceChildren();$('tip').replaceChildren();$('status').replaceChildren();
    ticket='';state.high=false;
    if(state.mode==='special')routeCode();
    else if(state.mode==='free')explore();
    else if(state.mode==='raid')raid();
    else itinerary();
    const fly=$('fly');
    fly.setAttribute('aria-disabled',String(!ticket));
    $('share').disabled=!ticket;
    fly.querySelector('span').textContent=({race:'Ouvrir la course',free:'Ouvrir dans le jeu',raid:'Retrouver ce raid',special:'Tester dans le jeu'})[state.mode];
    const hash=ticket?'#atlas='+encodeURIComponent(ticket)+(state.mode==='raid'?'.'+state.leg:''):'';
    if(ticket){
      const onDisk=location.protocol==='file:';
      const game=new URL(onDisk?'https://mecha-overdrive.vercel.app/godot3d/mecha-overdrive':'../godot3d/mecha-overdrive.html',document.baseURI);
      game.hash='atlas='+encodeURIComponent(ticket);
      fly.href=game.href;
    }else fly.removeAttribute('href');
    if(location.hash!==hash && location.protocol!=='file:') {
      // Sandboxed previews may deny history updates. The ticket stays usable.
      try {history.replaceState(null,'',location.pathname+location.search+hash)} catch {}
    }
    href=(location.protocol==='file:'?'https://mecha-overdrive.vercel.app/docs/atlas-rivages':location.origin+location.pathname)+hash;
    document.title=w.name+' · '+$('task').textContent+' — MECHA OVERDRIVE';
    draw();
  }
  function pan(x,y){
    const limit=radius-radius/state.zoom;
    state.x=clamp(x,-limit,limit); state.y=clamp(y,-limit,limit);draw();
  }
  $('in').onclick=()=>{state.zoom=Math.min(3,state.zoom+1);pan(state.x,state.y)};
  $('out').onclick=()=>{state.zoom=Math.max(1,state.zoom-1);pan(state.x,state.y)};
  $('home').onclick=()=>{recenter();draw()};
  map.tabIndex=0;
  map.onkeydown=e=>{
    if(e.target!==map || state.zoom===1)return;
    const offsets={ArrowDown:[0,1],ArrowUp:[0,-1],ArrowLeft:[-1,0],ArrowRight:[1,0]};
    if (Object.hasOwn(offsets,e.key)){
      const [x,y]=offsets[e.key];pan(state.x+190*x/state.zoom,state.y+190*y/state.zoom);e.preventDefault();
    }
  };
  $('stepback').onclick=()=>draft(currentCard().slice(0,-1));
  // Touch input sends a compatibility click after pointerup, sometimes on
  // a replacement button. Keyboard activation has no pointer click count.
  let lastStroke=-Infinity;
  map.addEventListener('click',e=>{
    if(e.detail>0 && performance.now()-lastStroke<550 && state.mode==='special')e.stopPropagation();
  },true);
  map.onpointerdown=e=>{
    if (!e.isPrimary || e.button!==0 || drag || stroke) return;
    const hit=e.target.closest('button');
    if(state.mode==='special' && hit && !hit.disabled) {
      const key=hit.id.slice(3), path=currentCard(), tail=path.endsWith(key);
      // Keep the map stationary while dragging. Commit once on release so
      // sharing, the tally and the focus ring cannot move the next point.
      map.setPointerCapture(e.pointerId);
      stroke={id:e.pointerId,x:e.clientX,y:e.clientY,tail,moved:false,preview:tail?path:path+key};
      draw();
      return;
    }
    if(state.zoom<=1 || hit)return;
    map.setPointerCapture(e.pointerId);
    drag={id:e.pointerId,x:e.clientX,y:e.clientY,left:state.x,top:state.y};
  };
  map.onpointermove=e=>{
    if(stroke?.id===e.pointerId){
      if(!stroke.moved && Math.hypot(e.clientX-stroke.x,e.clientY-stroke.y)<6)return;
      stroke.moved=true;
      const rect=map.getBoundingClientRect(), unit=rect.width*state.zoom/(2*radius);
      const x=e.clientX-rect.x-rect.width*.5,y=e.clientY-rect.y-rect.height*.5;
      const w=world();
      let nearest=-1, near=Math.min(22,Math.max(12,rect.width*.04));
      w.nodes.forEach(([a,b],i)=>{
        const d=Math.hypot((a-state.x)*unit-x,(b-state.y)*unit-y);
        if(d<near){nearest=i;near=d}
      });
      if(possible(w,stroke.preview,nearest)){
        stroke.preview+=letter(nearest);
        draw();
      }
      return;
    }
    if(drag?.id!==e.pointerId)return;
    const unit=2*radius/(map.clientWidth*state.zoom);
    pan(drag.left+(drag.x-e.clientX)*unit,drag.top+(drag.y-e.clientY)*unit);
  };
  map.onlostpointercapture=map.onpointerup=map.onpointercancel=e=>{
    if(drag?.id===e.pointerId)drag=null;
    if(stroke?.id!==e.pointerId)return;
    const {tail,moved,preview}=stroke;
    stroke=null;
    if(e.type==='pointerup'){
      lastStroke=performance.now();
      draft(tail&&!moved?preview.slice(0,-1):preview);
    }
    else draw();
  };
  order.forEach((z,i)=>{
    const b=press($('worlds'),'zone'+z,'',()=>pickWorld(z));
    b.style.setProperty('--scene','url("'+new URL('../media/rivages/'+z+'.webp',document.baseURI).href+'")');
    b.style.setProperty('--color',regions[z].tint);
    make(b,'small',number(i));b.append(document.createTextNode(regions[z].name));
  });
  const labels={race:'Courses',free:'Exploration',raid:'Raids',special:'Spéciale'};
  for(const [key,name] of Object.entries(labels))press($('modes'),'mode'+key,name,()=>setMode(key));
  $('share').onclick=()=>copy(href,'Lien de la carte copié. Le destinataire pourra vérifier la trajectoire avant de lancer le jeu.');
  function receive(){
    const token=new URLSearchParams(location.hash.slice(1)).get('atlas');
    const invalid=token!==null && !openToken(token);
    recenter();render();
    if(invalid)$('status').textContent='Ce lien est inconnu ou incomplet. Choisissez un autre parcours.';
  }
  document.querySelector('.skip').onclick=e=>{
    e.preventDefault();
    $('moderace').focus();
    $('modes').scrollIntoView({block:'start'});
  };
  window.addEventListener('hashchange',receive);
  new ResizeObserver(()=>draw()).observe(map);
  receive();
  if ('serviceWorker' in navigator && /^https?:$/.test(location.protocol))
    navigator.serviceWorker.register('../service-worker.js').catch(()=>{});
})();
