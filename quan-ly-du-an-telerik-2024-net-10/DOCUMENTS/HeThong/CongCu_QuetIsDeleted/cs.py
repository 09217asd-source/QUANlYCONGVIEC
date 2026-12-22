import re,os,json,collections,sys
st=json.load(open('stat.json'))
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../PROJECTBASE'))+'/'
S={k.split('.')[-1].upper():v for k,v in st.items()}
out=[]
for base in ('CORE','BE'):
  for dp,dn,fn in os.walk(R+base):
    if any(x in dp for x in('/obj','/bin','/wwwroot')): continue
    for f in fn:
      if not f.endswith('.cs'): continue
      s=open(os.path.join(dp,f),encoding='utf-8-sig',errors='replace').read()
      # bo chu thich //
      for m in re.finditer(r'(?:GetRepository|Repository|Set)<\s*(?:[\w.]+\.)?(\w+)\s*>\s*\(\)\s*(?:\.AsNoTracking\(\))?\s*\.(\w+)\(',s):
        ls=s.rfind('\n',0,m.start())+1
        if s[ls:m.start()].lstrip().startswith('//'): continue
        # doi so
        i=m.end();d=1
        while i<len(s) and d: d+= (s[i]=='(')-(s[i]==')'); i+=1
        end=s.find(';',i); 
        out.append(dict(f=os.path.join(dp,f)[len(R):],l=s.count('\n',0,m.start())+1,b=m[1],m=m[2],a=re.sub(r'\s+',' ',s[m.end():i-1]),r=re.sub(r'\s+',' ',s[i:min(end,i+500)])))
json.dump(out,open('cs.json','w'),ensure_ascii=False)
print(len(out),collections.Counter(x['m'] for x in out).most_common(25))
miss=[x for x in out if x['b'].upper() in S and 'IsDeleted' not in x['a']+x['r'] and 'isDeleted' not in x['a']+x['r']]
print('co cot, khong loc',len(miss),collections.Counter(x['m'] for x in miss))
print('bang khong nhan ra',collections.Counter(x['b'] for x in out if x['b'].upper() not in S).most_common(30))
