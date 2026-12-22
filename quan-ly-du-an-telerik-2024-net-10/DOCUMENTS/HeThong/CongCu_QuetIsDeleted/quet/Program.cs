// Quét chỗ đọc bảng có cột IsDeleted mà không lọc. Vào: <mod.json> <col.json> <ra.json>
using System.Text.Json; using Microsoft.SqlServer.TransactSql.ScriptDom;
var mod=JsonSerializer.Deserialize<Dictionary<string,JsonElement>>(File.ReadAllText(args[0]));
var cols=JsonSerializer.Deserialize<Dictionary<string,List<JsonElement>>>(File.ReadAllText(args[1]));
var bang=new Dictionary<string,bool>(StringComparer.OrdinalIgnoreCase); var cot=new Dictionary<string,HashSet<string>>(StringComparer.OrdinalIgnoreCase);
foreach(var (t,cs) in cols){ var n=t.Substring(t.IndexOf('.')+1); cot[n]=cs.Select(x=>x[0].GetString()).ToHashSet(StringComparer.OrdinalIgnoreCase);
  foreach(var x in cs) if(x[0].GetString().Equals("IsDeleted",StringComparison.OrdinalIgnoreCase)) bang[n]=x[2].GetBoolean(); }
var ra=new List<object>(); var loi=new List<string>(); int nMod=0,nDoc=0;
foreach(var (ten,e) in mod){ var sql=e.GetProperty("d").GetString(); if(sql==null){loi.Add(ten+": mã hoá");continue;}
  nMod++; var p=new TSql150Parser(true); var f=p.Parse(new StringReader(sql),out var er); if(er.Count>0||f==null){loi.Add(ten+": "+er.FirstOrDefault()?.Message);if(f==null)continue;}
  var v=new V{bang=bang,cot=cot,ten=ten,loai=e.GetProperty("t").GetString(),sql=sql,ra=ra}; f.Accept(v); nDoc+=v.n; }
File.WriteAllText(args[2],JsonSerializer.Serialize(new{nMod,nDoc,loi,ra},new JsonSerializerOptions{Encoder=System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping}));
Console.WriteLine($"mod {nMod} doc {nDoc} dong {ra.Count} loi {loi.Count}"); foreach(var l in loi.Take(10)) Console.WriteLine(l);

class Ref{public string bang,alias;public bool outer;public NamedTableReference nt;public BooleanExpression on;}
class AliasV:TSqlFragmentVisitor{public HashSet<string> a=new(StringComparer.OrdinalIgnoreCase);public override void Visit(NamedTableReference x){a.Add(x.Alias?.Value??x.SchemaObject.BaseIdentifier.Value);}}
// Bỏ cột thuộc truy vấn con: không tiền tố, hoặc tiền tố là bí danh khai trong chính truy vấn con
class CotV:TSqlFragmentVisitor{public List<ColumnReferenceExpression> c=new();public TSqlFragment goc;Stack<HashSet<string>> s=new();
 public override void ExplicitVisit(QuerySpecification q){if(q==goc){base.ExplicitVisit(q);return;}var v=new AliasV();q.FromClause?.Accept(v);s.Push(v.a);base.ExplicitVisit(q);s.Pop();}
 public override void Visit(ColumnReferenceExpression x){if(s.Count>0){var m=x.MultiPartIdentifier;var t=m!=null&&m.Identifiers.Count>1?m.Identifiers[^2].Value:null;if(t==null||s.Any(z=>z.Contains(t)))return;}c.Add(x);}}
class V:TSqlFragmentVisitor{
 public Dictionary<string,bool> bang;public Dictionary<string,HashSet<string>> cot;public string ten,loai,sql;public List<object> ra;public int n;
 static List<ColumnReferenceExpression> Cot(TSqlFragment f){var v=new CotV{goc=f};f?.Accept(v);return v.c;}
 static string Q(ColumnReferenceExpression c)=>c.MultiPartIdentifier?.Identifiers.Count>1?c.MultiPartIdentifier.Identifiers[^2].Value:null;
 static string N(ColumnReferenceExpression c)=>c.MultiPartIdentifier?.Identifiers.LastOrDefault()?.Value;
 string T(TSqlFragment f)=>f==null||f.StartOffset<0?"":sql.Substring(f.StartOffset,Math.Min(f.FragmentLength,900));
 void Gom(TableReference t,bool o,List<Ref> r,List<BooleanExpression> ons,BooleanExpression on){
  switch(t){
   case QualifiedJoin j: ons.Add(j.SearchCondition); bool l=o||j.QualifiedJoinType is QualifiedJoinType.RightOuter or QualifiedJoinType.FullOuter, p=o||j.QualifiedJoinType is QualifiedJoinType.LeftOuter or QualifiedJoinType.FullOuter; Gom(j.FirstTableReference,l,r,ons,on);Gom(j.SecondTableReference,p,r,ons,j.SearchCondition);break;
   case UnqualifiedJoin u: Gom(u.FirstTableReference,o,r,ons,on);Gom(u.SecondTableReference,o||u.UnqualifiedJoinType==UnqualifiedJoinType.OuterApply,r,ons,null);break;
   case JoinParenthesisTableReference jp: Gom(jp.Join,o,r,ons,on);break;
   case NamedTableReference nt: r.Add(new Ref{bang=nt.SchemaObject.BaseIdentifier.Value,alias=nt.Alias?.Value??nt.SchemaObject.BaseIdentifier.Value,outer=o,nt=nt,on=on});break;
  }}
 void Xu(FromClause from,WhereClause w,TSqlFragment khoi,string kieu,string dich){
  if(from==null)return; var r=new List<Ref>();var ons=new List<BooleanExpression>(); foreach(var t in from.TableReferences)Gom(t,false,r,ons,null);
  var all=Cot(khoi);
  var cWhere=Cot(w); var cOn=ons.SelectMany(x=>Cot(x)).ToList();
  foreach(var x in r){ if(!bang.TryGetValue(x.bang,out var nul))continue; n++;
   bool Cua(ColumnReferenceExpression c){var q=Q(c); return N(c)?.Equals("IsDeleted",StringComparison.OrdinalIgnoreCase)==true&&(q==null?r.Count(z=>bang.ContainsKey(z.bang))==1:q.Equals(x.alias,StringComparison.OrdinalIgnoreCase));}
   var lw=cWhere.Where(Cua).ToList();var lo=cOn.Where(Cua).ToList();
   // biểu thức so sánh chứa cột
   string bt="";foreach(var c in lw.Concat(lo)){int a=Math.Max(0,c.StartOffset-25),b=Math.Min(sql.Length,c.StartOffset+c.FragmentLength+25);bt+=sql[a..b].Replace("\r"," ").Replace("\n"," ")+" ¦ ";}
   bool sel=all.Any(Cua)&&lw.Count+lo.Count==0;
   var dung=all.Where(c=>Q(c)?.Equals(x.alias,StringComparison.OrdinalIgnoreCase)==true).Select(N).Where(z=>z!=null).Distinct(StringComparer.OrdinalIgnoreCase).ToList();
   bool khoaId=x.on!=null&&Cot(x.on).Any(c=>N(c)?.Equals("Id",StringComparison.OrdinalIgnoreCase)==true&&Q(c)?.Equals(x.alias,StringComparison.OrdinalIgnoreCase)==true);
   bool whereId=w!=null&&Cot(w).Any(c=>N(c)?.Equals("Id",StringComparison.OrdinalIgnoreCase)==true&&(Q(c)==null||Q(c).Equals(x.alias,StringComparison.OrdinalIgnoreCase)));
   ra.Add(new{ten,loai,kieu,dich,bang=x.bang,alias=x.alias,nul,outer=x.outer,loc=lw.Count+lo.Count>0,oWhere=lw.Count>0,oOn=lo.Count>0,bt,sel,khoaId,whereId,soBang=r.Count,cot=dung,dong=khoi.StartLine,vt=x.nt.StartOffset,dongBang=x.nt.StartLine,doan=T(khoi),where=T(w),on=T(x.on)});
  }}
 public override void Visit(QuerySpecification q){Xu(q.FromClause,q.WhereClause,q,"SELECT",null);}
 public override void Visit(UpdateSpecification q){Xu(q.FromClause,q.WhereClause,q,"UPDATE",T(q.Target));}
 public override void Visit(DeleteSpecification q){Xu(q.FromClause,q.WhereClause,q,"DELETE",T(q.Target));}
}
