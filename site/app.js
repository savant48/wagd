{
const $=i=>document.getElementById(i),big=$('big'),img=big.querySelector('img');
const show=(l,keep)=>{for(const x of['uk','en']){$(x).hidden=x!==l;$('b-'+x).setAttribute('aria-pressed',x===l)}
document.documentElement.lang=l;$('shut').ariaLabel=l==='uk'?'Закрити':'Close';if(!keep)try{localStorage.rmfLang=l}catch{}};
const fromHash=()=>{const m=location.hash.match(/(?:^#|-)(uk|en)$/);if(!m)return false;show(m[1],true);const e=$(location.hash.slice(1));if(e&&!e.matches('.lang'))e.scrollIntoView();return true};
let saved;try{saved=localStorage.rmfLang}catch{}
if(!fromHash())show(saved||(/^(uk|ru|be)/.test(navigator.language)?'uk':navigator.language?'en':'uk'),true);
addEventListener('hashchange',fromHash);
for(const b of document.querySelectorAll('.top button'))b.onclick=()=>show(b.dataset.l);
for(const b of document.querySelectorAll('.shot'))b.onclick=()=>{const s=b.firstElementChild;img.src=s.src;img.alt=s.alt;img.style.setProperty('--w',s.getAttribute('width')+'px');big.showModal()};
$('shut').onclick=()=>big.close();big.onclick=e=>{if(e.target===big||e.target.className==='scroll')big.close()};
}
