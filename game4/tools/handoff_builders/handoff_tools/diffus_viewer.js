// Paste into the Diffus tab (javascript_tool). Shows finished renders full-window so a screenshot captures them clean.
// 1. Scroll the results list to the end so the newest renders load.
const sc=[...document.querySelectorAll('div')].filter(d=>d.scrollHeight>d.clientHeight+50 && d.scrollHeight>3000);
sc.forEach(d=>d.scrollTop=d.scrollHeight-900);
await new Promise(r=>setTimeout(r,4000));
// 2. Collect the big renders. The 1568 px filter skips the reference screenshots you uploaded.
window.__all=[...document.querySelectorAll('img')].filter(i=>i.naturalWidth>1400 && i.naturalWidth!=1568 && !i.closest('#__ov'));
// 3. __grid([k]) shows render k alone, __grid([n-2,n-1]) shows the last pair side by side.
window.__grid=(ks)=>{let o=document.getElementById('__ov'); if(!o){o=document.createElement('div');o.id='__ov';document.body.appendChild(o);}
 o.style.cssText='position:fixed;left:0;top:0;width:100vw;height:100vh;background:#fff;z-index:999999;display:flex;gap:4px'; o.innerHTML='';
 ks.forEach(k=>{const im=document.createElement('img'); im.src=window.__all[k].src; im.style.cssText='flex:1;min-width:0;height:100%;object-fit:contain'; o.appendChild(im);}); return ks.length};
const n=window.__all.length; __grid([n-2,n-1]); n
// Hide it before clicking anything on the page:  document.getElementById('__ov').style.display='none'
