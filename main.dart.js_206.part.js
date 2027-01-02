((a,b)=>{a[b]=a[b]||{}})(self,"$__dart_deferred_initializers__")
$__dart_deferred_initializers__.current=function(a,b,c,$){var J,B,A,C={
eG1(d){var x,w=d.toLowerCase()
if(A.a.l(w,"pirkei derabbi eliezer")||A.a.l(w,"pirqei"))return D.izJ
if(A.a.l(w,"rashi")||A.a.l(w,"ibn ezra")||A.a.l(w,"ramban")||A.a.l(w,"mishneh torah"))return D.iB9
if(A.a.l(w,"zohar"))return D.ivk
if(A.a.H(w,"mishnah "))return D.itH
if(A.a.H(w,"tosefta "))return D.itk
if(A.a.l(w,"rabbah")||A.a.l(w,"midrash"))return D.iAP
x=B.r("\\b(shabbat|sanhedrin|berakhot|yoma|pesachim|megillah|sotah|bava|ketubot|gittin)\\b",!0,!1,!1,!1)
if(x.b.test(w))return D.iy0
return D.ivl},
eJo(d){var x,w,v,u,t,s,r=B.a([],y.x),q=new B.aP("")
for(x=d.length,w=!1,v=0;v<x;++v){u=d[v]
if(u==='"'){if(w){t=v+1
t=t<x&&d[t]==='"'}else t=!1
if(t){q.a+='"';++v}else w=!w}else{t=u===","&&!w
s=q.a
if(t){r.push(A.a.n(s.charCodeAt(0)==0?s:s))
q.a=""}else q.a=s+u}}x=q.a
r.push(A.a.n(x.charCodeAt(0)==0?x:x))
return r},
eoj(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j="allusion",i=A.a.n(d),h=y.w,g=B.n(h,y.m),f=B.a([],y.C),e=new C.e6v(g,f)
if(A.a.H(i,"["))for(x=J.A(y.t.a(A.p.b5(i,null))),w=y.d,v=y.B,u=0;x.k();){t=x.gp()
if(u>=5000)break
if(!v.b(t))continue
s=w.a(t.h(0,"refs"))
if(s==null)r=null
else{s=J.fy(s,new C.e6y(),h)
s=B.M(s,s.$ti.j("Y.E"))
r=s}if(r==null)r=A.e
if(r.length<2)continue
s=r[0]
q=r[1]
p=t.h(0,"type");++u
e.$4(s,q,B.l(p==null?j:p),u)}else{o=A.a.bm(i,B.r("\\r?\\n",!0,!1,!1,!1))
u=0
n=0
for(;;){if(!(n<o.length&&u<5000))break
A:{m=A.a.n(o[n])
if(m.length===0)break A
l=C.eJo(m)
if(l.length<2)break A
if(n===0){h=l[0]
h=B.aX(h.toLowerCase(),"citation",0)}else h=!1
if(h)break A
k=l.length>=3&&l[2].length!==0?l[2]:j;++u
e.$4(l[0],l[1],k,u)}++n}}return B.Vy(f,new B.aK(g,g.$ti.j("aK<2>")))},
eof(a3){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=null,d="urn:cts:",a0=A.a.bm(A.a.n(a3),B.r("\\r?\\n",!0,!1,!1,!1)),a1=B.n(y.w,y.m),a2=B.a([],y.C)
for(x=(a0.length!==0&&A.a.l(A.b.gA(a0),"\t")?"\t":",")==="\t",w=y.x,v=y.e,u=v.j("Y.E"),t=0;t<a0.length;++t){s=A.a.n(a0[t])
if(s.length===0||A.a.H(s,"#"))continue
if(x)r=B.M(new B.W(B.a(s.split("\t"),w),new C.e5Z(),v),u)
else r=C.eJo(s)
if(r.length<4)continue
if(t===0){q=r[0]
q=B.aX(q.toLowerCase(),"id",0)}else q=!1
if(q)continue
p=r[0]
if(p.length===0)p="biblindex-"+t
o=r[1]
n=r[2]
m=C.fdb(r[3])
q=r.length
l=q>4&&r[4].length!==0?r[4]:"grc"
k=q>5&&r[5].length!==0?r[5]:o
j=q>6?B.bb(r[6],e):e
i=r.length>7?B.bb(r[7],e):e
h=r.length>8&&r[8].length!==0?r[8]:n+" in "+k
if(A.a.H(n,"sefaria:")||A.a.H(n,d))g=n
else g="sefaria:"+B.x(n," ","_")
f=A.a.H(o,d)||A.a.H(o,"biblindex:")?o:"biblindex:"+o
a1.ak(g,new C.e6_(g,n))
a1.ak(f,new C.e60(f,k,l,j,i))
q=m===A.rV?0.92:0.8
a2.push(new B.j_("biblindex-"+p,g,f,m,h,"BIBLINDEX patristic citation ("+n+" \u2192 "+k+").",q,"BIBLINDEX","",""))}return B.Vy(a2,new B.aK(a1,a1.$ti.j("aK<2>")))},
e6v:function e6v(d,e){this.a=d
this.b=e},
e6w:function e6w(d,e,f){this.a=d
this.b=e
this.c=f},
e6x:function e6x(d,e,f){this.a=d
this.b=e
this.c=f},
e6y:function e6y(){},
e5Z:function e5Z(){},
e6_:function e6_(d,e){this.a=d
this.b=e},
e60:function e60(d,e,f,g,h){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h},
fdb(d){var x,w,v=A.a.n(d),u=B.x(v.toLowerCase(),"-","_")
for(x=0;x<6;++x){w=D.a3c[x]
if(w.c===u||w.b.toLowerCase()===u)return w}if(A.a.l(u,"quot"))return A.rV
if(A.a.l(u,"polem"))return A.H5
if(A.a.l(u,"oral")||A.a.l(u,"motif"))return A.mm
if(A.a.l(u,"exeg")||A.a.l(u,"tafsir")||A.a.l(u,"comment"))return A.kI
if(A.a.l(u,"cognate")||A.a.l(u,"lex"))return D.VE
return A.kJ}},D
J=c[1]
B=c[0]
A=c[2]
C=a.updateHolder(c[173],C)
D=c[193]
var z=a.updateTypes([])
C.e6v.prototype={
$4(d,e,f,g){var x,w,v,u,t,s={}
if(d.length===0||e.length===0)return
x="sefaria:"+B.x(d," ","_")
w="sefaria:"+B.x(e," ","_")
s.a=s.b=s.c=s.d=null
v=C.eG1(d).a
s.d=v[0]
s.c=v[1]
s.b=v[2]
s.a=v[3]
s.e=s.f=s.r=s.w=null
v=C.eG1(e).a
s.w=v[0]
s.r=v[1]
s.f=v[2]
s.e=v[3]
v=this.a
v.ak(x,new C.e6w(s,x,d))
v.ak(w,new C.e6x(s,w,e))
u=f.toLowerCase()
A:{if("quotation"===u||"explicit"===u){v=A.rV
break A}if("commentary"===u||"midrash"===u||"targum"===u){v=A.kI
break A}v=A.kJ
break A}t=v===A.kI?0.85:0.78
this.b.push(new B.j_("sefaria-link-"+g,x,w,v,"Sefaria "+f+" ("+d+" \u2192 "+e+")",'Imported from Sefaria-Export links table (type="'+f+'").',t,"Sefaria Open Data","CC-BY-SA-4.0",""))},
$S:2484}
C.e6w.prototype={
$0(){var x=this.a
return new B.hJ(this.b,this.c,x.d,x.c,x.b,x.a,"sefaria","Sefaria Open Data","CC-BY-SA-4.0","")},
$S:316}
C.e6x.prototype={
$0(){var x=this.a
return new B.hJ(this.b,this.c,x.w,x.r,x.f,x.e,"sefaria","Sefaria Open Data","CC-BY-SA-4.0","")},
$S:316}
C.e6y.prototype={
$1(d){return B.l(d)},
$S:191}
C.e5Z.prototype={
$1(d){return A.a.n(d)},
$S:3}
C.e6_.prototype={
$0(){return new B.hJ(this.a,this.b,A.hX,"grc",-300,100,"","BIBLINDEX / Septuagint-NT","","")},
$S:316}
C.e60.prototype={
$0(){var x=this,w=x.c,v=w==="syr"?A.oM:A.rX
return new B.hJ(x.a,x.b,v,w,x.d,x.e,"","BIBLINDEX","","")},
$S:316};(function inheritance(){var x=a.inheritMany
x(B.iD,[C.e6v,C.e6y,C.e5Z])
x(B.l8,[C.e6w,C.e6x,C.e6_,C.e60])})()
var y={m:B.ai("hJ"),C:B.ai("z<j_>"),x:B.ai("z<b>"),t:B.ai("v<a_?>"),B:B.ai("K<@,@>"),e:B.ai("W<b,b>"),w:B.ai("b"),d:B.ai("v<@>?")};(function constants(){var x=a.makeConstList
D.VE=new B.CS("lexical_cognate","Semitic lexical cognate / loanword",5,"lexicalCognate")
D.a3c=x([A.rV,A.kJ,A.H5,A.mm,A.kI,D.VE],B.ai("z<CS>"))
D.itk=new B.a8([A.eo,"hbo",220,300])
D.itH=new B.a8([A.eo,"hbo",180,220])
D.ivk=new B.a8([A.eo,"arc",1280,1300])
D.ivl=new B.a8([A.hX,"hbo",-600,-200])
D.iy0=new B.a8([A.eo,"arc",350,550])
D.izJ=new B.a8([A.eo,"hbo",750,850])
D.iAP=new B.a8([A.eo,"arc",400,550])
D.iB9=new B.a8([A.eo,"hbo",1050,1270])})()};
(a=>{a["vacturHKUE78nuj0KIvMRGdXsHQ="]=a.current})($__dart_deferred_initializers__);