((a,b)=>{a[b]=a[b]||{}})(self,"$__dart_deferred_initializers__")
$__dart_deferred_initializers__.current=function(a,b,c,$){var J,A,B,C={
eo4(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j="id\tlabel\tdomain\tsense\tloci\texpressions\n",i="\t",h=" ",g="[\\r\\n]+",f=new A.aP(j)
for(x=d.length,w=y.s,v=j,u=0;u<d.length;d.length===x||(0,A.k)(d),++u){t=d[u]
v=A.a([],w)
for(s=t.d,r=s.length,q=0;q<s.length;s.length===r||(0,A.k)(s),++q){p=s[q]
o=p.c
n=p.a
o=o.length===0?n:n+"-"+o
n=A.a([p.b],w)
B.b.t(n,p.e)
v.push(o+": "+B.b.v(n,"|"))}m=B.b.v(v,"; ")
v=A.x(t.a,i,h)
s=A.r(g,!0,!1,!1,!1)
v=B.a.n(A.x(v,s,h))
s=A.x(t.b,i,h)
r=A.r(g,!0,!1,!1,!1)
s=B.a.n(A.x(s,r,h))
r=A.x(t.c,i,h)
o=A.r(g,!0,!1,!1,!1)
r=B.a.n(A.x(r,o,h))
o=A.x(t.e,i,h)
n=A.r(g,!0,!1,!1,!1)
o=B.a.n(A.x(o,n,h))
n=J.cX(t.w,"; ")
n=A.x(n,i,h)
l=A.r(g,!0,!1,!1,!1)
n=B.a.n(A.x(n,l,h))
l=A.x(m,i,h)
k=A.r(g,!0,!1,!1,!1)
v=B.b.v(A.a([v,s,r,o,n,B.a.n(A.x(l,k,h))],w),i)+"\n"
v=f.a+=v}return v.charCodeAt(0)==0?v:v},
fRi(b2){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0=A.a([],y.x),b1=B.aT.a2(b2)
for(x=b1.length,w=y.s,v=y.T,u=!0,t=0;t<b1.length;b1.length===x||(0,A.k)(b1),++t){s=b1[t]
r=B.a.n(s)
q=!1
if(r.length===0||B.a.H(r,"#"))continue
p=s.split("\t")
if(u){o=p.length
o=o!==0&&B.a.n(p[0]).toLowerCase()==="id"&&o>=2&&B.a.n(p[1]).toLowerCase()==="label"}else o=!1
if(o){u=q
continue}o=p.length
if(o<4){u=q
continue}n=B.a.n(p[0])
m=B.a.n(p[1])
l=B.a.n(p[2])
if(o>=6){k=B.a.n(p[3])
o=A.a([],w)
for(j=p[4].split(";"),i=j.length,h=0;h<i;++h){g=B.a.n(j[h])
if(g.length!==0)o.push(g)}f=p[5]
e=o}else{if(o===5){k=B.a.n(p[3])
f=p[4]}else{f=p[3]
k=""}e=B.d}d=A.a([],v)
for(o=f.split(";"),j=o.length,h=0;h<o.length;o.length===j||(0,A.k)(o),++h){a0=o[h]
a1=B.a.aC(a0,":")
if(a1<=0)continue
a2=B.a.n(B.a.M(a0,0,a1))
a3=B.a.n(B.a.a_(a0,a1+1))
if(a2.length===0||a3.length===0)continue
i=A.a([],w)
for(g=a3.split("|"),a4=g.length,a5=0;a5<a4;++a5){a6=B.a.n(g[a5])
if(a6.length!==0)i.push(a6)}if(i.length===0)continue
a7=B.a.aC(a2,"-")
g=a7>0
a8=g?B.a.n(B.a.M(a2,0,a7)):a2
a9=g?B.a.n(B.a.a_(a2,a7+1)):""
g=B.b.gA(i)
d.push(new A.d(a8,g,a9,"",i.length>1?B.b.eL(i,1):B.d))}if(n.length===0||m.length===0||d.length===0){u=q
continue}b0.push(new A.ab(n,m,l.length===0?"Custom":l,d,k,"","",e))
u=q}return b0},
eO7(d){var x,w,v=A.a([],y.d)
for(x=d.length,w=0;w<d.length;d.length===x||(0,A.k)(d),++w)v.push(d[w].G())
return A.cT(A.Q(["concepts",v],y.N,y.J),null,"  ")},
fRh(d){var x,w,v,u,t,s,r,q="concepts",p=B.p.b4(d,null),o=y.W
if(o.b(p))x=p
else{if(y.F.b(p)&&y.j.b(p.h(0,q))){w=p.h(0,q)
w.toString
o.a(w)}else throw A.t(D.aLq)
x=w}v=A.a([],y.x)
for(o=J.A(x),w=y.N,u=y.X,t=y.f;o.k();){s=o.gp()
if(!t.b(s))continue
r=A.eAD(s.cC(0,w,u))
if(r.a.length!==0&&r.b.length!==0&&r.d.length!==0)v.push(r)}return v},
eQQ(d){var x=B.a.ig(d)
if(x.length===0)return B.p6
if(B.a.H(x,"{")||B.a.H(x,"["))return C.fRh(x)
return C.fRi(d)},
eNV(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g="\t",f=" ",e="[\\r\\n]+"
for(x=d.length,w=y.s,v=0,u="ref\tconcept_id\tconcept\tdomain\tstatus\tsource_lang\tsource_form\ttarget_lang\ttarget_form\tsource_excerpt\ttarget_excerpt\n";v<d.length;d.length===x||(0,A.k)(d),++v){t=d[v]
s=A.x(t.d,g,f)
r=A.r(e,!0,!1,!1,!1)
s=B.a.n(A.x(s,r,f))
r=A.x(t.a,g,f)
q=A.r(e,!0,!1,!1,!1)
r=B.a.n(A.x(r,q,f))
q=A.x(t.b,g,f)
p=A.r(e,!0,!1,!1,!1)
q=B.a.n(A.x(q,p,f))
p=A.x(t.c,g,f)
o=A.r(e,!0,!1,!1,!1)
p=B.a.n(A.x(p,o,f))
o=t.z?"matched":"unmatched"
n=A.x(t.e,g,f)
m=A.r(e,!0,!1,!1,!1)
n=B.a.n(A.x(n,m,f))
m=A.x(t.r,g,f)
l=A.r(e,!0,!1,!1,!1)
m=B.a.n(A.x(m,l,f))
l=A.x(t.f,g,f)
k=A.r(e,!0,!1,!1,!1)
l=B.a.n(A.x(l,k,f))
k=A.x(t.w,g,f)
j=A.r(e,!0,!1,!1,!1)
k=B.a.n(A.x(k,j,f))
j=A.x(t.x,g,f)
i=A.r(e,!0,!1,!1,!1)
j=B.a.n(A.x(j,i,f))
i=A.x(t.y,g,f)
h=A.r(e,!0,!1,!1,!1)
u+=B.b.v(A.a([s,r,q,p,o,n,m,l,k,j,B.a.n(A.x(i,h,f))],w),g)+"\n"}return u.charCodeAt(0)==0?u:u},
eN0(d,e){var x,w,v,u,t,s,r,q,p,o,n,m=y.N,l=y.m,k=A.n(m,l)
for(x=d.r,w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){u=x[v]
k.i(0,u.a,u)}m=A.n(m,l)
for(l=e.r,w=l.length,v=0;v<l.length;l.length===w||(0,A.k)(l),++v){u=l[v]
m.i(0,u.a,u)}t=A.a([],y.O)
w=y.K
s=A.a([],w)
r=A.a([],w)
for(w=x.length,v=0;v<x.length;x.length===w||(0,A.k)(x),++v){u=x[v]
q=u.a
p=m.h(0,q)
if(p!=null)t.push(new C.Iu(q,u.b,u.c,u.d,p.d,u.f,p.f))
else s.push(u)}for(m=l.length,v=0;v<l.length;l.length===m||(0,A.k)(l),++v){u=l[v]
if(!k.J(u.a))r.push(u)}B.b.a3(t,new C.dRR())
o=k.a+r.length
n=o===0?0:t.length/o
return new C.bWE(d.a,d.b,d.c,e.a,e.b,e.c,n,t,s,r)},
eOe(d){var x,w,v,u,t,s,r,q,p,o,n,m,l="\t",k=" ",j="[\\r\\n]+"
for(x=d.r,w=x.length,v=y.s,u=0,t="concept_id\tlabel\tdomain\tpassage_count\tmatched_forms\tsample_refs\n";u<x.length;x.length===w||(0,A.k)(x),++u){s=x[u]
r=A.x(s.a,l,k)
q=A.r(j,!0,!1,!1,!1)
r=B.a.n(A.x(r,q,k))
q=A.x(s.b,l,k)
p=A.r(j,!0,!1,!1,!1)
q=B.a.n(A.x(q,p,k))
p=A.x(s.c,l,k)
o=A.r(j,!0,!1,!1,!1)
p=B.a.n(A.x(p,o,k))
o=B.b.v(s.f,"; ")
o=A.x(o,l,k)
n=A.r(j,!0,!1,!1,!1)
o=B.a.n(A.x(o,n,k))
n=J.cX(s.e,", ")
n=A.x(n,l,k)
m=A.r(j,!0,!1,!1,!1)
t+=B.b.v(A.a([r,q,p,""+s.d,o,B.a.n(A.x(n,m,k))],v),l)+"\n"}return t.charCodeAt(0)==0?t:t},
wL(d){var x=A.x(d,"|","\\|"),w=A.r("[\\r\\n]+",!0,!1,!1,!1)
return B.a.n(A.x(x,w," "))},
eOd(d){var x,w,v,u,t,s,r,q,p,o="|",n="\\|",m="[\\r\\n]+",l=" ",k=d.r,j="# Philosophical Concept Profile: "+C.wL(d.b)+"\n\n"+("- Edition: `"+d.a+"` ("+d.c+") \xb7 Passages with terms: **"+d.e+"/"+d.d+"** \xb7 Concepts attested: **"+k.length+"**\n"),i=d.f
if(i.a!==0){x=A.w(i).j("a7<1,2>")
w=A.L(new A.a7(i,x),x.j("I.E"))
B.b.a3(w,new C.dWl())
j+="- Domains: "+new A.W(w,new C.dWm(),A.P(w).j("W<1,b>")).v(0," \xb7 ")+"\n"}j+="\n"
i=k.length
if(i===0){j+="_No attested philosophical concepts found._\n"
return j.charCodeAt(0)==0?j:j}j+="| Concept | Domain | Passages | Matched Forms | Sample Refs |\n|---|---|---:|---|---|\n"
for(v=0;v<k.length;k.length===i||(0,A.k)(k),++v){u=k[v]
x=A.x(u.b,o,n)
t=A.r(m,!0,!1,!1,!1)
x=B.a.n(A.x(x,t,l))
t=A.x(u.a,o,n)
s=A.r(m,!0,!1,!1,!1)
t=B.a.n(A.x(t,s,l))
s=A.x(u.c,o,n)
r=A.r(m,!0,!1,!1,!1)
s=B.a.n(A.x(s,r,l))
r=B.b.v(u.f,", ")
r=A.x(r,o,n)
q=A.r(m,!0,!1,!1,!1)
r=B.a.n(A.x(r,q,l))
q=J.cX(u.e,", ")
q=A.x(q,o,n)
p=A.r(m,!0,!1,!1,!1)
j+="| "+x+" (`"+t+"`) | "+s+" | "+u.d+" | "+r+" | "+B.a.n(A.x(q,p,l))+" |\n"}i=d.w
if(i.length!==0){j+="\n## Top Concept Co-Occurrences\n\n| Concept A | Concept B | Shared Passages | Sample Refs |\n|---|---|---:|---|\n"
for(i=A.at(i,0,A.aO(15,"count",y.S),A.P(i).c),x=i.$ti,i=new A.N(i,i.gq(0),x.j("N<X.E>")),x=x.j("X.E");i.k();){t=i.d
if(t==null)t=x.a(t)
s=t.b
s=A.x(s,o,n)
r=A.r(m,!0,!1,!1,!1)
s=B.a.n(A.x(s,r,l))
r=t.d
r=A.x(r,o,n)
q=A.r(m,!0,!1,!1,!1)
r=B.a.n(A.x(r,q,l))
q=t.e
t=J.cX(t.f,", ")
t=A.x(t,o,n)
p=A.r(m,!0,!1,!1,!1)
j+="| "+s+" | "+r+" | "+q+" | "+B.a.n(A.x(t,p,l))+" |\n"}}return j.charCodeAt(0)==0?j:j},
eOc(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k="\t",j=" ",i="[\\r\\n]+",h="; "
for(x=d.w,w=x.length,v=y.s,u=0,t="status\tconcept_id\tlabel\tdomain\tfirst_count\tsecond_count\tfirst_forms\tsecond_forms\n";u<x.length;x.length===w||(0,A.k)(x),++u){s=x[u]
r=A.x(s.a,k,j)
q=A.r(i,!0,!1,!1,!1)
r=B.a.n(A.x(r,q,j))
q=A.x(s.b,k,j)
p=A.r(i,!0,!1,!1,!1)
q=B.a.n(A.x(q,p,j))
p=A.x(s.c,k,j)
o=A.r(i,!0,!1,!1,!1)
p=B.a.n(A.x(p,o,j))
o=B.b.v(s.f,h)
o=A.x(o,k,j)
n=A.r(i,!0,!1,!1,!1)
o=B.a.n(A.x(o,n,j))
n=B.b.v(s.r,h)
n=A.x(n,k,j)
m=A.r(i,!0,!1,!1,!1)
t+=B.b.v(A.a(["shared",r,q,p,""+s.d,""+s.e,o,B.a.n(A.x(n,m,j))],v),k)+"\n"}for(x=d.x,w=x.length,u=0;u<x.length;x.length===w||(0,A.k)(x),++u){l=x[u]
r=A.x(l.a,k,j)
q=A.r(i,!0,!1,!1,!1)
r=B.a.n(A.x(r,q,j))
q=A.x(l.b,k,j)
p=A.r(i,!0,!1,!1,!1)
q=B.a.n(A.x(q,p,j))
p=A.x(l.c,k,j)
o=A.r(i,!0,!1,!1,!1)
p=B.a.n(A.x(p,o,j))
o=B.b.v(l.f,h)
o=A.x(o,k,j)
n=A.r(i,!0,!1,!1,!1)
t+=B.b.v(A.a(["only_first",r,q,p,""+l.d,"0",B.a.n(A.x(o,n,j)),""],v),k)+"\n"}for(x=d.y,w=x.length,u=0;u<x.length;x.length===w||(0,A.k)(x),++u){l=x[u]
r=A.x(l.a,k,j)
q=A.r(i,!0,!1,!1,!1)
r=B.a.n(A.x(r,q,j))
q=A.x(l.b,k,j)
p=A.r(i,!0,!1,!1,!1)
q=B.a.n(A.x(q,p,j))
p=A.x(l.c,k,j)
o=A.r(i,!0,!1,!1,!1)
p=B.a.n(A.x(p,o,j))
o=B.b.v(l.f,h)
o=A.x(o,k,j)
n=A.r(i,!0,!1,!1,!1)
t+=B.b.v(A.a(["only_second",r,q,p,"0",""+l.d,"",B.a.n(A.x(o,n,j))],v),k)+"\n"}return t.charCodeAt(0)==0?t:t},
eOb(d){var x,w,v,u,t="\\|",s="[\\r\\n]+",r=", ",q="- **Distinct to `",p=C.wL(d.b),o=C.wL(d.e),n=d.a,m=d.c,l=d.d,k=d.f,j=B.i.K(d.r*100,1),i=d.w,h=i.length,g=d.x,f=d.y
j="# Cross-Work Concept Comparison: "+p+" \u2194 "+o+"\n\n"+("- First: `"+n+"` ("+m+") \xb7 Second: `"+l+"` ("+k+") \xb7 Jaccard overlap: **"+j+"%** \xb7 Shared: **"+h+"** \xb7 Only in first: **"+g.length+"** \xb7 Only in second: **"+f.length+"**\n")+"\n"
if(h!==0){p=j+"## Shared Concepts\n\n"+("| Concept | Domain | "+m+" Passages | "+k+" Passages | "+m+" Forms | "+k+" Forms |\n")+"|---|---|---:|---:|---|---|\n"
for(x=0;x<i.length;i.length===h||(0,A.k)(i),++x){w=i[x]
o=A.x(w.b,"|",t)
m=A.r(s,!0,!1,!1,!1)
o=B.a.n(A.x(o,m," "))
m=A.x(w.a,"|",t)
k=A.r(s,!0,!1,!1,!1)
m=B.a.n(A.x(m,k," "))
k=A.x(w.c,"|",t)
j=A.r(s,!0,!1,!1,!1)
k=B.a.n(A.x(k,j," "))
j=B.b.v(w.f,r)
j=A.x(j,"|",t)
v=A.r(s,!0,!1,!1,!1)
j=B.a.n(A.x(j,v," "))
v=B.b.v(w.r,r)
v=A.x(v,"|",t)
u=A.r(s,!0,!1,!1,!1)
p+="| "+o+" (`"+m+"`) | "+k+" | "+w.d+" | "+w.e+" | "+j+" | "+B.a.n(A.x(v,u," "))+" |\n"}p+="\n"}else p=j
if(g.length!==0)p+=q+n+"`:** "+new A.W(g,new C.dWj(),A.P(g).j("W<1,b>")).v(0,r)+"\n"
if(f.length!==0)p+=q+l+"`:** "+new A.W(f,new C.dWk(),A.P(f).j("W<1,b>")).v(0,r)+"\n"
return p.charCodeAt(0)==0?p:p},
eO0(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h="\t",g=" ",f="[\\r\\n]+"
for(x=d.f,w=x.length,v=y.s,u=y.N,t=0,s="concept_id\tlabel\tdomain\twork_count\ttotal_passages\tlanguages\tcounts_by_edition\tforms_by_language\n";t<w;++t){r=x[t]
q=r.r.gaf()
p=q.d7(q,new C.dVM(),u).v(0,"; ")
q=r.w
o=A.w(q).j("a7<1,2>")
n=A.eP(new A.a7(q,o),new C.dVN(),o.j("I.E"),u).v(0," | ")
q=A.x(r.a,h,g)
o=A.r(f,!0,!1,!1,!1)
q=B.a.n(A.x(q,o,g))
o=A.x(r.b,h,g)
m=A.r(f,!0,!1,!1,!1)
o=B.a.n(A.x(o,m,g))
m=A.x(r.c,h,g)
l=A.r(f,!0,!1,!1,!1)
m=B.a.n(A.x(m,l,g))
l=B.b.v(r.f,", ")
l=A.x(l,h,g)
k=A.r(f,!0,!1,!1,!1)
l=B.a.n(A.x(l,k,g))
k=A.x(p,h,g)
j=A.r(f,!0,!1,!1,!1)
k=B.a.n(A.x(k,j,g))
j=A.x(n,h,g)
i=A.r(f,!0,!1,!1,!1)
s+=B.b.v(A.a([q,o,m,""+r.d,""+r.e,l,k,B.a.n(A.x(j,i,g))],v),h)+"\n"}return s.charCodeAt(0)==0?s:s},
eO_(d,e){var x,w,v,u,t,s,r,q,p,o,n,m="|",l="\\|",k="[\\r\\n]+",j=" ",i=B.a.n(e).length===0?"Multilingual Subcorpus Concept Profile":"Subcorpus Concept Profile: "+C.wL(e),h=d.f,g="# "+i+"\n\n"+("- Editions: **"+d.a.length+"** ("+B.b.v(d.b,", ")+") \xb7 Passages with terms: **"+d.d+"/"+d.c+"** \xb7 Concepts attested: **"+h.length+"**\n"),f=d.e
if(f.gaA(f)){f=f.gaf()
x=f.b7(f)
B.b.a3(x,new C.dVJ())
g+="- Domains: "+new A.W(x,new C.dVK(),A.P(x).j("W<1,b>")).v(0," \xb7 ")+"\n"}g+="\n"
f=h.length
if(f===0){g+="_No attested philosophical concepts found across this subcorpus._\n"
return g.charCodeAt(0)==0?g:g}g+="| Concept | Domain | Works | Passages | Languages | Attested Forms |\n|---|---|---:|---:|---|---|\n"
for(w=y.N,v=0;v<h.length;h.length===f||(0,A.k)(h),++v){u=h[v]
t=u.w
s=A.w(t).j("a7<1,2>")
r=A.eP(new A.a7(t,s),new C.dVL(),s.j("I.E"),w).v(0,"; ")
t=A.x(u.b,m,l)
s=A.r(k,!0,!1,!1,!1)
t=B.a.n(A.x(t,s,j))
s=A.x(u.a,m,l)
q=A.r(k,!0,!1,!1,!1)
s=B.a.n(A.x(s,q,j))
q=A.x(u.c,m,l)
p=A.r(k,!0,!1,!1,!1)
q=B.a.n(A.x(q,p,j))
p=B.b.v(u.f,", ")
p=A.x(p,m,l)
o=A.r(k,!0,!1,!1,!1)
p=B.a.n(A.x(p,o,j))
o=A.x(r,m,l)
n=A.r(k,!0,!1,!1,!1)
g+="| "+t+" (`"+s+"`) | "+q+" | "+u.d+" | "+u.e+" | "+p+" | "+B.a.n(A.x(o,n,j))+" |\n"}f=d.r
if(f.length!==0){g+="\n## Top Co-Occurring Concepts\n\n| Concept A | Concept B | Shared Passages |\n|---|---|---:|\n"
for(f=A.at(f,0,A.aO(15,"count",y.S),A.P(f).c),w=f.$ti,f=new A.N(f,f.gq(0),w.j("N<X.E>")),w=w.j("X.E");f.k();){t=f.d
if(t==null)t=w.a(t)
s=t.b
s=A.x(s,m,l)
q=A.r(k,!0,!1,!1,!1)
s=B.a.n(A.x(s,q,j))
q=t.d
q=A.x(q,m,l)
p=A.r(k,!0,!1,!1,!1)
g+="| "+s+" | "+B.a.n(A.x(q,p,j))+" | "+t.e+" |\n"}}return g.charCodeAt(0)==0?g:g},
eO6(d){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j=" ",i="\t",h="[\\r\\n]+"
for(x=d.length,w=y.s,v=0,u="#separator:tab\n#html:false\n#tags column:6\n";v<d.length;d.length===x||(0,A.k)(d),++v){t=d[v]
s=A.a([],w)
r=t.x
if(r.length!==0)s.push(r)
r=t.as
if(r.length!==0)s.push(r)
q=B.b.v(s," \u2192 ")
s=A.r("[^a-z0-9]+",!0,!1,!1,!1)
p=A.x(t.c.toLowerCase(),s,"-")
s=A.x(t.w,i,j)
r=A.r(h,!0,!1,!1,!1)
s=B.a.n(A.x(s,r,j))
r=A.x(t.Q,i,j)
o=A.r(h,!0,!1,!1,!1)
r=B.a.n(A.x(r,o,j))
o=A.x(q,i,j)
n=A.r(h,!0,!1,!1,!1)
o=B.a.n(A.x(o,n,j))
n=t.d
m=t.b
n=n.length!==0?m+": "+n:m
n=A.x(n,i,j)
m=A.r(h,!0,!1,!1,!1)
n=B.a.n(A.x(n,m,j))
m=J.cX(t.e,"; ")
m=A.x(m,i,j)
l=A.r(h,!0,!1,!1,!1)
m=B.a.n(A.x(m,l,j))
l=A.x("crispfolio terminology "+p+" "+t.f+"-"+t.y,i,j)
k=A.r(h,!0,!1,!1,!1)
u+=B.b.v(A.a([s,r,o,n,m,B.a.n(A.x(l,k,j))],w),i)+"\n"}return u.charCodeAt(0)==0?u:u},
eNZ(d){var x,w,v,u,t,s,r,q,p,o,n="\t",m=" ",l="[\\r\\n]+",k=y.s,j=A.a(["concept_id","label","domain","total_passages"],k)
for(x=d.e,w=x.length,v=0;v<w;++v){u=x[v]
t=A.x(u,n,m)
s=A.r(l,!0,!1,!1,!1)
j.push(B.a.n(A.x(t,s,m)))}j=B.b.v(j,n)+"\n"
r=new A.aP(j)
for(x=d.r,w=x.length,v=0;v<w;++v){q=x[v]
j=A.x(q.a,n,m)
t=A.r(l,!0,!1,!1,!1)
j=B.a.n(A.x(j,t,m))
t=A.x(q.b,n,m)
s=A.r(l,!0,!1,!1,!1)
t=B.a.n(A.x(t,s,m))
s=A.x(q.c,n,m)
p=A.r(l,!0,!1,!1,!1)
j=A.a([j,t,B.a.n(A.x(s,p,m)),""+q.d],k)
for(t=q.e,s=t.length,o=0;o<s;++o)j.push(""+t[o])
j=B.b.v(j,n)+"\n"
j=r.a+=j}return j.charCodeAt(0)==0?j:j},
fF7(d){var x=A.x(d,"&","&amp;")
x=A.x(x,"<","&lt;")
x=A.x(x,">","&gt;")
x=A.x(x,'"',"&quot;")
return A.x(x,"'","&apos;")},
eNX(d,e){var x,w,v,u,t,s,r,q,p="&amp;",o="&lt;",n="&gt;",m="&quot;",l="&apos;",k=y.N,j=A.n(k,k)
for(k=d.length,x=0;x<d.length;d.length===k||(0,A.k)(d),++x){w=d[x]
j.i(0,w.a,w.b)
j.i(0,w.c,w.d)}k='<?xml version="1.0" encoding="UTF-8"?>\n<graphml xmlns="http://graphml.graphdrawing.org/xmlns">\n  <key id="label" for="node" attr.name="label" attr.type="string"/>\n  <key id="weight" for="edge" attr.name="weight" attr.type="int"/>\n  <key id="refs" for="edge" attr.name="refs" attr.type="string"/>\n'+('  <graph id="'+C.fF7(e.length===0?"concept_network":e)+'" edgedefault="undirected">\n')
v=j.$ti.j("ar<1>")
u=A.L(new A.ar(j,v),v.j("I.E"))
B.b.av(u)
for(v=u.length,x=0;x<u.length;u.length===v||(0,A.k)(u),++x){t=u[x]
s=A.x(t,"&",p)
s=A.x(s,"<",o)
s=A.x(s,">",n)
s=A.x(s,'"',m)
s=A.x(s,"'",l)
r=j.h(0,t)
r.toString
r=A.x(r,"&",p)
r=A.x(r,"<",o)
r=A.x(r,">",n)
r=A.x(r,'"',m)
k=k+('    <node id="'+s+'">\n')+('      <data key="label">'+A.x(r,"'",l)+"</data>\n")+"    </node>\n"}for(q=0;q<d.length;++q){w=d[q]
v=A.x(w.a,"&",p)
v=A.x(v,"<",o)
v=A.x(v,">",n)
v=A.x(v,'"',m)
v=A.x(v,"'",l)
s=A.x(w.c,"&",p)
s=A.x(s,"<",o)
s=A.x(s,">",n)
s=A.x(s,'"',m)
s=A.x(s,"'",l)
r=J.cX(w.f,"; ")
r=A.x(r,"&",p)
r=A.x(r,"<",o)
r=A.x(r,">",n)
r=A.x(r,'"',m)
k=k+('    <edge id="e'+q+'" source="'+v+'" target="'+s+'">\n')+('      <data key="weight">'+w.e+"</data>\n")+('      <data key="refs">'+A.x(r,"'",l)+"</data>\n")+"    </edge>\n"}k+="  </graph>\n</graphml>\n"
return k.charCodeAt(0)==0?k:k},
doU(d){var x=A.r("[\\r\\n]+",!0,!1,!1,!1),w=B.a.n(A.x(d,x," "))
if(B.a.l(w,",")||B.a.l(w,'"'))return'"'+A.x(w,'"','""')+'"'
return w},
eNW(d,e){var x,w,v,u,t,s,r,q,p,o,n,m=y.s,l=A.a(["edition_id","title","language","total_passages"],m)
for(x=d.a,w=x.length,v=0;v<w;++v)l.push(C.doU(x[v]))
l=B.b.v(l,",")+"\n"
u=new A.aP(l)
for(x=d.d,w=x.length,v=0;v<w;++v){t=x[v]
l=t.d
s=A.a([C.doU(t.a),C.doU(t.b),C.doU(t.c),""+l],m)
for(r=t.e,q=r.length,p=l<=0,o=0;o<q;++o){if(e)n=B.i.K(p?0:r[o]*1000/l,2)
else n=""+r[o]
s.push(n)}l=B.b.v(s,",")+"\n"
l=u.a+=l}return l.charCodeAt(0)==0?l:l},
eMZ(b2){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9=b2.d,b0=b2.a.length,b1=a9.length
if(b1<2||b0===0)return D.Id
x=A.a([],y.b)
for(w=y.n,v=0;v<b1;++v){u=a9[v]
t=A.a([],w)
for(s=u.e,r=u.d,q=r<=0,p=0;p<b0;++p)t.push(q?0:s[p]*1000/r)
x.push(t)}w=A.a([],w)
for(t=x.length,s=y.V,v=0;v<x.length;x.length===t||(0,A.k)(x),++v)w.push(Math.sqrt(B.b.bl(x[v],0,new C.dRN(),s)))
o=A.a([],y.i)
for(t=y.N,s=y.D,r=y.C,q=r.j("N<X.E>"),n=r.j("X.E"),m=b2.b,l=y.k,k=0;k<b1;k=j)for(j=k+1,i=j;i<b1;++i){h=A.a([],l)
for(g=0,p=0;p<b0;++p){f=x[k][p]
e=x[i][p]
if(f>0&&e>0){d=f*e
g+=d
h.push(new A.f(d,m[p]))}}a0=w[k]*w[i]
a1=a0<=0?0:B.i.a5(g/a0,0,1)
B.b.a3(h,new C.dRO())
a2=a9[k]
a3=a9[i]
a4=h.length
a5=[]
a6=new A.bs(h,0,5,r)
a6.cH(h,0,5,s)
a6=new A.N(a6,a6.gq(0),q)
while(a6.k()){a7=a6.d
a5.push((a7==null?n.a(a7):a7).b)}a8=A.dI(a5,!1,t)
a8.$flags=3
o.push(new C.xi(a2.a,a2.b,a2.c,a3.a,a3.b,a3.c,a1,a4,a8))}B.b.a3(o,new C.dRP())
return o},
eo3(a0){var x,w,v,u,t,s,r,q,p,o,n,m,l,k,j,i,h="|",g="\\|",f="[\\r\\n]+",e=" ",d=B.a.n("").length!==0
if(d)x="# "+C.wL("")
else{w=a0.length
x=w===1?"# "+C.wL(B.b.gaz(a0).b)+" (`"+B.b.gaz(a0).a+"`)":"# Philosophical Terminology Registry ("+w+")"}w=x+"\n"
v=a0.length
if(v===0){d=w+"\n_No matching philosophical concepts._\n"
return d.charCodeAt(0)==0?d:d}for(u=y.N,t=0;s=a0.length,t<s;a0.length===v||(0,A.k)(a0),++t){r=a0[t]
w+="\n"
if(s>1||d){s=A.x(r.b,h,g)
q=A.r(f,!0,!1,!1,!1)
w=w+("## "+B.a.n(A.x(s,q,e))+" (`"+r.a+"`)\n")+"\n"}s=A.x(r.c,h,g)
q=A.r(f,!0,!1,!1,!1)
w+="- **Domain:** "+B.a.n(A.x(s,q,e))+"\n"
s=r.e
if(s.length!==0){s=A.x(s,h,g)
q=A.r(f,!0,!1,!1,!1)
w+="- **Sense:** "+B.a.n(A.x(s,q,e))+"\n"}s=r.w
q=J.aa(s)
w=(q.gaA(s)?w+("- **Canonical loci:** "+q.d7(s,C.eSu(),u).v(0,"; ")+"\n"):w)+"\n| Language | Form | Transliteration | Variants |\n|---|---|---|---|\n"
for(s=r.d,q=s.length,p=0;p<s.length;s.length===q||(0,A.k)(s),++p){o=s[p]
n=o.c
m=o.a
if(n.length!==0)m=m+"-"+n
n=A.x(m,h,g)
l=A.r(f,!0,!1,!1,!1)
n=B.a.n(A.x(n,l,e))
l=A.x(o.b,h,g)
k=A.r(f,!0,!1,!1,!1)
l=B.a.n(A.x(l,k,e))
k=A.x(o.d,h,g)
j=A.r(f,!0,!1,!1,!1)
k=B.a.n(A.x(k,j,e))
j=J.cX(o.e,", ")
j=A.x(j,h,g)
i=A.r(f,!0,!1,!1,!1)
w+="| "+n+" | "+l+" | "+k+" | "+B.a.n(A.x(j,i,e))+" |\n"}}return w.charCodeAt(0)==0?w:w},
eNU(d,e,f){var x,w,v,u,t,s,r,q,p,o,n,m="\\|",l="[\\r\\n]+",k=new A.H(d,new C.dVH(),A.P(d).j("H<1>")).gq(0),j=d.length,i=e.length!==0&&f.length!==0?"# Terminology Translation Audit: "+C.wL(e)+" \u2192 "+C.wL(f):"# Terminology Translation Audit",h=d.length
j=i+"\n\n"+("- **Total checks:** "+h+" ("+k+" matched, "+(j-k)+" unmatched)\n")
if(h===0){j+="\n_No terminology comparison entries._\n"
return j.charCodeAt(0)==0?j:j}j+="\n| Ref | Concept | Domain | Status | Source | Target |\n|---|---|---|---|---|---|\n"
for(x=0;x<d.length;d.length===h||(0,A.k)(d),++x){w=d[x]
v=w.r
u=v.length!==0?v+" (`"+w.e+"`)":"\u2014"
v=w.w
t=v.length!==0?v+" (`"+w.f+"`)":"\u2014"
v=A.x(w.d,"|",m)
s=A.r(l,!0,!1,!1,!1)
v=B.a.n(A.x(v,s," "))
s=A.x(w.b,"|",m)
r=A.r(l,!0,!1,!1,!1)
s=B.a.n(A.x(s,r," "))
r=A.x(w.c,"|",m)
q=A.r(l,!0,!1,!1,!1)
r=B.a.n(A.x(r,q," "))
q=w.z?"matched":"unmatched"
p=A.x(u,"|",m)
o=A.r(l,!0,!1,!1,!1)
p=B.a.n(A.x(p,o," "))
o=A.x(t,"|",m)
n=A.r(l,!0,!1,!1,!1)
j+="| "+v+" | "+s+" (`"+w.a+"`) | "+r+" | "+q+" | "+p+" | "+B.a.n(A.x(o,n," "))+" |\n"}return j.charCodeAt(0)==0?j:j},
eNY(d){var x,w,v,u=d.b,t=d.e,s=t.length,r="# Conceptual Progression: "+C.wL(u.length!==0?u:d.a)+" (`"+d.a+"`)\n\n"+("- **Language:** `"+d.c+"` \xb7 **Passages:** "+d.d+" \xb7 **Bins:** "+s+"\n"),q=d.r,p=q.length
if(p===0){t=r+"\n_No philosophical concepts detected across bins._\n"
return t.charCodeAt(0)==0?t:t}t=r+"\n"+("| Concept | Domain | Total | "+new A.W(t,C.eSu(),A.P(t).j("W<1,b>")).v(0," | ")+" |\n")+("|---|---|---:|"+B.b.v(A.aE(s,"---:",!1,y.N),"|")+"|\n")
for(x=0;x<p;++x){w=q[x]
s=A.x(w.b,"|","\\|")
r=A.r("[\\r\\n]+",!0,!1,!1,!1)
s=B.a.n(A.x(s,r," "))
r=A.x(w.c,"|","\\|")
v=A.r("[\\r\\n]+",!0,!1,!1,!1)
t+="| "+s+" (`"+w.a+"`) | "+B.a.n(A.x(r,v," "))+" | "+w.d+" | "+B.b.v(w.e," | ")+" |\n"}return t.charCodeAt(0)==0?t:t},
Iu:function Iu(d,e,f,g,h,i,j){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j},
bWE:function bWE(d,e,f,g,h,i,j,k,l,m){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j
_.w=k
_.x=l
_.y=m},
dRR:function dRR(){},
dWl:function dWl(){},
dWm:function dWm(){},
dWj:function dWj(){},
dWk:function dWk(){},
dVM:function dVM(){},
dVN:function dVN(){},
dVJ:function dVJ(){},
dVK:function dVK(){},
dVL:function dVL(){},
xi:function xi(d,e,f,g,h,i,j,k,l){var _=this
_.a=d
_.b=e
_.c=f
_.d=g
_.e=h
_.f=i
_.r=j
_.w=k
_.x=l},
dRN:function dRN(){},
dRO:function dRO(){},
dRP:function dRP(){},
dVH:function dVH(){}},D
J=c[1]
A=c[0]
B=c[2]
C=a.updateHolder(c[177],C)
D=c[219]
C.Iu.prototype={
G(){var x=this
return A.Q(["conceptId",x.a,"label",x.b,"domain",x.c,"firstPassageCount",x.d,"secondPassageCount",x.e,"firstForms",x.f,"secondForms",x.r],y.N,y.X)}}
C.bWE.prototype={
G(){var x,w,v=this,u=v.w,t=u.length,s=v.x,r=s.length,q=v.y,p=q.length,o=y.d,n=A.a([],o)
for(x=u.length,w=0;w<u.length;u.length===x||(0,A.k)(u),++w)n.push(u[w].G())
u=A.a([],o)
for(x=s.length,w=0;w<s.length;s.length===x||(0,A.k)(s),++w)u.push(s[w].G())
s=A.a([],o)
for(o=q.length,w=0;w<q.length;q.length===o||(0,A.k)(q),++w)s.push(q[w].G())
return A.Q(["firstEditionId",v.a,"firstTitle",v.b,"firstLanguage",v.c,"secondEditionId",v.d,"secondTitle",v.e,"secondLanguage",v.f,"jaccardSimilarity",v.r,"sharedCount",t,"onlyInFirstCount",r,"onlyInSecondCount",p,"shared",n,"onlyInFirst",u,"onlyInSecond",s],y.N,y.X)}}
C.xi.prototype={
G(){var x=this
return A.Q(["firstEditionId",x.a,"firstTitle",x.b,"firstLanguage",x.c,"secondEditionId",x.d,"secondTitle",x.e,"secondLanguage",x.f,"cosineSimilarity",A.cn(B.i.K(x.r,4)),"sharedConceptCount",x.w,"topSharedLabels",x.x],y.N,y.X)}}
var z=a.updateTypes(["e(Iu,Iu)","e(xi,xi)","b(b)"])
C.dRR.prototype={
$2(d,e){var x=B.h.P(e.d+e.e,d.d+d.e)
return x!==0?x:B.a.P(d.b,e.b)},
$S:z+0}
C.dWl.prototype={
$2(d,e){return B.h.P(e.b,d.b)},
$S:37}
C.dWm.prototype={
$1(d){return d.a+" ("+d.b+")"},
$S:200}
C.dWj.prototype={
$1(d){return C.wL(d.b)+" ("+d.d+")"},
$S:523}
C.dWk.prototype={
$1(d){return C.wL(d.b)+" ("+d.d+")"},
$S:523}
C.dVM.prototype={
$1(d){return d.a+"="+d.b},
$S:200}
C.dVN.prototype={
$1(d){return d.a+": "+J.cX(d.b,", ")},
$S:511}
C.dVJ.prototype={
$2(d,e){return B.h.P(e.b,d.b)},
$S:37}
C.dVK.prototype={
$1(d){return d.a+" ("+d.b+")"},
$S:200}
C.dVL.prototype={
$1(d){return d.a+": "+J.cX(d.b,", ")},
$S:511}
C.dRN.prototype={
$2(d,e){return d+e*e},
$S:40}
C.dRO.prototype={
$2(d,e){return B.i.P(e.a,d.a)},
$S:2486}
C.dRP.prototype={
$2(d,e){var x=B.i.P(e.r,d.r)
return x!==0?x:B.h.P(e.w,d.w)},
$S:z+1}
C.dVH.prototype={
$1(d){return d.z},
$S:360};(function installTearOffs(){var x=a._static_1
x(C,"eSu","wL",2)})();(function inheritance(){var x=a.inheritMany
x(A.a_,[C.Iu,C.bWE,C.xi])
x(A.lb,[C.dRR,C.dWl,C.dVJ,C.dRN,C.dRO,C.dRP])
x(A.iF,[C.dWm,C.dWj,C.dWk,C.dVM,C.dVN,C.dVK,C.dVL,C.dVH])})()
var y=(function rtii(){var x=A.ai
return{i:x("z<xi>"),b:x("z<v<O>>"),d:x("z<K<b,a_?>>"),k:x("z<+(O,b)>"),O:x("z<Iu>"),s:x("z<b>"),x:x("z<ab>"),T:x("z<d>"),K:x("z<uo>"),n:x("z<O>"),J:x("v<K<b,a_?>>"),j:x("v<@>"),W:x("v<a_?>"),f:x("K<@,@>"),F:x("K<a_?,a_?>"),D:x("+(O,b)"),N:x("b"),C:x("bs<+(O,b)>"),m:x("uo"),V:x("O"),S:x("e"),X:x("a_?")}})();(function constants(){var x=a.makeConstList
D.aLq=new A.ad('Expected a JSON list or {"concepts": [...]} object.',null,null)
D.Id=x([],y.i)})()};
(a=>{a["SJo/TnFXziZvQ7C+uw7Ptfv3kMk="]=a.current})($__dart_deferred_initializers__);