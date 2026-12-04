import Foundation

/// Dependency-free syntax highlighter + copy buttons for reader-mode code blocks (Obsidian only).
var readerHighlightScript: String {
    guard UserDefaults.standard.string(forKey: "appStyle") == "obsidian" else { return "" }
    return "<script>" + readerHighlightJS + "</script>"
}

private let readerHighlightJS = #"""
(function(){
  var KW = 'abstract|as|async|await|break|case|catch|class|const|continue|def|default|defer|del|delete|do|elif|else|enum|except|export|extends|extern|false|final|finally|fn|for|from|func|function|go|if|impl|import|in|interface|is|lambda|let|loop|match|mod|module|new|nil|None|not|null|or|and|override|package|pass|private|protected|pub|public|raise|return|self|Self|static|struct|super|switch|this|throw|throws|trait|true|True|False|try|type|typeof|undefined|union|unsafe|use|using|var|void|while|with|yield|echo|sudo|pip|npm|git|cd|ls|mkdir|SELECT|FROM|WHERE|INSERT|UPDATE|DELETE|JOIN|ON|GROUP|ORDER|BY|LIMIT|CREATE|TABLE|INTO|VALUES|AND|OR|NOT|NULL|AS';
  var HASH = /^(python|py|bash|sh|shell|zsh|yaml|yml|ruby|rb|toml|r|perl|dockerfile|makefile|ini|conf|text|plain)$/;
  var parts = [
    /(\/\*[\s\S]*?\*\/)/.source,
    /(\/\/[^\n]*|--[^\n]*)/.source,
    /((?:^|[ \t])#[^\n]*)/.source,
    /("""[\s\S]*?"""|'''[\s\S]*?'''|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'|`(?:\\.|[^`\\])*`)/.source,
    /(\b0x[0-9a-fA-F]+\b|\b\d+(?:\.\d+)?(?:e[+-]?\d+)?\b)/.source,
    '(\\b(?:' + KW + ')\\b)',
    /(\b[A-Z][A-Za-z0-9_]*\b)/.source,
    /(\b[A-Za-z_][A-Za-z0-9_]*(?=\())/.source,
    /([{}()\[\];,.:=<>+\-*\/%!&|^~?]+)/.source
  ];
  var re = new RegExp(parts.join('|'), 'gm');
  function esc(t){ return t.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;'); }
  function span(c, t){ return '<span class="' + c + '">' + esc(t) + '</span>'; }
  function lang(pre, code){
    var c = (code.className + ' ' + pre.className + ' ' + ((pre.parentNode && pre.parentNode.className) || '')).toLowerCase();
    var m = c.match(/(?:language|lang)-([a-z0-9+#]+)/);
    return m ? m[1] : '';
  }
  function hl(text, lg){
    var hashOK = lg ? HASH.test(lg) : (!/^\s*#\s*(include|define|if|pragma|import)/m.test(text) && !/\/\//.test(text));
    var dashOK = !lg || /^(sql|lua|haskell|hs)$/.test(lg);
    return text.replace(re, function(m,a,b,c,d,e,f,g,h,i){
      if (a) return span('tk-c', a);
      if (b) return (b.slice(0,2) === '--' && !dashOK) ? esc(b) : span('tk-c', b);
      if (c) { if (!hashOK) return esc(c); var lead = c.match(/^[ \t]*/)[0]; return lead + span('tk-c', c.slice(lead.length)); }
      if (d) return span('tk-s', d);
      if (e) return span('tk-n', e);
      if (f) return span('tk-k', f);
      if (g) return span('tk-t', g);
      if (h) return span('tk-f', h);
      if (i) return span('tk-p', i);
      return esc(m);
    });
  }
  function copy(text, btn){
    var ta = document.createElement('textarea'); ta.value = text; ta.style.position = 'fixed'; ta.style.opacity = '0';
    document.body.appendChild(ta); ta.select(); try { document.execCommand('copy'); } catch(e) {} ta.remove();
    var old = btn.innerHTML; btn.classList.add('done'); btn.textContent = 'copied';
    setTimeout(function(){ btn.classList.remove('done'); btn.innerHTML = old; }, 1400);
  }
  var ICON = '<svg width="14" height="14" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.3"><rect x="5.5" y="5.5" width="8" height="8" rx="1.8"/><path d="M10.5 3.5v-.2A1.8 1.8 0 0 0 8.7 1.5H3.8A1.8 1.8 0 0 0 2 3.3v4.9a1.8 1.8 0 0 0 1.8 1.8h.2"/></svg>';
  document.querySelectorAll('.reader-content pre').forEach(function(pre){
    if (pre.dataset.hl) return; pre.dataset.hl = '1';
    var code = pre.querySelector('code') || pre;
    var raw = code.textContent;
    code.innerHTML = hl(raw, lang(pre, code));
    var wrap = document.createElement('div'); wrap.className = 'code-wrap';
    pre.parentNode.insertBefore(wrap, pre); wrap.appendChild(pre);
    var b = document.createElement('button'); b.className = 'copy-btn'; b.type = 'button'; b.innerHTML = ICON; b.title = 'Copy';
    b.addEventListener('click', function(){ copy(raw, b); });
    wrap.appendChild(b);
  });
})();
"""#
