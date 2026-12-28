#!/usr/bin/env python3
"""Try Buttons as a phone would run it, with no phone: the built page, in a headless browser, with a pretend phone.

    tools/try_page.py STEPS.js [--budget MS] [--fetch FILE]

Builds the Android app (vml apk), takes its page out, puts a pretend phone behind it (window.VisualisedDevice: it
notes what the app asks of the TV and what it says, and answers "ok") and a pretend face for the head pointer,
runs the steps, and prints what they noted. STEPS.js is JavaScript giving `steps`, a list of functions done one
every 350 ms (null: wait a turn), using:

    tap("Volume up")     touch the last thing on show whose words start with that     press()   touch the status line
    type(0, "Hello")     put words in the first (0) or second (1) box on show         kind("wait")   the Does: button, to that
    snap("label")        note everything on show        note("...")   note anything   lit()   the tile lit by the highlight
    first()  stat()  bg("Yes")    the top three things, the status line, a thing's colour
    aim(x, y)            point the pretend face there (after the head pointer is on)   hot()   what it is pointing at

--fetch FILE is what "Get the latest tiles" is given (default boards/all.json). It needs Chromium, and Visualised
beside this folder (../vml-github) or installed.
"""
import html
import json
import re
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
VML = HERE.parent / "vml-github"

PHONE = r"""<script>
window.__notes=[];window.onerror=(m,src,l)=>{window.__notes.push("ERROR "+m+" @"+l)};
const T0=performance.now(); const at=()=>"@"+(Math.round((performance.now()-T0)/100)/10)+"s ";
const FETCHED=%s;
window.__NOSE={x:0.5,y:0.5};
window.__HM_FAKE={detectForVideo(){const lm=[];for(let i=0;i<160;i++)lm.push({x:0.5,y:0.5});lm[1]={x:window.__NOSE.x,y:window.__NOSE.y};lm[10]={x:0.5,y:0.3};lm[152]={x:0.5,y:0.63};return {faceLandmarks:[lm],faceBlendshapes:[{categories:[]}]}}};
window.VisualisedDevice={
 androidTv(id,what,a,b){ if(what!="find") window.__notes.push(at()+"TV "+what+" ["+a+"] ["+b+"]"); setTimeout(()=>window.vmlFromPhone("tv:"+id, what=="find"?'[{"host":"10.0.0.9","kind":"androidtv"}]':(what=="pair"?"code":(what=="code"?"paired":"ok")),""),50)},
 // The network, when a test gives one (window.__LAN = { hosts: { "10.0.0.23": { ports: [55000], panasonic: true, name, model } } }):
 // what LanScan finds, and a pretend Panasonic set answering LanRequest. Without one, the app is told there is no such thing.
 crypt(what,a,b,c){ return (window.__LAN && what=="random") ? "ab".repeat(Number(a)||1) : "" },
 lanScan(id,ports){ const L=window.__LAN; if(!L){ setTimeout(()=>window.vmlFromPhone("scan:"+id,"","Looking over the network needs the phone app."),20); return }
   const want=String(ports).split(",").map(Number), found=[]; for(const h in L.hosts) for(const q of L.hosts[h].ports) if(want.includes(q)) found.push({host:h,port:q});
   window.__notes.push(at()+"SCAN "+ports); setTimeout(()=>window.vmlFromPhone("scan:"+id, JSON.stringify(found), ""),60) },
 lanDiscover(id){ const L=window.__LAN; if(!L){ setTimeout(()=>window.vmlFromPhone("scan:"+id,"","Asking devices what they are needs a newer phone app."),20); return }
   const found=[]; for(const h in L.hosts) if(L.hosts[h].says) found.push(Object.assign({host:h,name:"",maker:"",model:"",server:""}, L.hosts[h].says));
   window.__notes.push(at()+"DISCOVER"); setTimeout(()=>window.vmlFromPhone("scan:"+id, JSON.stringify(found), ""),40) },
 lanRequest(id,method,url,headers,body){ const L=window.__LAN||{hosts:{}}; const m=String(url).match(/^http:\/\/([0-9.]+)(?::([0-9]+))?(\/.*)$/); const h=m&&L.hosts[m[1]];
   const hex=t=>Array.from(new TextEncoder().encode(t)).map(v=>v.toString(16).padStart(2,"0")).join(""); const unhex=x=>new TextDecoder().decode(new Uint8Array((String(x).match(/../g)||[]).map(v=>parseInt(v,16))));
   let status="", out="", problem="";
   if(!h||!h.panasonic) problem="No answer.";
   else if(m[3]=="/nrc/ddd.xml"){ status="200"; out="<root><manufacturer>Panasonic</manufacturer><friendlyName>"+h.name+"</friendlyName><modelNumber>"+h.model+"</modelNumber><serviceType>urn:panasonic-com:service:p00NetworkControl:1</serviceType></root>" }
   else if(m[3]=="/nrc/sdd_0.xml"){ status="200"; out="<scpd>X_SendKey</scpd>" }
   else if(m[3]=="/nrc/control_0"){ status="200"; window.__notes.push(at()+"PANASONIC "+m[1]+" "+((unhex(body).match(/NRC_[A-Z0-9_]+-ONOFF/)||["?"])[0])) }
   else status="404";
   setTimeout(()=>window.vmlFromPhone("lan:"+id, status+"\n"+hex(out)+"\n", problem),40) },
 tapoPlug(id,what,a,b,c){ window.__notes.push(at()+"PLUG "+what+" ["+a+"]"); window.__plugs=window.__plugs||{}; const p=window.__plugs[a]=window.__plugs[a]||{on:false};
   if(what=="find"){ setTimeout(()=>window.vmlFromPhone("plug:"+id, b=="right"?'[{"host":"10.0.0.60","name":"Fan","model":"P100","on":false},{"host":"10.0.0.61","name":"Lamp","model":"L530","on":false},{"host":"10.0.0.62","name":"Main","model":"L530","on":false}]':"", b=="right"?"":"A Tapo device answered, but not to this email and password."),80); return }
   if(what=="toggle") p.on=!p.on; else if(what!="state") p.on=(what!="off");
   setTimeout(()=>window.vmlFromPhone("plug:"+id, p.on?"on":"off",""),50)},
 fetch(id,u,b){window.__notes.push(at()+"fetch "+u.split("/").slice(-2).join("/"));setTimeout(()=>window.vmlFromPhone("fetch:"+id,FETCHED,""),100)},
 speak(...a){window.__notes.push(at()+"SPEAK "+a[0])},keepAwake(){},vibrate(){}};
console.error=(...a)=>{window.__notes.push("CONSOLE "+a.join(" ").slice(0,300));};
const note=t=>window.__notes.push(t);
function shown(){return [...document.querySelectorAll("*")].filter(x=>x.children.length==0&&x.offsetParent&&x.textContent.trim())}
function vis(){return shown().map(x=>x.textContent.trim().slice(0,70))}
function els(t){return [...document.querySelectorAll("button,div")].filter(x=>x.children.length==0&&x.offsetParent&&x.textContent.trim().startsWith(t))}
function tap(t){const e=els(t).pop(); if(e){e.click();return true} note("NOTHING CALLED "+t);return false}
function press(){shown().slice(-2)[0].click()}
function kind(label){for(let i=0;i<20;i++){const b=els("Does:").concat(els("Then:")).pop(); if(!b){note("NO Does: BUTTON");return} if(b.textContent.includes(label))return; b.click()} note("NO KIND "+label)}
function type(n,v){const i=[...document.querySelectorAll("input,textarea")].filter(x=>x.offsetParent)[n]; if(!i){note("NO BOX "+n);return} i.value=v;i.dispatchEvent(new Event("input",{bubbles:true}));i.dispatchEvent(new Event("change",{bubbles:true}));}
function snap(l){note("== "+l+": "+vis().join(" | "))}
const lit=()=>{const e=shown().filter(x=>getComputedStyle(x).backgroundColor=="rgb(250, 204, 21)")[0]; return e?e.textContent.trim():"-"};
const first=()=>vis().slice(0,3).join(" | "); const stat=()=>vis().slice(-2,-1)[0];
const bg=t=>{const e=els(t).pop(); return e?getComputedStyle(e).backgroundColor:"none"};
const hot=()=>{const e=document.querySelector(".hm-hot"); return e?e.textContent.trim():"-"};
function aim(X,Y){const h=window.__hmGet(); window.__NOSE={x:1-(0.5+(X/innerWidth-0.5)/h.gain()), y:0.5+(Y/innerHeight-0.5)/h.gain(h.speedY)}; for(let i=0;i<40;i++) window.__hmLoop();}
%s
steps.forEach((f,i)=>{ if(f) setTimeout(f,1500+i*350) });
setTimeout(()=>{const pre=document.createElement("pre");pre.id="RESULT";pre.textContent=window.__notes.join("\n");document.body.appendChild(pre)},1500+steps.length*350+400);
</script>"""


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    steps = Path(argv[0]).read_text(encoding="utf-8")
    budget = int(argv[argv.index("--budget") + 1]) if "--budget" in argv else 60000
    fetched = Path(argv[argv.index("--fetch") + 1] if "--fetch" in argv else HERE / "boards" / "all.json").read_text(encoding="utf-8")
    work = HERE / "try-out"                                      # (a snap Chromium can't read /tmp, or hidden folders)
    work.mkdir(parents=True, exist_ok=True)
    apk = work / "try.apk"
    made = subprocess.run([sys.executable, "-m", "vml", "apk", str(Path(argv[argv.index("--form") + 1]).resolve() if "--form" in argv else HERE / "Buttons.vml"), str(apk)], cwd=VML if VML.is_dir() else None,
                          capture_output=True, text=True)
    if made.returncode != 0 or not apk.is_file():
        print("the app didn't build:\n" + (made.stdout + made.stderr)[-600:])
        return 1
    page = zipfile.ZipFile(apk).read("assets/app/index.html").decode("utf-8")
    with zipfile.ZipFile(apk) as inside:                         # the files the app carries, beside the page as in the app
        for entry in inside.namelist():
            if entry.startswith("assets/app/carried/") and "--no-carried" not in argv:
                (work / "carried").mkdir(exist_ok=True)
                (work / "carried" / entry.rsplit("/", 1)[1]).write_bytes(inside.read(entry))
    if "--no-carried" in argv:
        for old in (work / "carried").glob("*") if (work / "carried").is_dir() else []:
            old.unlink()
    if page.count("let hm = null;") == 1:                        # (so the steps can drive the head pointer's own loop)
        page = page.replace("let hm = null;", "let hm = null; window.__hmLoop = () => hmLoop(); window.__hmGet = () => hmCtl();")
    i = page.index("<head>") + 6
    (work / "try.html").write_text(page[:i] + PHONE % (json.dumps(fetched), steps) + page[i:], encoding="utf-8")
    out = subprocess.run(["chromium", "--headless=new", "--no-sandbox", "--disable-gpu", "--enable-logging=stderr", "--v=0",
                          f"--virtual-time-budget={budget}", "--dump-dom", f"file://{work / 'try.html'}"], capture_output=True, text=True, timeout=300)
    got = re.search(r'<pre id="RESULT">(.*?)</pre>', out.stdout, re.S)
    if not got:
        why = [line for line in out.stderr.splitlines() if "Uncaught" in line or "SyntaxError" in line]
        print("the page didn't finish" + (":\n" + "\n".join(w[-240:] for w in why[:3]) if why else " (no error was noted: a longer --budget?)"))
        return 1
    print(html.unescape(got.group(1)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
