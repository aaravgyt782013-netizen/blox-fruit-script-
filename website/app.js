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