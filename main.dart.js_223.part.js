((a,b)=>{a[b]=a[b]||{}})(self,"$__dart_deferred_initializers__")
$__dart_deferred_initializers__.current=function(a,b,c,$){var J,A,C,B={
a0V(d){var x,w,v
if(y.G.b(d))return d
if(y.f.b(d)){x=A.n(y.N,y.X)
for(w=d.gag(),w=w.gB(w);w.k();){v=w.gp()
x.i(0,A.l(v.a),v.b)}return x}return null},
fw7(d){var x,w=A.a([],y.s),v=new B.dxA(w)
if(typeof d=="string")v.$1(d)
else if(y.j.b(d))for(x=J.A(d);x.k();)v.$1(x.gp())
else if(d!=null)throw A.t(D.aLi)
return w},
ekI(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j=null,i="paragraph",h=B.a0V(d)
if(h==null)throw A.t(D.aJk)
x=B.a0V(h.h(0,"page"))
if(x==null)x=h
w=x.h(0,"printed_page")
v=w==null||C.a.n(A.l(w)).length===0?j:C.a.n(A.l(w))
u=x.h(0,"running_header")
t=u==null||C.a.n(A.l(u)).length===0?j:C.a.n(A.l(u))
s=x.h(0,"blocks")
if(!y.j.b(s))throw A.t(D.aMl)
r=A.a([],y.k)
for(q=J.A(s);q.k();){p=B.a0V(q.gp())
if(p==null)throw A.t(D.aLk)
o=p.h(0,"type")
n=C.a.n(A.l(o==null?i:o)).toLowerCase()
m=B.fw7(p.h(0,"lines"))
l=p.h(0,"marker")==null?j:C.a.n(A.l(p.h(0,"marker")))
if(l!=null&&l.length===0)l=j
if(n==="footnote"&&l==null&&m.length!==0){k=A.r("^(\\*+|\u2020+|\u2021+|\\d{1,3}[.)]?|[a-z][.)])\\s+(.*)$",!0,!1,!1,!1).ab(C.b.gA(m))
if(k!=null){o=k.b
l=o[1]
o=o[2]
o.toString
m[0]=C.a.n(o)}}if(l!=null&&m.length!==0&&C.a.H(C.b.gA(m),l+" "))m[0]=C.a.n(C.a.a_(C.b.gA(m),l.length+1))
r.push(new B.vl(n.length===0?i:n,m,l))}return new B.N4(v,t,r)},
eHv(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i=B.a0V(d),h=i==null
if(!h&&i.J("review"))x=i
else x=B.a0V(h?null:i.h(0,"page"))
w=B.a0V(x==null?null:x.h(0,"review"))
if(w==null)return D.aOT
h=w.h(0,"confidence")
v=C.a.n(A.l(h==null?"unknown":h)).toLowerCase()
u=D.Nb.l(0,v)?v:"unknown"
t=A.a([],y.J)
s=w.h(0,"changes")
h=y.j
if(h.b(s))for(r=J.A(s);r.k();){q=B.a0V(r.gp())
if(q==null)continue
p=q.h(0,"kind")
p=A.l(p==null?"character":p)
o=q.h(0,"before")
o=A.l(o==null?"":o)
n=q.h(0,"after")
n=A.l(n==null?"":n)
m=q.h(0,"reason")
t.push(new B.Vc(p,o,n,A.l(m==null?"":m)))}l=A.a([],y.s)
k=w.h(0,"notes")
if(h.b(k))for(h=J.A(k);h.k();){j=C.a.n(A.l(h.gp()))
if(j.length!==0)l.push(j)}return new B.av8(u,t,l)},
elI(d,e,f){var x,w,v,u,t,s,r,q,p,o,n=A.a([],y.s)
if(e!=null&&d.a!==e)n.push("Expected printed page "+e+", received "+A.l(d.a))
if(f){x=d.gahA()
if(x.length>=500&&C.a.aM("s",x).gq(0)>=10&&!C.a.l(x,"\u017f"))n.push("No long \u017f in a full Fraktur page. Check medial s against the scan.")}if(d.a==="NNN")n.push("printed_page is still the prompt placeholder NNN")
w=d.c
if(w.length===0){n.push("page must contain at least one text block")
return n}for(v=0,u=0;u<w.length;){t=w[u]
s=t.a
if(!D.jZU.l(0,s))n.push("block "+(u+1)+": invalid type "+s)
s=t.b
if(s.length===0)n.push("block "+(u+1)+": empty or missing lines")
for(++u,r="block "+u+" line ",q=0;q<s.length;++q){p=s[q]
if(C.a.n(p).length===0)n.push(r+(q+1)+": empty line")
if(!A.aX(p,"\n",0))o=A.aX(p,"\r",0)
else o=!0
if(o)n.push(r+(q+1)+": line contains a newline")
if(A.aX(p,"```",0))n.push(r+(q+1)+": markdown fence leaked into text")
o=A.r("<\\s*/?\\s*(?:TEI|xml|alto)\\b",!1,!1,!1,!1)
if(o.b.test(p))n.push(r+(q+1)+": markup leaked into text")
v+=p.length}}if(v===0)n.push("page contains no text")
return n},
eK1(d){var x,w,v
try{x=C.p.b5(d,null)
if(y.f.b(x)){w=x.cC(0,y.N,y.X)
return w}}catch(v){if(y.Y.b(A.ah(v)))return null
else throw v}return null},
fKI(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i=C.a.n(C.a.cs(d,"\ufeff",""))
if(i.length===0)throw A.t(D.aMC)
x=B.eK1(i)
if(x!=null)return x
w=A.a([],y.s)
for(v=A.r("```(?:json)?\\s*([\\s\\S]*?)```",!1,!1,!1,!1).aM(0,i),v=new A.bU(v.a,v.b,v.c),u=y.F;v.k();){t=v.d
s=(t==null?u.a(t):t).b[1]
s.toString
w.push(C.a.n(s))}w.push(i)
for(v=w.length,r=0;r<w.length;w.length===v||(0,A.k)(w),++r){q=w[r]
for(u=q.length,p=0,o=!1,n=!1,m=null,l=0;l<u;++l){k=q.charCodeAt(l)
if(o){o=!0
if(n)n=!1
else{n=k===92
if(!n)o=k!==34}continue}o=k===34
if(!o)if(k===123){if(p===0)m=l;++p}else if(k===125){--p
if(p===0&&m!=null){j=B.eK1(C.a.M(q,m,l+1))
if(j!=null)return j
m=null}if(p<0)break}}}throw A.t(D.aL9)},
fyp(d,e){var x=A.cV(e,null,"  ")
return"The previous review did not pass structural validation. Fix the output against the attached page image and return the same JSON schema only.\nValidation errors:\n"+new A.W(d,new B.dCh(),A.P(d).j("W<1,b>")).v(0,"\n")+"\n\nPrevious review JSON:\n"+x+"\n"},
amC(d,e,f,g,h,i,j,k){return B.foP(d,e,f,g,h,i,j,k)},
foP(d,e,f,g,h,i,j,k){var x=0,w=A.F(y.U),v,u,t,s,r,q,p,o,n,m
var $async$amC=A.B(function(a0,a1){if(a0===1)return A.C(a1,w)
for(;;)switch(x){case 0:n=null
m=j
s=j+"\n\nIMPORTANT: Your previous response was not valid JSON. Return ONLY one valid JSON object as specified; no prose or code fences.",r=y.Y,q=0
case 3:if(!(q<2)){x=5
break}x=6
return A.p(d.RX(e,f,!0,g,h,i,m,k),$async$amC)
case 6:u=a1
try{p=new A.f(B.fKI(u),u)
v=p
x=1
break}catch(l){p=A.ah(l)
if(r.b(p)){t=p
n=t
m=s}else throw l}case 4:++q
x=3
break
case 5:throw A.t(A.a7("The LLM OCR model returned invalid JSON: "+A.l(n)))
case 1:return A.D(v,w)}})
return A.E($async$amC,w)},
a2e(d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0){var x=0,w=A.F(y.S),v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e
var $async$a2e=A.B(function(b1,b2){if(b1===1)return A.C(b2,w)
for(;;)switch(x){case 0:if(!(d.a===C.bS&&d.guu()==null))throw A.t(A.a7("Two-pass LLM OCR needs an OpenAI-compatible service such as OpenRouter, OpenAI or Ollama in Settings."))
u=B.emM(a0)
t=a7==null
if(!t)a7.$2(1,"ocr")
s=A.a([],y.s)
r=C.a.n(b0)
q=r.length===0
if(!q)s.push(r)
p=C.a.n(a8)
o=p.length===0
if(!o)s.push("passage "+p)
s.push("language "+a5)
n=C.b.v(s,", ")
s=a4?'- This book is set in Fraktur. Transcribe the printed medial long s as \u017f, never as s or f. A Fraktur page with no \u017f in its transcription is almost certainly wrong: words such as "die\u017fe", "Ge\u017fchichte", "Chri\u017ftentum", "\u017feiner", "\u017find" and "\u017fich" use \u017f where printed.':"- Follow the script on this page. Never introduce long \u017f or other historical forms unless visible."
e=B
x=3
return A.p(B.amC(d,a1,a0,12288,u,a6,"You are transcribing one scanned document page for a diplomatic scholarly edition.\nTranscribe the attached page image completely and exactly, in its original language and spelling ("+n+").\nPage context: "+a2+"\n\nRules:\n- Preserve the original orthography, capitalisation, punctuation, umlauts/\xdf, ligatures, and historical long s (\u017f) exactly as printed. Never modernise or normalise.\n"+s+'\n- Preserve printed line breaks. Each item in a block\'s "lines" array must be one printed line; do not wrap or merge lines.\n- Preserve printed line-end hyphens / break marks exactly as printed (\u2e17, =, or -) at the end of the line. Never drop a line-end hyphen and never carry letters across the line break.\n- Read Fraktur/antiqua letterforms carefully, especially r vs e, f vs \u017f, s vs \u017f, c vs e, and ligatures. Do not split or merge printed words across lines.\n- Do not translate, summarise, expand abbreviations, add commentary, or output markdown/code fences.\n- Put the printed page number in "printed_page" (not the filename or a file leaf number). Never copy the placeholder "NNN" or any example value; read the number printed on this image. If no printed number is visible, use null.\n- Put a running header in "running_header" if one is printed at the top; otherwise use null.\n- Never drop a capital letter at the start of a line or paragraph, and never omit a printed letter or punctuation mark.\n- In Fraktur/antiqua, check f (crossbar through the stem) versus long s \u017f (no crossbar), and capital Z versus J, r versus e, and c versus e, especially at line starts.\n- Classify each region: "heading" for chapter/section headings such as "I.", "Aeu\u017f\u017fere Ge\u017fchichte ...", "\xa7. 180."; "paragraph" for body paragraphs; "footnote" for text at the bottom of the page; "quote" for indented quotations; "other" only if none fits.\n- For footnotes put the printed marker in "marker" (e.g. "*") and do NOT repeat the marker at the start of the first line. Keep footnote markers that occur in body lines exactly as printed.\n- Follow reading order from top to bottom. Include footnotes after the body text. Never omit or silently repair text; if a glyph is unclear, transcribe the best reading rather than dropping it.\n\nReturn ONLY one valid JSON object matching this schema (no markdown, no code fences, no commentary):\n{\n  "schema_version": 1,\n  "page": {\n    "printed_page": "NNN",\n    "running_header": null,\n    "blocks": [\n      {"type": "heading", "lines": ["I.", "Aeu\u017f\u017fere Ge\u017fchichte des Chri\u017ftentums.", "\xa7. 180."]},\n      {"type": "paragraph", "lines": ["exact printed line one", "exact printed line two"]},\n      {"type": "footnote", "marker": "*", "lines": ["exact footnote line one", "exact footnote line two"]}\n    ]\n  }\n}\n',null),$async$a2e)
case 3:m=e.ekI(b2.a)
if(!t)a7.$2(2,"review")
l=A.cV(m.G(),null,"  ")
s=q?"":"; work: "+r
r=o?"":"; passage: "+p
x=4
return A.p(B.amC(d,a1,a0,12288,u,a9,"You are the final LLM reviewer for a diplomatic OCR transcription of one scanned historical page.\nThe attached image is authoritative. Compare the entire draft below against the image line by line and correct every error.\nLanguage: "+a5+s+r+'\n\nCheck especially:\n- missed, duplicated, or altered characters and words;\n- long s (\u017f) versus s, and f versus \u017f (f has a crossbar, \u017f does not); umlauts and \xdf;\n- punctuation and printed line-end hyphens (\u2e17, =, -); never drop a line-end hyphen or move letters across a line break; do not add or remove commas/periods;\n- printed page number, running header, headings, paragraph boundaries, footnote markers and footnote text; never copy a placeholder page number from the prompt;\n- line breaks and block order/classification; Fraktur/antiqua letters r vs e, s vs \u017f, capital Z vs J, and capital letters at line starts.\n\nPreserve the original historical spelling exactly. Never modernise or silently regularise. For example, keep printed forms such as "beyde", "Aeu\u017f\u017fere" / "Aeu\xdfere", "Con\u017ftruction", "Litteratur", and "Schiefem" if that is what the image shows. Do not turn long s into s or f, and do not expand abbreviations. If the draft has no long \u017f on a Fraktur page, restore every printed medial long s (\u017f) throughout the page. Keep each printed line in its own "lines" item. Keep footnote markers in "marker" and do not repeat them at the start of the first line. Return the complete corrected page, not a diff.\n\nKeep the response compact and valid JSON:\n- Put the complete corrected page first.\n- List at most 20 substantive changes in "review.changes" (group repeated fixes); never include no-op entries where before equals after.\n- Do not repeat identical reason text or pad the list.\n\nReturn ONLY one valid JSON object matching this schema (no markdown, no code fences, no commentary):\n{\n  "schema_version": 1,\n  "page": {\n    "printed_page": "NNN",\n    "running_header": null,\n    "blocks": [\n      {"type": "heading", "lines": ["..."]},\n      {"type": "paragraph", "lines": ["..."]},\n      {"type": "footnote", "marker": "*", "lines": ["..."]}\n    ]\n  },\n  "review": {\n    "confidence": "high",\n    "changes": [\n      {"kind": "long_s|character|word|line|structure|punctuation|orthography", "before": "...", "after": "...", "reason": "..."}\n    ],\n    "notes": []\n  }\n}\n\nIf there are no corrections, use an empty "changes" list and "notes" list. Use confidence "high", "medium", or "low".\n\nDRAFT:\n'+l+"\n","none"),$async$a2e)
case 4:k=b2.a
j=B.ekI(k)
i=B.eHv(k)
r=y.N
s=A.M(B.elI(j,a3,a4),r)
C.b.t(s,D.Nb.l(0,i.a)?C.e:D.a5e)
x=s.length!==0?5:7
break
case 5:if(!t)a7.$2(3,"repair")
x=8
return A.p(B.amC(d,a1,a0,12288,u,a9,B.fyp(s,k),"none"),$async$a2e)
case 8:h=b2.a
j=B.ekI(h)
i=B.eHv(h)
t=A.M(B.elI(j,a3,a4),r)
C.b.t(t,D.Nb.l(0,i.a)?C.e:D.a5e)
g=t
f=3
x=6
break
case 7:g=s
f=2
case 6:if(g.length!==0)throw A.t(A.a7("Two-pass LLM OCR validation failed: "+C.b.v(g,"; ")))
v=new B.av7(m,j,i,a6,a9,f)
x=1
break
case 1:return A.D(v,w)}})
return A.E($async$a2e,w)},
vl:function vl(d,e,f){this.a=d
this.b=e
this.c=f},
N4:function N4(d,e,f){this.a=d
this.b=e
this.c=f},
bmf:function bmf(){},
Vc:function Vc(d,e,f,g){var _=this
_.a=d
_.b=e
_.c=f
_.d=g},
av8:function av8(d,e,f){this.a=d
this.b=e
this.c=f},
av7:function av7(d,e,f,g,h,i){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i},
dxA:function dxA(d){this.a=d},
dCh:function dCh(){},
bmL(d,e,f){var x=null
return new A.GZ(A.ehh(x,x,new A.D9(d,1),!1),x,e,x,x,f,!1,x)},
emM(d){var x=d.length
if(x>=8&&d[0]===137&&d[1]===80&&d[2]===78&&d[3]===71)return"image/png"
if(x>=12&&d[0]===82&&d[1]===73&&d[2]===70&&d[3]===70&&d[8]===87&&d[9]===69&&d[10]===66&&d[11]===80)return"image/webp"
if(x>=6&&d[0]===71&&d[1]===73&&d[2]===70)return"image/gif"
return"image/jpeg"}},D
J=c[1]
A=c[0]
C=c[2]
B=a.updateHolder(c[169],B)
D=c[220]
B.vl.prototype={
gKL(){var x,w,v=this,u=v.c
if(u==null||u.length===0||v.b.length===0)return v.b
x=v.b
if(C.b.gA(x)===u||C.a.H(C.b.gA(x),u+" "))return x
w=A.a([u+" "+C.b.gA(x)],y.s)
C.b.t(w,A.au(x,1,null,A.P(x).c))
return w},
G(){var x,w=A.n(y.N,y.X)
w.i(0,"type",this.a)
w.i(0,"lines",this.b)
x=this.c
if(x!=null)w.i(0,"marker",x)
return w}}
B.N4.prototype={
ga2H(){var x,w,v=A.a([],y.s),u=this.a
if(u!=null)v.push(u)
u=this.b
if(u!=null)v.push(u)
for(u=this.c,x=u.length,w=0;w<u.length;u.length===x||(0,A.k)(u),++w)v.push(C.b.v(u[w].gKL(),"\n"))
return C.b.v(v,"\n\n")},
gahA(){var x=this.c
return new A.W(x,new B.bmf(),A.P(x).j("W<1,b>")).v(0,"\n\n")},
G(){var x,w,v,u=A.a([],y.d)
for(x=this.c,w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v)u.push(x[v].G())
return A.R(["printed_page",this.a,"running_header",this.b,"blocks",u],y.N,y.X)}}
B.Vc.prototype={
G(){var x=this
return A.R(["kind",x.a,"before",x.b,"after",x.c,"reason",x.d],y.N,y.X)}}
B.av8.prototype={
G(){var x,w,v,u,t,s,r=A.a([],y.d)
for(x=this.b,w=x.length,v=y.N,u=y.X,t=0;t<x.length;x.length===w||(0,A.k)(x),++t){s=x[t]
r.push(A.R(["kind",s.a,"before",s.b,"after",s.c,"reason",s.d],v,u))}return A.R(["confidence",this.a,"changes",r,"notes",this.c],v,u)}}
B.av7.prototype={
G(){var x=this,w=A.n(y.N,y.X)
w.i(0,"schema_version",1)
w.i(0,"draft",x.a.G())
w.i(0,"page",x.b.G())
w.i(0,"review",x.c.G())
w.i(0,"ocr_model",x.d)
w.i(0,"review_model",x.e)
w.i(0,"passes_used",x.f)
return w}}
var z=a.updateTypes([])
B.bmf.prototype={
$1(d){return C.b.v(d.gKL(),"\n")},
$S:2486}
B.dxA.prototype={
$1(d){var x,w,v,u,t,s,r,q
if(y.j.b(d)){for(x=J.A(d);x.k();)this.$1(x.gp())
return}w=d==null?"":A.l(d)
x=A.x(w,"\r","")
x=A.x(x,"\t"," ").split("\n")
v=x.length
u=this.a
t=0
for(;t<v;++t){s=x[t]
r=A.r(" +$",!0,!1,!1,!1)
q=C.a.n(A.x(s,r,""))
if(q.length!==0)u.push(q)}},
$S:35}
B.dCh.prototype={
$1(d){return"- "+d},
$S:3};(function inheritance(){var x=a.inheritMany
x(A.a_,[B.vl,B.N4,B.Vc,B.av8,B.av7])
x(A.iD,[B.bmf,B.dxA,B.dCh])})()
var y=(function rtii(){var x=A.ai
return{M:x("a5<b>"),Y:x("ad"),S:x("av7"),k:x("z<vl>"),J:x("z<Vc>"),d:x("z<K<b,a_?>>"),s:x("z<b>"),j:x("v<@>"),f:x("K<@,@>"),G:x("K<b,a_?>"),U:x("+(K<b,a_?>,b)"),F:x("jE"),N:x("b"),X:x("a_?")}})();(function constants(){var x=a.makeConstList
D.aJk=new A.ad("page payload must be a JSON object",null,null)
D.aL9=new A.ad("no valid JSON object found in model response",null,null)
D.aLi=new A.ad("block.lines must be a list of strings",null,null)
D.aLk=new A.ad("each block must be an object",null,null)
D.aMl=new A.ad("page.blocks must be a list",null,null)
D.aMC=new A.ad("empty model response",null,null)
D.cFr=x([],y.J)
D.cVb=x(["review object missing"],y.s)
D.aOT=new B.av8("unknown",D.cFr,D.cVb)
D.a5e=x(["review object missing or confidence invalid"],y.s)
D.ftp={heading:0,paragraph:1,footnote:2,quote:3,list:4,other:5}
D.jZU=new A.a5(D.ftp,6,y.M)
D.ftu={high:0,medium:1,low:2}
D.Nb=new A.a5(D.ftu,3,y.M)})()};
(a=>{a["qwd5QdwjR92qUuOD65R2TGGI91k="]=a.current})($__dart_deferred_initializers__);