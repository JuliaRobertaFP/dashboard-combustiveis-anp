/*
 * Interface da V2.14: assistente em painel lateral retrátil, zoom do mapa na UF selecionada,
 * destaque da variação semestral e fechamento das caixas de informação.
 * Só interface: não lê nem altera dados, cálculos ou filtros além do que os controles
 * existentes já fazem (o botão "← Brasil" usa o mesmo dash.setParams({uf: ''}) do botão
 * "Voltar para Brasil").
 */
(() => {
  'use strict';
  const $ = (id) => document.getElementById(id);
  const corpo = document.body;
  const reduzir = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  // ---- Escala de cor do preço (V2.15): claro = mais barato, escuro = mais caro ----
  // Mesmo domínio dinâmico da V1 (menor e maior preço médio das UFs no recorte); só as cores
  // foram invertidas. Usada pelo mapa e pelo ranking; as cores das séries não mudam.
  const PRECO_BAIXO = '#cfeaff', PRECO_ALTO = '#1d4f94';
  if (window.ANP) {
    ANP.escala = (ufs) => {
      const ext = d3.extent(ufs.filter((u) => u.preco_medio != null), (u) => u.preco_medio);
      const dom = ext[0] == null ? [0, 1] : (ext[0] === ext[1] ? [ext[0] - 0.01, ext[1] + 0.01] : ext);
      return d3.scaleSequential(d3.interpolateHcl(PRECO_BAIXO, PRECO_ALTO)).domain(dom);
    };
  }

  // ---- Assistente retrátil ----
  const painel = $('assistente'), abrir = $('ia-abrir'), fechar = $('ia-fechar'), fab = $('ia-fab');
  const aberto = () => corpo.classList.contains('ia-aberta');
  const definirAberto = (v, focar) => {
    corpo.classList.toggle('ia-aberta', v);
    [abrir, fab].forEach((b) => b && b.setAttribute('aria-expanded', String(v)));
    if (abrir) abrir.textContent = v ? 'Fechar assistente' : 'Assistente de IA';
    if (!focar) return;
    if (v) {
      setTimeout(() => {
        const campo = $('ia-pergunta');
        if (campo && !campo.disabled) campo.focus({preventScroll: true}); else if (fechar) fechar.focus();
      }, 240);
    } else if (abrir) abrir.focus();
  };
  if (painel && abrir && fechar) {
    abrir.addEventListener('click', () => definirAberto(!aberto(), true));
    fechar.addEventListener('click', () => definirAberto(false, true));
    if (fab) fab.addEventListener('click', () => definirAberto(true, true));
    // Botões "Perguntar à IA" dos blocos (criados pelo assistente) também abrem o painel.
    document.addEventListener('click', (ev) => {
      if (ev.target instanceof Element && ev.target.closest('.anp .ia-btn')) definirAberto(true, true);
    });
    document.addEventListener('keydown', (ev) => {
      if (ev.key === 'Escape' && aberto() && painel.contains(document.activeElement)) definirAberto(false, true);
    });
    definirAberto(false, false);
  }

  // ---- Caixas de informação ("i") e "Sobre os dados": fecham ao clicar fora ou com Esc ----
  const abertas = () => document.querySelectorAll('details.info[open], details.anp-sobre[open]');
  document.addEventListener('click', (ev) => {
    abertas().forEach((d) => { if (!(ev.target instanceof Node) || !d.contains(ev.target)) d.open = false; });
  });
  document.addEventListener('keydown', (ev) => { if (ev.key === 'Escape') abertas().forEach((d) => { d.open = false; }); });

  // ---- Variação semestral: cor e seta conforme o sinal do valor exibido ----
  const marcarVariacao = () => {
    const el = document.querySelector('[data-draw="kpi_var"]');
    if (!el) return;
    const t = el.textContent.trim();
    el.classList.toggle('alta', /^\+\d/.test(t));
    el.classList.toggle('queda', /^[-−]\d/.test(t));
  };

  // ---- Mapa: aproxima e destaca a UF selecionada ----
  const caixa = document.querySelector('.map-box[data-draw="mapa"]');
  const zoomBox = $('mapa-zoom'), zoomUf = $('mapa-uf'), voltar = $('mapa-voltar');
  let anterior = null;
  const tf = (t) => `translate(${t.x},${t.y}) scale(${t.k})`;

  const atualizarRotulo = () => {
    if (!zoomBox) return;
    const p = dash.params();
    zoomBox.hidden = !p.uf;
    if (!p.uf || !zoomUf) return;
    const d = dash.data('ufs');
    const u = d.status === 'ok' ? (d.data || []).find((x) => x.uf_sigla === p.uf) : null;
    zoomUf.replaceChildren();
    zoomUf.append(u ? u.uf_nome : p.uf);
    const det = document.createElement('small');
    det.textContent = !u ? '' : (u.preco_medio == null ? ' · sem coleta no período' : ` · ${ANP.rs(u.preco_medio)} · ${u.posicao}º de ${u.ufs_com_dado}`);
    zoomUf.append(det);
  };

  const aplicarZoom = () => {
    const svgEl = caixa && caixa.querySelector(':scope > svg');
    if (!svgEl || svgEl.dataset.zoom) return;
    svgEl.dataset.zoom = '1';
    const p = dash.params();
    const svg = d3.select(svgEl);
    const camadas = svg.selectAll(':scope > g');
    const W = Number(svgEl.getAttribute('width')), H = Number(svgEl.getAttribute('height'));
    let alvo = {k: 1, x: 0, y: 0};
    if (p.uf) {
      const d = dash.data('ufs');
      const u = d.status === 'ok' ? (d.data || []).find((x) => x.uf_sigla === p.uf) : null;
      const cod = u ? String(u.uf_codigo_ibge) : null;
      const preenchimento = svg.select(':scope > g').selectAll('path');
      const sel = preenchimento.filter((f) => String(f.properties.codarea) === cod);
      if (cod && !sel.empty()) {
        const b = sel.node().getBBox();
        const k = Math.max(1, Math.min(12, 0.8 / Math.max(b.width / W, b.height / H)));
        alvo = {k, x: W / 2 - k * (b.x + b.width / 2), y: H / 2 - k * (b.y + b.height / 2)};
        preenchimento.attr('opacity', (f) => (String(f.properties.codarea) === cod ? 1 : 0.35));
      }
    }
    const mesmaTela = anterior && anterior.W === W && anterior.H === H;
    const mesmaUf = mesmaTela && anterior.uf === (p.uf || '');
    if (mesmaUf || reduzir || !mesmaTela) {
      camadas.attr('transform', tf(alvo));
    } else {
      const de = anterior.t;
      camadas.attr('transform', tf(de)).transition().duration(650).ease(d3.easeCubicInOut)
        .attrTween('transform', () => { const i = d3.interpolate(de, alvo); return (t) => tf(i(t)); });
      // Garante o enquadramento final mesmo se a animação não rodar (aba em segundo plano).
      setTimeout(() => { if (svgEl.isConnected) camadas.interrupt().attr('transform', tf(alvo)); }, 700);
    }
    anterior = {uf: p.uf || '', t: alvo, W, H};
  };

  if (caixa && 'MutationObserver' in window) {
    new MutationObserver(() => { aplicarZoom(); atualizarRotulo(); }).observe(caixa, {childList: true});
  }
  if (voltar) voltar.addEventListener('click', () => dash.setParams({uf: ''}));
  window.addEventListener('anp:atualizado', () => { marcarVariacao(); atualizarRotulo(); });
})();
