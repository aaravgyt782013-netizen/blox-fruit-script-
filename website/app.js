const catalog = {
  Fruits: [
    ["Rocket","Common","Mobility","A starter fruit with movement-focused abilities."],
    ["Spin","Common","Natural","A basic fruit with simple spinning attacks."],
    ["Chop","Common","Natural","A utility fruit known for sword resistance."],
    ["Flame","Uncommon","Elemental","Fire-based attacks and ranged pressure."],
    ["Ice","Uncommon","Elemental","Control-focused abilities and freezing effects."],
    ["Light","Rare","Elemental","Fast travel and ranged light attacks."],
    ["Buddha","Legendary","Beast","A transformation often used for grinding."],
    ["Portal","Legendary","Natural","A mobility-focused fruit with teleportation."]
  ],
  Swords: [
    ["Katana","Common","Sword","A basic starter sword."],
    ["Dual Katana","Uncommon","Sword","A dual-wield starter option."],
    ["Triple Katana","Uncommon","Sword","A three-blade progression weapon."],
    ["Rengoku","Legendary","Sword","A sword associated with the Second Sea."],
    ["Shisui","Legendary","Sword","One of the legendary sword dealer blades."],
    ["Dark Blade","Mythical","Sword","A premium sword with multiple upgrade stages."]
  ],
  "Fighting Styles": [
    ["Combat","Starter","Fighting style","The default hand-to-hand style."],
    ["Dark Step","Uncommon","Fighting style","A kick-focused fighting style."],
    ["Water Kung Fu","Rare","Fighting style","A water-themed fighting style."],
    ["Electric","Rare","Fighting style","A lightning-themed fighting style."],
    ["Dragon Breath","Rare","Fighting style","A dragon-themed fighting style."],
    ["Superhuman","Legendary","Fighting style","An advanced style requiring multiple styles."]
  ],
  Accessories: [
    ["Black Cape","Uncommon","Accessory","A basic accessory option."],
    ["Tomoe Ring","Rare","Accessory","An accessory with an elemental theme."],
    ["Swan Glasses","Legendary","Accessory","A popular accessory from the Second Sea."],
    ["Pale Scarf","Legendary","Accessory","An accessory associated with late-game content."],
    ["Pilot Helmet","Legendary","Accessory","A mobility-oriented accessory."]
  ]
};
let category="Fruits", favorites=new Set(JSON.parse(localStorage.getItem("walvers-saved")||"[]")), savedOnly=false;
const grid=document.querySelector("#entryGrid"), search=document.querySelector("#searchInput"), count=document.querySelector("#resultCount"), savedBtn=document.querySelector("#favoritesToggle");
function render(){
  const term=search.value.trim().toLowerCase();
  const rows=(catalog[category]||[]).filter(([name,rarity,type,desc])=>(!term||[name,rarity,type,desc].join(" ").toLowerCase().includes(term))&&(!savedOnly||favorites.has(category+":"+name)));
  count.textContent=category.toUpperCase()+" · "+rows.length+" ENTRIES";
  grid.innerHTML=rows.length?rows.map(([name,rarity,type,desc])=>{const key=category+":"+name,active=favorites.has(key);return `<article class="entry-card"><span class="entry-type">${type.toUpperCase()}</span><h3>${escapeHTML(name)}</h3><p>${escapeHTML(desc)}</p><div class="entry-foot"><span>${escapeHTML(rarity)}</span><button class="save-entry ${active?"saved":""}" data-save="${escapeHTML(key)}" aria-label="${active?"Remove saved":"Save"} ${escapeHTML(name)}" title="Save entry">${active?"♥":"♡"}</button></div></article>`}).join(""):'<div class="empty-state">No entries found. Try another search or turn off Saved only.</div>';
}
function escapeHTML(value){return String(value).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));}
document.querySelectorAll(".tab").forEach(button=>button.addEventListener("click",()=>{category=button.dataset.category;document.querySelectorAll(".tab").forEach(tab=>{const active=tab===button;tab.classList.toggle("active",active);tab.setAttribute("aria-selected",String(active));});render();}));
search.addEventListener("input",render);
savedBtn.addEventListener("click",()=>{savedOnly=!savedOnly;savedBtn.setAttribute("aria-pressed",String(savedOnly));savedBtn.textContent=savedOnly?"♥ Showing saved":"♡ Saved only";render();});
grid.addEventListener("click",event=>{const button=event.target.closest("[data-save]");if(!button)return;const key=button.dataset.save;if(favorites.has(key))favorites.delete(key);else favorites.add(key);localStorage.setItem("walvers-saved",JSON.stringify([...favorites]));render();});
const fields={playStyle:"previewStyle",buildFruit:"previewFruit",buildStyle:"previewFighting",buildSword:"previewSword",statFocus:"previewStats"};
Object.entries(fields).forEach(([inputId,outputId])=>document.getElementById(inputId).addEventListener("change",event=>document.getElementById(outputId).textContent=event.target.value));
document.querySelector("#copyBuild").addEventListener("click",async()=>{
 const lines=["WALVERS HUB — MY BUILD", "Play style: "+playStyle.value,"Fruit: "+buildFruit.value,"Fighting style: "+buildStyle.value,"Sword: "+buildSword.value,"Stat focus: "+statFocus.value];
 const status=document.querySelector("#buildStatus");
 try{await navigator.clipboard.writeText(lines.join("\n"));status.textContent="Build notes copied to clipboard.";}
 catch{status.textContent="Clipboard unavailable. You can copy the build details from the preview.";}
});
render();
const seaPlans={
 "First Sea":{kicker:"BEGINNER ROUTE",title:"Start your journey.",description:"Learn the controls, build your first setup, and work through early island progression.",tasks:["Learn combat, dash, and movement controls","Choose a fruit that suits your play style","Complete quests and explore each island","Save Beli and fragments for future progression","Prepare for the level requirement to enter Second Sea"]},
 "Second Sea":{kicker:"MID-GAME ROUTE",title:"Build your power.",description:"Explore the Second Sea, unlock key systems, and prepare for harder bosses and raids.",tasks:["Unlock the Second Sea and explore the main islands","Work toward a useful fighting style upgrade","Learn raid and awakening requirements","Check accessory and sword unlock routes","Prepare the level requirement and travel route for Third Sea"]},
 "Third Sea":{kicker:"ENDGAME ROUTE",title:"Master the endgame.",description:"Organize your endgame goals: advanced races, sea events, bosses, and mastery builds.",tasks:["Review Race V3 and V4 prerequisites","Prepare a crew and equipment for sea events","Track Leviathan preparation and materials","Plan boss unlocks including rip_indra","Set a mastery goal for your main build"]}
};
let activeSea="First Sea";
const seaTasks=document.querySelector("#seaTasks");
function renderSea(){
 const plan=seaPlans[activeSea];document.querySelector("#seaKicker").textContent=plan.kicker;document.querySelector("#seaTitle").textContent=plan.title;document.querySelector("#seaDescription").textContent=plan.description;
 seaTasks.innerHTML=plan.tasks.map((task,i)=>{const key="walvers-sea-"+activeSea+"-"+i,done=localStorage.getItem(key)==="1";return `<label class="task-row ${done?"done":""}"><input type="checkbox" data-sea-task="${i}" ${done?"checked":""}><span>${task}</span></label>`}).join("");updateSeaProgress();
}
function updateSeaProgress(){const boxes=[...seaTasks.querySelectorAll("input")],done=boxes.filter(x=>x.checked).length;document.querySelector("#progressText").textContent=done+" / "+boxes.length+" completed";document.querySelector("#progressBar").style.width=(done/Math.max(1,boxes.length)*100)+"%";}
document.querySelectorAll(".sea-tab").forEach(btn=>btn.addEventListener("click",()=>{activeSea=btn.dataset.sea;document.querySelectorAll(".sea-tab").forEach(b=>{const on=b===btn;b.classList.toggle("active",on);b.setAttribute("aria-selected",String(on));});renderSea();}));
seaTasks.addEventListener("change",e=>{if(!e.target.matches("[data-sea-task]"))return;localStorage.setItem("walvers-sea-"+activeSea+"-"+e.target.dataset.seaTask,e.target.checked?"1":"0");e.target.closest(".task-row").classList.toggle("done",e.target.checked);updateSeaProgress();});
function makeChecks(id,items,prefix){const el=document.getElementById(id);el.innerHTML=items.map((label,i)=>{const key="walvers-"+prefix+"-"+i,done=localStorage.getItem(key)==="1";return `<label><input type="checkbox" data-check-key="${key}" ${done?"checked":""}><span>${label}</span></label>`}).join("");}
makeChecks("leviTasks",["Reach the appropriate sea and progression stage","Review current Leviathan event requirements","Coordinate a crew and designated roles","Prepare boats, equipment, and supplies","Track scales and related upgrade materials"],"levi");
makeChecks("raceTasks",["Review current Race V3 unlock requirements","Complete the required race quest and boss steps","Gather the required currency and materials","Review Race V4 puzzle and trial prerequisites","Coordinate trial timing with eligible players"],"race");
document.querySelectorAll("[data-check-key]").forEach(box=>box.addEventListener("change",()=>localStorage.setItem(box.dataset.checkKey,box.checked?"1":"0")));
const masteryGoal=document.querySelector("#masteryGoal"),masteryTarget=document.querySelector("#masteryTarget"),masteryHint=document.querySelector("#masteryHint");
function updateMastery(){masteryHint.textContent="Goal saved locally: "+masteryGoal.value+" · Target: "+masteryTarget.value+" mastery. Track actual progress in-game.";}
[masteryGoal,masteryTarget].forEach(el=>el.addEventListener("change",updateMastery));
renderSea();updateMastery();
