/*
 * Camada de compatibilidade da V2 (V2.14: também ajusta o tamanho dos desenhos à grade).
 * Oferece as mesmas funções que o tipo Data oferecia à V1 (dash.loader, dash.calc, dash.data,
 * dash.onData, dash.draw, dash.params, dash.setParams, dash.resetParams), para que os scripts
 * de cálculo e de desenho da V1 rodem sem alteração.
 * Só lê: busca os 7 arquivos aprovados por GET, sem nenhuma escrita. As linhas lidas são
 * congeladas (Object.freeze), então nenhum cálculo consegue alterá-las.
 */
(() => {
  'use strict';
  const PADRAO = Object.freeze({produto: 'Gasolina comum', ini: '2S2021', fim: '2S2026', uf: ''});
  const FONTES = {
    preco_sem_br: {url: 'data/preco_semestral_brasil.csv', json: false},
    preco_sem_uf: {url: 'data/preco_semestral_uf.csv', json: false},
    cob_br: {url: 'data/cobertura_mensal_brasil.csv', json: false},
    cob_uf: {url: 'data/cobertura_mensal_uf.csv', json: false},
    vol_sem_br: {url: 'data/volume_revenda_semestral_brasil.csv', json: false},
    vol_sem_uf: {url: 'data/volume_revenda_semestral_uf.csv', json: false},
    malha: {url: 'data/malha_uf_br_ibge.geojson', json: true}
  };

  let params = {...PADRAO};
  let sobrepor = null;
  const loaders = {};
  const calcs = new Map();
  const draws = new Map();
  const ouvintes = [];
  const fontes = {};
  const hashes = {};
  let valores = new Map();
  const tamanhos = new WeakMap();
  Object.keys(FONTES).forEach((id) => { fontes[id] = {status: 'loading', data: [], columns: [], refreshing: false, truncated: false}; });

  const congelar = (v) => {
    if (v && typeof v === 'object' && !Object.isFrozen(v)) {
      Object.values(v).forEach(congelar);
      Object.freeze(v);
    }
    return v;
  };

  const lerFonte = (id) => fontes[id] || {status: 'missing', data: [], columns: []};

  const calcularEm = () => {
    const mapa = new Map();
    const valorDe = (id) => (calcs.has(id) ? (mapa.get(id) || {status: 'loading', data: null}) : lerFonte(id));
    for (const [id, c] of calcs) {
      const entradas = c.inputs.map(valorDe);
      const ruim = entradas.find((d) => d.status !== 'ok');
      if (ruim) { mapa.set(id, {status: ruim.status === 'missing' ? 'error' : ruim.status, data: null}); continue; }
      try {
        mapa.set(id, {status: 'ok', data: congelar(c.fn(...entradas.map((d) => d.data)))});
      } catch (e) {
        console.error(`Cálculo ${id}:`, e);
        mapa.set(id, {status: 'error', data: null, message: String(e && e.message || e)});
      }
    }
    return mapa;
  };

  const dataDe = (id) => (calcs.has(id) ? (valores.get(id) || {status: 'loading', data: null}) : lerFonte(id));

  const desenhar = (nome) => {
    const fn = draws.get(nome);
    if (!fn) return;
    document.querySelectorAll(`[data-draw="${nome}"]`).forEach((el) => {
      try { fn(el); } catch (e) { console.error(`Desenho ${nome}:`, e); }
      tamanhos.set(el, {w: el.clientWidth, h: el.clientHeight});
    });
  };

  const atualizar = () => {
    valores = calcularEm();
    draws.forEach((_, nome) => desenhar(nome));
    ouvintes.forEach((f) => { try { f(); } catch (e) { console.error(e); } });
    window.dispatchEvent(new CustomEvent('anp:atualizado'));
    // Avisos e textos exibidos depois do desenho podem mudar o tamanho das caixas.
    setTimeout(conferirTamanhos, 30);
    setTimeout(conferirTamanhos, 400);
  };

  const CAIXAS = '.map-box[data-draw], .rank-box[data-draw], .chart[data-draw]';
  const conferirTamanhos = () => {
    const nomes = new Set();
    document.querySelectorAll(CAIXAS).forEach((el) => {
      const ant = tamanhos.get(el);
      if (ant && (Math.abs(el.clientWidth - ant.w) > 2 || Math.abs(el.clientHeight - ant.h) > 2)) nomes.add(el.getAttribute('data-draw'));
    });
    nomes.forEach((nome) => desenhar(nome));
  };

  let pendente = false;
  const agendar = () => {
    if (pendente) return;
    pendente = true;
    setTimeout(() => { pendente = false; atualizar(); }, 0);
  };

  const sha256 = async (buf) => {
    try {
      const d = await crypto.subtle.digest('SHA-256', buf);
      return [...new Uint8Array(d)].map((b) => b.toString(16).padStart(2, '0')).join('');
    } catch { return null; }
  };

  const carregar = (id) => {
    const f = FONTES[id];
    fetch(f.url, {method: 'GET', cache: 'no-store'})
      .then((r) => { if (!r.ok) throw new Error(`HTTP ${r.status}`); return r.arrayBuffer(); })
      .then(async (buf) => {
        hashes[id] = await sha256(buf);
        const texto = new TextDecoder('utf-8').decode(buf);
        if (f.json) {
          fontes[id] = {status: 'ok', data: congelar(JSON.parse(texto)), columns: [], refreshing: false, truncated: false};
        } else {
          const out = loaders[id] ? loaders[id]({answer: texto}) : {rows: texto, columns: []};
          fontes[id] = {status: 'ok', data: congelar(out.rows), columns: out.columns || [], refreshing: false, truncated: !!out.truncated};
        }
      })
      .catch((e) => {
        console.error(`Fonte ${id}:`, e);
        fontes[id] = {status: 'error', data: [], columns: [], message: String(e && e.message || e)};
      })
      .finally(agendar);
  };

  window.dash = {
    loader: (id, {fn}) => { loaders[id] = fn; },
    calc: (id, {inputs, fn}) => { calcs.set(id, {inputs, fn}); },
    data: (id) => dataDe(id),
    onData: (fn) => { ouvintes.push(fn); try { fn(); } catch (e) { console.error(e); } },
    draw: (nome, fn) => { if (fn) draws.set(nome, fn); desenhar(nome); },
    params: () => ({...(sobrepor || params)}),
    setParams: (o) => { params = {...params, ...o}; agendar(); },
    resetParams: () => { params = {...PADRAO}; agendar(); },
    refresh: () => {},
    colors: ['#4c9aff', '#b197fc', '#3ddc97', '#ffc247', '#ff7b72']
  };

  // Usado pelo assistente: roda os MESMOS cálculos da página com outros filtros,
  // sem mudar o que está na tela.
  window.ANP_V2 = {
    PADRAO,
    hashes,
    fontes: () => Object.fromEntries(Object.keys(FONTES).map((id) => [id, lerFonte(id)])),
    calcularCom: (p) => {
      sobrepor = {...PADRAO, ...p};
      try {
        const m = calcularEm();
        return Object.fromEntries([...m].map(([id, v]) => [id, v]));
      } finally { sobrepor = null; }
    }
  };

  // V2.14 (interface): os gráficos ocupam o espaço do card. A altura do desenho passa a vir da
  // caixa do gráfico, que tem altura definida pela grade (CSS); sem caixa definida, vale a altura
  // original da V1. Só muda o tamanho do desenho, nunca os dados ou os cálculos.
  window.ANP_LAYOUT = {
    altura: (el, padrao, reserva = 0) => {
      const h = el.clientHeight;
      return h >= 80 ? Math.max(110, Math.floor(h - reserva)) : padrao;
    },
    linha: (el, n, padrao) => {
      const h = el.clientHeight;
      if (h < 80 || !n) return padrao;
      return Math.max(13, Math.min(24, Math.floor((h - 6) / n)));
    }
  };

  // Redesenha um gráfico quando a caixa dele muda de tamanho (largura ou altura) em relação
  // ao último desenho, por exemplo ao abrir ou fechar o assistente ou ao redimensionar a janela.
  const observar = () => {
    if (!('ResizeObserver' in window)) return;
    const ro = new ResizeObserver(conferirTamanhos);
    document.querySelectorAll(CAIXAS).forEach((el) => ro.observe(el));
    window.addEventListener('resize', () => setTimeout(conferirTamanhos, 60));
  };
  // Só busca os arquivos depois que todos os scripts da página registraram seus leitores.
  const iniciar = () => { observar(); Object.keys(FONTES).forEach(carregar); };
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', iniciar); else iniciar();
})();
