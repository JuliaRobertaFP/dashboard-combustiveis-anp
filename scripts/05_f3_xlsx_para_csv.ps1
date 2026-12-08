# Converte cada aba das planilhas F3 (.xlsx) em CSV UTF-8 (separador ';') em data/extracted/f3/<arquivo>/<aba>.csv
# Le o XML interno do .xlsx diretamente (somente leitura). Os originais em data/raw nao sao alterados.
# Celulas numericas saem como o valor bruto do Excel (datas = numero serial do Excel).
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root 'data\raw\f3'; $dst = Join-Path $root 'data\extracted\f3'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem, System.Xml
Add-Type -ReferencedAssemblies System.IO.Compression, System.IO.Compression.FileSystem, System.Xml -TypeDefinition @'
using System; using System.IO; using System.IO.Compression; using System.Xml; using System.Text; using System.Collections.Generic;
public static class XlsxDump {
  static string Q(string s){ if(s==null) return ""; if(s.IndexOfAny(new char[]{';','"','\n','\r'})>=0) return "\"" + s.Replace("\"","\"\"") + "\""; return s; }
  static int ColIdx(string r){ int n=0; foreach(char ch in r){ if(ch>='A'&&ch<='Z') n=n*26+(ch-'A'+1); else break; } return n-1; }
  public static string Run(string xlsx, string outDir){
    var log = new StringBuilder();
    using(var z = ZipFile.OpenRead(xlsx)){
      var ss = new List<string>();
      var sse = z.GetEntry("xl/sharedStrings.xml");
      if(sse!=null) using(var r = XmlReader.Create(sse.Open())){
        while(r.Read()){ if(r.NodeType==XmlNodeType.Element && r.LocalName=="si"){ var sb=new StringBuilder();
          using(var sub = r.ReadSubtree()){ bool inT=false; while(sub.Read()){
            if(sub.NodeType==XmlNodeType.Element && sub.LocalName=="t") inT=!sub.IsEmptyElement;
            else if(sub.NodeType==XmlNodeType.EndElement && sub.LocalName=="t") inT=false;
            else if(inT && (sub.NodeType==XmlNodeType.Text || sub.NodeType==XmlNodeType.SignificantWhitespace || sub.NodeType==XmlNodeType.Whitespace)) sb.Append(sub.Value); } }
          ss.Add(sb.ToString()); } } }
      var rels = new Dictionary<string,string>();
      using(var r = XmlReader.Create(z.GetEntry("xl/_rels/workbook.xml.rels").Open())){ while(r.Read()) if(r.NodeType==XmlNodeType.Element && r.LocalName=="Relationship") rels[r.GetAttribute("Id")] = r.GetAttribute("Target"); }
      var sheets = new List<KeyValuePair<string,string>>();
      using(var r = XmlReader.Create(z.GetEntry("xl/workbook.xml").Open())){ while(r.Read()) if(r.NodeType==XmlNodeType.Element && r.LocalName=="sheet"){
        string rid=null; for(int i=0;i<r.AttributeCount;i++){ r.MoveToAttribute(i); if(r.LocalName=="id") rid=r.Value; } r.MoveToElement();
        sheets.Add(new KeyValuePair<string,string>(r.GetAttribute("name"), rels[rid])); } }
      foreach(var sh in sheets){
        string target = sh.Value.TrimStart('/'); if(!target.StartsWith("xl/")) target = "xl/" + target;
        string safe = sh.Key; foreach(char c in Path.GetInvalidFileNameChars()) safe = safe.Replace(c,'_');
        long rows=0; int maxc=0;
        using(var w = new StreamWriter(Path.Combine(outDir, safe + ".csv"), false, new UTF8Encoding(false)))
        using(var r = XmlReader.Create(z.GetEntry(target).Open())){
          var row = new List<string>();
          while(r.Read()){
            if(r.NodeType==XmlNodeType.Element && r.LocalName=="row"){ row.Clear(); if(r.IsEmptyElement){ w.WriteLine(); rows++; } }
            else if(r.NodeType==XmlNodeType.Element && r.LocalName=="c"){
              string cref=r.GetAttribute("r"), t=r.GetAttribute("t"); string val=null;
              if(!r.IsEmptyElement){ var sb=new StringBuilder(); bool inV=false;
                using(var sub = r.ReadSubtree()){ while(sub.Read()){
                  if(sub.NodeType==XmlNodeType.Element && (sub.LocalName=="v" || sub.LocalName=="t")) inV=!sub.IsEmptyElement;
                  else if(sub.NodeType==XmlNodeType.EndElement && (sub.LocalName=="v" || sub.LocalName=="t")) inV=false;
                  else if(inV && (sub.NodeType==XmlNodeType.Text || sub.NodeType==XmlNodeType.SignificantWhitespace || sub.NodeType==XmlNodeType.Whitespace)) sb.Append(sub.Value); } }
                val = sb.ToString(); }
              if(t=="s" && val!=null) val = ss[int.Parse(val)];
              int ci = cref!=null ? ColIdx(cref) : row.Count;
              while(row.Count<ci) row.Add(""); row.Add(val ?? "");
            }
            else if(r.NodeType==XmlNodeType.EndElement && r.LocalName=="row"){
              if(row.Count>maxc) maxc=row.Count; var parts=new string[row.Count]; for(int i=0;i<row.Count;i++) parts[i]=Q(row[i]);
              w.WriteLine(string.Join(";", parts)); rows++; }
          }
        }
        log.AppendLine(Path.GetFileName(xlsx) + "\t" + sh.Key + "\t" + rows + "\t" + maxc);
      }
    }
    return log.ToString();
  }
}
'@
$lines = @()
foreach($f in Get-ChildItem $src -Recurse -Filter *.xlsx){
  $d = Join-Path $dst $f.BaseName
  if(Test-Path $d){ Remove-Item $d -Recurse -Force -Confirm:$false }
  New-Item -ItemType Directory -Force $d | Out-Null
  $lines += ([XlsxDump]::Run($f.FullName, $d)).Trim() -split "`r?`n"
}
$tab = $lines | ConvertFrom-Csv -Delimiter "`t" -Header arquivo,aba,linhas,colunas
$tab | Export-Csv (Join-Path $root 'docs\validacao\f3_abas.csv') -NoTypeInformation -Encoding UTF8
$tab | Format-Table -AutoSize | Out-String -Width 200
