/* Panorama del empleo | EDIL Datos */
{
const C = window.EDIL_EMPLEO;
const $ = s => document.querySelector(s);
const nf1 = new Intl.NumberFormat("es-AR", { minimumFractionDigits: 1, maximumFractionDigits: 1 });
const nf0 = new Intl.NumberFormat("es-AR", { maximumFractionDigits: 0 });
const pct = v => v == null || isNaN(v) ? "s/d" : nf1.format(v) + "%";
const sgn = (v, t = 0.04) => v > t ? "+" : v < -t ? "−" : "";
const pp = v => v == null || isNaN(v) ? "" : sgn(v) + nf1.format(Math.abs(v)) + " p.p.";
const hrs = v => v == null || isNaN(v) ? "s/d" : nf1.format(v) + " h";
const dhrs = v => sgn(v) + nf1.format(Math.abs(v)) + " h";
const per = p => p.slice(5) + "T " + p.slice(0, 4);
const ORD = ["primer", "segundo", "tercer", "cuarto"];
const perLong = p => `${ORD[+p.slice(5) - 1]} trimestre de ${p.slice(0, 4)}`;
const pkey = p => +p.slice(0, 4) * 4 + +p.slice(5) - 1;
const pfrom = k => `${Math.floor(k / 4)}T${(k % 4) + 1}`;
const ia = p => (+p.slice(0, 4) - 1) + p.slice(4);
const people = v => v == null ? "s/d" : v >= 1e6 ? nf1.format(v / 1e6) + " millones" : v >= 1e3 ? nf0.format(v / 1e3) + " mil" : nf0.format(v);
const pdif = v => sgn(v, 0) + people(Math.abs(v));
const kdif = v => isNarrow() ? sgn(v, 0) + nf0.format(Math.abs(v) / 1000) : pdif(v);
const esc = s => String(s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const isNarrow = () => window.innerWidth < 600;
const ic = n => n ? `<svg class="ic" aria-hidden="true"><use href="#i-${n}"/></svg>` : "";
const inkOn = c => { const x = d3.rgb(c); return (0.299 * x.r + 0.587 * x.g + 0.114 * x.b) > 150 ? "#2b1606" : "#ffffff"; };
const cssv = n => getComputedStyle(document.body).getPropertyValue(n).trim() || "#a3501e";
const FUENTE = `Fuente: ${C.informe.fuente}.`;

let GEO = null, AG = [];
let D = [], IDX = new Map(), PT = {}, PM = {}, PP = null, ILUS = false;
const K = (ind, v, cat, sub, p) => `${ind}|${v}|${cat}|${sub}|${p}`;
const get = (ind, v, cat, p, sub = "") => IDX.get(K(ind, v, cat, sub, p));
const tasaById = id => C.tasas.find(t => t.id === id);
const pobById = id => C.poblaciones.find(t => t.id === id);
const short = (dim, c) => dim?.cortos?.[c] || c;

/* ---------- tooltip ---------- */
const tip = $("#tip");
function showTip(html, x, y) {
  tip.innerHTML = html; tip.classList.add("on");
  const w = tip.offsetWidth, h = tip.offsetHeight;
  let L = x + 14, T = y - h - 12;
  if (L + w > innerWidth - 8) L = x - w - 14;
  if (T < 8) T = y + 18;
  tip.style.left = Math.max(8, L) + "px"; tip.style.top = T + "px";
}
const hideTip = () => tip.classList.remove("on");
function bindTip(el, html) {
  el.addEventListener("pointermove", e => showTip(html(), e.clientX, e.clientY));
  el.addEventListener("pointerleave", hideTip);
  el.addEventListener("focus", () => { const r = el.getBoundingClientRect(); showTip(html(), r.left + r.width / 2, r.top); });
  el.addEventListener("blur", hideTip);
}
const tipRow = (it, o) => {
  let h = `<div>${esc(it.label)}</div>`;
  h += `<div class="k"><i style="background:var(--now)"></i><b>${o.fmt(it.cur)}</b>&nbsp;${esc(per(o.pNow))}</div>`;
  if (it.prev != null) h += `<div class="k"><i style="background:var(--prev)"></i>${o.fmt(it.prev)}&nbsp;${esc(per(o.pPrev))}</div><div>Cambio: <b style="font-size:14px">${o.dfmt(it.cur - it.prev)}</b></div>`;
  if (it.extra) h += `<div style="opacity:.8">${esc(it.extra)}</div>`;
  return h;
};

/* ---------- filas: puntos actual (relleno) e interanual (aro) ---------- */
function rowsChart(el, items, o) {
  o = Object.assign({ fmt: pct, dfmt: pp, tick: t => nf0.format(t) + "%" }, o);
  const data = items.filter(d => !d.grp);
  const vals = data.flatMap(d => [d.cur, d.prev]).filter(v => v != null);
  const max = o.max || d3.nice(0, d3.max(vals.concat(o.ref ? [o.ref.v] : [])) * 1.04, 5)[1];
  const X = v => (v / max * 100).toFixed(2) + "%";
  const ticks = d3.ticks(0, max, isNarrow() ? 3 : 5);
  const grid = ticks.map(t => `<span class="grid" style="left:${X(t)}"></span>`).join("");
  const refl = o.ref ? `<span class="grid" style="left:${X(o.ref.v)};top:-8px;bottom:-8px;background:var(--ink);opacity:.5;width:1.5px"></span>` : "";
  let h = "";
  if (o.ref) h += `<div class="axis"><div></div><div class="ticks"><span class="reflab" style="left:${X(o.ref.v)}">${esc(o.ref.label)}</span></div><div></div></div>`;
  let i = -1;
  h += items.map(d => {
    if (d.grp) return `<div class="grp">${esc(d.grp)}</div>`;
    i++;
    const a = d.prev ?? d.cur, b = d.cur;
    const tr = `<span class="seg-l" style="left:${X(Math.min(a, b))};width:${(Math.abs(b - a) / max * 100).toFixed(2)}%"></span>` +
      (d.prev != null ? `<span class="dot p" style="left:${X(d.prev)}"></span>` : "") + `<span class="dot" style="left:${X(d.cur)}"></span>`;
    const sub = d.prev != null ? `<small>${o.dfmt(d.cur - d.prev)}</small>` : "";
    return `<div class="row${d.mute ? " mute" : ""}" tabindex="0" data-i="${i}" data-key="${esc(d.key ?? d.label)}"><div class="lab">${ic(d.icon)}${esc(d.label)}</div><div class="track">${grid}${refl}${tr}</div><div class="val">${o.fmt(d.cur)}${sub}</div></div>`;
  }).join("");
  h += `<div class="axis"><div></div><div class="ticks">${ticks.map(t => `<span style="left:${X(t)}">${o.tick(t)}</span>`).join("")}</div><div></div></div>`;
  el.innerHTML = h;
  el.querySelectorAll(".row").forEach(r => {
    const it = data[+r.dataset.i];
    r.setAttribute("aria-label", tipRow(it, o).replace(/<[^>]+>/g, " ").replace(/&nbsp;/g, " ").replace(/\s+/g, " ").trim());
    bindTip(r, () => tipRow(it, o));
  });
}

/* ---------- líneas trimestrales (con cortes donde no hay dato) ---------- */
function lineChart(el, series, o) {
  const W = el.clientWidth, H = el.clientHeight; if (!W) return;
  const narrow = W < 560;
  const labs = o.endLabels && !narrow;
  const m = { t: 18, r: labs ? 150 : 16, b: 30, l: 40 };
  const keys = d3.range(o.from, o.to + 1);
  const all = series.flatMap(s => s.values.filter(d => d.k >= o.from && d.k <= o.to).map(d => d.v));
  const [lo, hi] = d3.extent(all);
  const step = hi - lo > 30 ? 10 : 5;
  const y = d3.scaleLinear().domain([Math.max(0, Math.floor((lo - 1.5) / step) * step), Math.ceil((hi + 1.5) / step) * step]).range([H - m.b, m.t]);
  const x = d3.scaleLinear().domain([o.from, o.to]).range([m.l, W - m.r]);
  const svg = d3.create("svg").attr("viewBox", `0 0 ${W} ${H}`).attr("role", "img").attr("aria-label", o.aria || "Gráfico de líneas");
  const g = svg.append("g").attr("class", "gl");
  y.ticks(narrow ? 4 : 6).forEach(t => {
    g.append("line").attr("x1", m.l).attr("x2", W - m.r).attr("y1", y(t)).attr("y2", y(t));
    g.append("text").attr("x", m.l - 8).attr("y", y(t) + 4).attr("text-anchor", "end").text(nf0.format(t) + "%");
  });
  const span = o.to - o.from, pxPer = (W - m.l - m.r) / Math.max(1, span);
  if (span <= 12) {
    const every = Math.ceil(58 / pxPer);
    keys.filter(k => (o.to - k) % every === 0).forEach(k => g.append("text").attr("x", x(k)).attr("y", H - 8).attr("text-anchor", "middle").text(per(pfrom(k))));
  } else {
    const ys = [1, 2, 4, 5, 10].find(n => n * 4 * pxPer >= 40) || 10;
    keys.filter(k => k % 4 === 0 && Math.floor(k / 4) % ys === 0).forEach(k => g.append("text").attr("x", x(k)).attr("y", H - 8).attr("text-anchor", "middle").text(Math.floor(k / 4)));
  }
  const ends = [];
  for (const s of series) {
    const map = new Map(s.values.map(d => [d.k, d.v]));
    const pts = keys.map(k => ({ k, v: map.get(k) }));
    svg.append("path").attr("fill", "none").attr("stroke", s.color).attr("stroke-width", s.w || 2.25).attr("stroke-linejoin", "round").attr("stroke-linecap", "round")
      .attr("d", d3.line().defined(d => d.v != null).x(d => x(d.k)).y(d => y(d.v))(pts));
    // puntos sueltos (un trimestre aislado entre cortes)
    pts.forEach((d, i) => { if (d.v != null && pts[i - 1]?.v == null && pts[i + 1]?.v == null) svg.append("circle").attr("cx", x(d.k)).attr("cy", y(d.v)).attr("r", 2).attr("fill", s.color); });
    const last = [...pts].reverse().find(d => d.v != null);
    if (last) {
      svg.append("circle").attr("cx", x(last.k)).attr("cy", y(last.v)).attr("r", 4.5).attr("fill", s.color).attr("stroke", "var(--bg)").attr("stroke-width", 2);
      ends.push({ s, last, y: y(last.v) });
    }
  }
  if (labs) {
    ends.sort((a, b) => a.y - b.y);
    for (let i = 1; i < ends.length; i++) if (ends[i].y - ends[i - 1].y < 17) ends[i].y = ends[i - 1].y + 17;
    const over = ends.length ? ends[ends.length - 1].y - (H - m.b) : 0;
    if (over > 0) ends.forEach(e => e.y -= over);
    ends.forEach(e => svg.append("text").attr("x", x(e.last.k) + 10).attr("y", e.y + 4).attr("style", "fill:var(--ink);font-weight:700;font-size:13px").text(`${e.s.name} ${pct(e.last.v)}`));
  }
  const cross = svg.append("line").attr("stroke", "var(--ink2)").attr("y1", m.t).attr("y2", H - m.b).style("opacity", 0);
  const dots = series.map(s => svg.append("circle").attr("r", 5).attr("fill", s.color).attr("stroke", "var(--bg)").attr("stroke-width", 2).style("opacity", 0));
  const hit = svg.append("rect").attr("x", m.l).attr("y", m.t).attr("width", W - m.l - m.r).attr("height", H - m.t - m.b).attr("fill", "transparent").attr("tabindex", 0)
    .attr("aria-label", "Usá las flechas para recorrer los trimestres.");
  let cur = o.to;
  const show = (k, cx, cy) => {
    cur = k;
    const vals = series.map(s => s.values.find(d => d.k === k)?.v);
    cross.attr("x1", x(k)).attr("x2", x(k)).style("opacity", .6);
    dots.forEach((d, i) => vals[i] != null ? d.attr("cx", x(k)).attr("cy", y(vals[i])).style("opacity", 1) : d.style("opacity", 0));
    const r = el.getBoundingClientRect();
    showTip(`<div>${per(pfrom(k))}</div>` + (vals.every(v => v == null) ? "<div>Sin datos publicados</div>" : series.map((s, i) => `<div class="k"><i style="background:${s.color}"></i><b>${vals[i] == null ? "s/d" : pct(vals[i])}</b>&nbsp;${esc(s.name)}</div>`).join("")),
      cx ?? r.left + x(k) * r.width / W, cy ?? r.top + m.t);
  };
  hit.on("pointermove", e => { const [px] = d3.pointer(e); show(Math.max(o.from, Math.min(o.to, Math.round(x.invert(px)))), e.clientX, e.clientY); })
    .on("pointerleave blur", () => { cross.style("opacity", 0); dots.forEach(d => d.style("opacity", 0)); hideTip(); })
    .on("focus", () => show(cur))
    .on("keydown", e => { if (e.key === "ArrowLeft") { e.preventDefault(); show(Math.max(o.from, cur - 1)); } if (e.key === "ArrowRight") { e.preventDefault(); show(Math.min(o.to, cur + 1)); } });
  el.replaceChildren(svg.node());
}


/* ---------- dos paneles alineados en el tiempo (sin doble eje) ---------- */
function panelsChart(el, top, bottom, o) {
  const W = el.clientWidth, H = el.clientHeight; if (!W) return;
  const narrow = W < 560, labs = !narrow;
  const m = { t: 14, r: labs ? 150 : 14, b: 28, l: 40 }, gap = 34;
  const inner = H - m.t - m.b - gap, hTop = inner * 0.6, hBot = inner - hTop;
  const yTop0 = m.t, yBot0 = m.t + hTop + gap;
  const x = d3.scaleLinear().domain([o.from, o.to]).range([m.l, W - m.r]);
  const scale = (series, y0, h) => {
    const v = series.flatMap(s => s.values.filter(d => d.k >= o.from && d.k <= o.to).map(d => d.v));
    const [lo, hi] = d3.extent(v); const st = hi - lo > 12 ? 5 : 2;
    return d3.scaleLinear().domain([Math.max(0, Math.floor((lo - 1) / st) * st), Math.ceil((hi + 1) / st) * st]).range([y0 + h, y0]);
  };
  const yT = scale(top, yTop0, hTop), yB = scale(bottom, yBot0, hBot);
  const svg = d3.create("svg").attr("viewBox", `0 0 ${W} ${H}`).attr("role", "img").attr("aria-label", o.aria || "");
  const g = svg.append("g").attr("class", "gl");
  [[yT, narrow ? 3 : 4], [yB, 3]].forEach(([y, n]) => y.ticks(n).forEach(t => {
    g.append("line").attr("x1", m.l).attr("x2", W - m.r).attr("y1", y(t)).attr("y2", y(t));
    g.append("text").attr("x", m.l - 8).attr("y", y(t) + 4).attr("text-anchor", "end").text(nf0.format(t) + "%");
  }));
  [[o.topLabel, yTop0], [o.botLabel, yBot0]].forEach(([t, y]) => svg.append("text").attr("x", m.l).attr("y", y - 2).attr("style", "fill:var(--ink2);font-size:12px;font-weight:700").text(t));
  const pxPer = (W - m.l - m.r) / Math.max(1, o.to - o.from);
  const ys = [1, 2, 4, 5, 10].find(n => n * 4 * pxPer >= 40) || 10;
  d3.range(o.from, o.to + 1).filter(k => k % 4 === 0 && Math.floor(k / 4) % ys === 0).forEach(k => g.append("text").attr("x", x(k)).attr("y", H - 8).attr("text-anchor", "middle").text(Math.floor(k / 4)));
  const keys = d3.range(o.from, o.to + 1);
  const ends = [];
  const draw = (series, y) => series.forEach(s => {
    const map = new Map(s.values.map(d => [d.k, d.v]));
    const pts = keys.map(k => ({ k, v: map.get(k) }));
    svg.append("path").attr("fill", "none").attr("stroke", s.color).attr("stroke-width", 2.25).attr("stroke-linejoin", "round")
      .attr("d", d3.line().defined(d => d.v != null).x(d => x(d.k)).y(d => y(d.v))(pts));
    const last = [...pts].reverse().find(d => d.v != null);
    if (last) { svg.append("circle").attr("cx", x(last.k)).attr("cy", y(last.v)).attr("r", 4.5).attr("fill", s.color).attr("stroke", "var(--bg)").attr("stroke-width", 2); ends.push({ s, last, y: y(last.v) }); }
  });
  draw(top, yT); draw(bottom, yB);
  if (labs) {
    ends.sort((a, b) => a.y - b.y);
    for (let i = 1; i < ends.length; i++) if (ends[i].y - ends[i - 1].y < 17) ends[i].y = ends[i - 1].y + 17;
    ends.forEach(e => svg.append("text").attr("x", x(e.last.k) + 10).attr("y", e.y + 4).attr("style", "fill:var(--ink);font-weight:700;font-size:13px").text(`${e.s.name} ${pct(e.last.v)}`));
  }
  const all = [...top.map(s => ({ s, y: yT })), ...bottom.map(s => ({ s, y: yB }))];
  const cross = svg.append("line").attr("stroke", "var(--ink2)").attr("y1", m.t).attr("y2", H - m.b).style("opacity", 0);
  const dots = all.map(a => svg.append("circle").attr("r", 5).attr("fill", a.s.color).attr("stroke", "var(--bg)").attr("stroke-width", 2).style("opacity", 0));
  const hit = svg.append("rect").attr("x", m.l).attr("y", m.t).attr("width", W - m.l - m.r).attr("height", H - m.t - m.b).attr("fill", "transparent").attr("tabindex", 0)
    .attr("aria-label", "Usá las flechas para recorrer los trimestres.");
  let cur = o.to;
  const show = (k, cx, cy) => {
    cur = k;
    const vals = all.map(a => a.s.values.find(d => d.k === k)?.v);
    cross.attr("x1", x(k)).attr("x2", x(k)).style("opacity", .6);
    dots.forEach((d, i) => vals[i] != null ? d.attr("cx", x(k)).attr("cy", all[i].y(vals[i])).style("opacity", 1) : d.style("opacity", 0));
    const r = el.getBoundingClientRect();
    showTip(`<div>${per(pfrom(k))}</div>` + (vals.every(v => v == null) ? "<div>Sin datos publicados</div>" : all.map((a, i) => `<div class="k"><i style="background:${a.s.color}"></i><b>${vals[i] == null ? "s/d" : pct(vals[i])}</b>&nbsp;${esc(a.s.name)}</div>`).join("")),
      cx ?? r.left + x(k) * r.width / W, cy ?? r.top + m.t);
  };
  hit.on("pointermove", e => { const [px] = d3.pointer(e); show(Math.max(o.from, Math.min(o.to, Math.round(x.invert(px)))), e.clientX, e.clientY); })
    .on("pointerleave blur", () => { cross.style("opacity", 0); dots.forEach(d => d.style("opacity", 0)); hideTip(); })
    .on("focus", () => show(cur))
    .on("keydown", e => { if (e.key === "ArrowLeft") { e.preventDefault(); show(Math.max(o.from, cur - 1)); } if (e.key === "ArrowRight") { e.preventDefault(); show(Math.min(o.to, cur + 1)); } });
  el.replaceChildren(svg.node());
}

/* ---------- barras que suman 100% + lista (composición y horas) ---------- */
function stackBars(elStack, elList, its, o) {
  // its: {l, col, v0, v1, n1, g?, kids?}; o: {dim, p0, p1, many, onToggle, open}
  const bar = (p, key) => `<div class="cs-row"><span class="cs-lab">${esc(o.rowLab ? o.rowLab(p) : per(p))}</span><div class="cs-bar" role="img" aria-label="${esc(`${o.dim}, ${per(p)}: ` + its.filter(d => d[key] != null).map(d => `${d.l} ${pct(d[key])}`).join(", "))}">` +
    its.map((d, i) => d[key] != null && d[key] > 0 ? `<span data-i="${i}" data-k="${key}" style="flex:${d[key]} 1 0;background:${d.col};color:${inkOn(d.col)}">${d[key] >= 7 ? nf0.format(d[key]) + "%" : ""}</span>` : "").join("") + `</div></div>`;
  elStack.innerHTML = `<div class="cs-axis"><span></span><div>${[0, 25, 50, 75, 100].map(t => `<i style="left:${t}%"><b>${t}%</b></i>`).join("")}</div></div>` +
    (its.some(d => d.v0 != null) ? bar(o.p0, "v0") : "") + bar(o.p1, "v1");
  elStack.querySelectorAll(".cs-bar span").forEach(sp => {
    const d = its[+sp.dataset.i], k = sp.dataset.k;
    bindTip(sp, () => `<div>${esc(d.l)}</div><div><b>${pct(d[k])}</b> ${esc(o.de || "de las personas ocupadas")}</div><div style="opacity:.8">${esc(per(k === "v1" ? o.p1 : o.p0))}</div>`);
    sp.addEventListener("pointerenter", () => elList.querySelector(`tr[data-i="${sp.dataset.i}"]`)?.classList.add("hl"));
    sp.addEventListener("pointerleave", () => elList.querySelectorAll("tr.hl").forEach(r => r.classList.remove("hl")));
  });
  const row = (d, i, cls = "", attrs = "") => `<tr class="${cls}" ${attrs}${i != null ? ` data-i="${i}"` : ""}><td data-l="${esc(o.dim)}">${d.col ? `<i class="chip" style="background:${d.col}"></i>` : ""}${d.kids ? `<button class="exp" type="button" aria-expanded="${!!o.open?.has(d.l)}" data-g="${esc(d.l)}">${esc(d.l)}<span aria-hidden="true">${o.open?.has(d.l) ? "−" : "+"}</span></button>` : esc(d.l)}</td><td class="n">${d.v0 == null ? "s/d" : pct(d.v0)}</td><td class="n"><b>${pct(d.v1)}</b></td><td class="n">${d.v0 == null ? "" : pp(d.v1 - d.v0)}</td><td class="n">${d.n1 == null ? "" : nf0.format(d.n1)}</td></tr>`;
  elList.innerHTML = `<table class="ctab"><thead><tr><th>${esc(o.dim)}</th><th class="n">${esc(per(o.p0))}</th><th class="n">${esc(per(o.p1))}</th><th class="n">Cambio</th><th class="n">Personas ocupadas</th></tr></thead><tbody>` +
    its.map((d, i) => row(d, i) + (d.kids && o.open?.has(d.l) ? d.kids.map(k => row({ ...k, col: null }, null, "kid")).join("") : "")).join("") +
    `<tr class="tot"><td>Total</td><td class="n">100%</td><td class="n"><b>100%</b></td><td class="n"></td><td class="n">${nf0.format(d3.sum(its, d => d.n1 || 0))}</td></tr></tbody></table>`;
  elList.querySelectorAll("button.exp").forEach(b => b.addEventListener("click", () => o.onToggle(b.dataset.g)));
}

/* ---------- cascada ---------- */
function waterfall(el, lab, steps, fmt, tipf) {
  const lo = Math.min(0, ...steps.map(d => Math.min(d.a, d.b))), hi = Math.max(0, ...steps.map(d => Math.max(d.a, d.b)));
  const pad = (hi - lo) * 0.16 || 1;
  const L = lo < 0 ? lo - pad : lo, Hh = hi + pad;
  const Y = v => ((v - L) / (Hh - L) * 100).toFixed(2) + "%";
  el.style.setProperty("--n", steps.length); lab.style.setProperty("--n", steps.length);
  el.innerHTML = steps.map((d, i) => {
    const lv = Math.min(d.a, d.b), hv = Math.max(d.a, d.b);
    const link = i < steps.length - 1 ? `<span class="lk" style="bottom:${Y(d.b)};left:88%;width:calc(24% + 14px)"></span>` : "";
    const zero = i === 0 ? `<span class="lk" style="bottom:${Y(0)};left:0;right:0;border-top-style:solid;opacity:.35"></span>` : "";
    const above = d.v >= 0 || d.tot && d.v >= 0;
    const vpos = above ? `bottom:calc(${Y(hv)} + 6px)` : `bottom:calc(${Y(lv)} - 24px)`;
    return `<div class="col" tabindex="0" data-i="${i}">${zero}<span class="b${d.tot ? " tot" : d.v < 0 ? " neg" : ""}" style="bottom:${Y(lv)};height:max(3px,${((hv - lv) / (Hh - L) * 100).toFixed(2)}%)"></span>` +
      `<span class="v" style="${vpos}">${fmt(d)}</span>${link}</div>`;
  }).join("");
  lab.innerHTML = steps.map(d => `<div>${ic(d.i)}${esc(d.l)}</div>`).join("");
  el.querySelectorAll(".col").forEach(c => { const d = steps[+c.dataset.i]; c.setAttribute("aria-label", `${d.l}: ${fmt(d)}`); bindTip(c, () => tipf(d)); });
}

/* ---------- utilidades ---------- */
function toast(id, msg) { const t = $(id); t.textContent = msg; clearTimeout(t._t); t._t = setTimeout(() => t.textContent = "", 4000); }
/* Descargas: en GitHub Pages usan un enlace común; dentro del visor de Claude, su función de descargas. */
let DL = null;
try { window.claude?.use?.("downloads").then(d => { DL = d; }).catch(() => {}); } catch (e) {}
async function saveBlob(name, blob, tid) {
  if (DL) {
    try { await DL.save({ filename: name, data: blob }); }
    catch (e) { if (e?.code !== "declined" && tid) toast(tid, "No se pudo descargar el archivo en esta vista."); }
    return;
  }
  const a = document.createElement("a");
  a.href = URL.createObjectURL(blob); a.download = name;
  document.body.append(a); a.click(); a.remove();
  setTimeout(() => URL.revokeObjectURL(a.href), 4000);
}
const download = (name, tid, text) => saveBlob(name, new Blob(["\ufeff" + text], { type: "text/csv;charset=utf-8" }), tid);
const toCSV = (cols, rows) => [cols.join(";"), ...rows.map(r => r.map(v => typeof v === "number" ? String(Math.round(v * 10000) / 10000).replace(".", ",") : `"${String(v ?? "").replace(/"/g, '""')}"`).join(";"))].join("\n");
async function savePng(node, name, tid) {
  try {
    const url = await htmlToImage.toPng(node, { pixelRatio: 2, backgroundColor: getComputedStyle(document.body).backgroundColor });
    await saveBlob(name, await (await fetch(url)).blob(), tid);
  } catch (e) { toast(tid, "No se pudo generar la imagen en este navegador."); }
}
async function copyLink(hash, tid) {
  const url = location.href.split("#")[0] + "#" + hash;
  try { await navigator.clipboard.writeText(url); toast(tid, "Enlace copiado."); } catch (e) { toast(tid, url); }
}
function segmented(el, opts, value, onChange) {
  el.innerHTML = opts.map(o => `<button type="button" data-v="${esc(o.v)}" aria-pressed="${o.v === value}" ${o.off ? "disabled" : ""}>${esc(o.l)}</button>`).join("");
  el.querySelectorAll("button").forEach(b => b.addEventListener("click", () => onChange(b.dataset.v)));
}
function table(el, cols, rows, numCols) {
  el.innerHTML = `<table class="stack"><thead><tr>${cols.map((c, i) => `<th${numCols.includes(i) ? ' class="n"' : ""}>${esc(c)}</th>`).join("")}</tr></thead><tbody>` +
    rows.map(r => `<tr>${r.map((v, i) => `<td${numCols.includes(i) ? ' class="n"' : ""} data-l="${esc(cols[i])}">${esc(v)}</td>`).join("")}</tr>`).join("") + "</tbody></table>";
}
const on = (id, fn) => { const e = $(id); if (e) e.onclick = fn; };

/* serie trimestral de una tasa */
const PERIODS = () => [...new Set(D.map(r => r.periodo))].sort();
function serie(tasa, pob, sexo) {
  return D.filter(r => r.indicador === tasa && r.variable === pob && r.categoria === sexo && r.subgrupo === "")
    .map(r => ({ k: pkey(r.periodo), v: r.valor })).sort((a, b) => a.k - b.k);
}

/* ============================ INICIO ============================ */
const draws = {};
function renderInicio() {
  const p = PT.actual, p0 = PT.anterior;
  const t = id => get(id, "total", "Total", p), t0 = id => get(id, "total", "Total", p0);
  $("#h-kick").textContent = `${C.informe.titulo}, ${perLong(p)}`;
  $("#t-inicio").textContent = `En el ${perLong(p)}, la desocupación fue de ${pct(t("desocupacion"))}`;

  // el logo hecho con datos (población de la portada, por defecto 15 años y más)
  const q = PP, P = pobById(C.portada), pl = P.corto.toLowerCase();
  const act = get("actividad", C.portada, "Total", q), emp = get("empleo", C.portada, "Total", q), sub = get("subocupacion", C.portada, "Total", q);
  const pob = get("poblacion", C.portada, "Total", q);
  const subPob = sub != null ? sub * act / 100 : null;
  $("#ld-pob-l").textContent = P.nombre;
  $("#ld-pob-v").textContent = pob ? people(pob).replace(" millones", " M") : "100%";
  $("#ld-act-v").textContent = pct(act);
  $("#ld-ocu-v").textContent = pct(emp);
  $("#ld-act").style.setProperty("--w", act + "%");
  $("#ld-ocu").style.setProperty("--w", emp + "%");
  $("#ld-sub").style.setProperty("--s", subPob != null ? (subPob / emp * 100).toFixed(2) + "%" : "0%");
  const nE = Math.round(emp), nD = Math.round(act - emp);
  $("#ld-cap").innerHTML = `${esc(P.nombre)}, ${esc(per(q))}. <i class="des"></i>La distancia entre la barra de activas y la de ocupadas son las personas desocupadas (${pct(act - emp)} de la población). <i class="sub"></i>La parte rayada son las ocupadas que quieren y pueden trabajar más horas (${pct(subPob)}).`;
  $("#ldata").setAttribute("aria-label", `De cada 100 personas de ${pl}, ${Math.round(act)} son activas y ${nE} están ocupadas.`);
  $("#h-lede").innerHTML = `De cada 100 personas de ${esc(pl)}, <b>${nE}</b> tenían trabajo y <b>${nD}</b> lo buscaban sin conseguirlo.`;
  requestAnimationFrame(() => requestAnimationFrame(() => $("#ldata").classList.add("on")));

  // tasas principales (definición INDEC)
  const icons = { actividad: "personas", empleo: "asal", desocupacion: "personas", subocupacion: "nav_horas" };
  $("#kpis").innerHTML = C.tasas.map(x => {
    const a = t(x.id), b = t0(x.id);
    return `<div class="stat"><div class="l">${ic(icons[x.id])}${esc(x.largo)}</div><div class="v">${pct(a)}</div><div class="d">${b != null ? `<b>${pp(a - b)}</b> en un año` : "&nbsp;"}</div></div>`;
  }).join("");
  $("#kpi-note").textContent = `Población total de los 31 aglomerados urbanos, ${perLong(p)}, y cambio respecto del ${per(p0)}. Actividad y empleo, sobre la población; desocupación y subocupación, sobre la población activa. ${FUENTE}`;

  // actividad y empleo arriba, desocupación abajo (dos paneles, sin doble eje)
  const top = [
    { name: "Actividad", color: cssv("--e3"), values: serie("actividad", "total", "Total") },
    { name: "Empleo", color: cssv("--e2"), values: serie("empleo", "total", "Total") }
  ];
  const bot = [{ name: "Desocupación", color: cssv("--e1"), values: serie("desocupacion", "total", "Total") }];
  $("#lg-home").innerHTML = [...top, ...bot].map(s => `<span><i class="ln" style="background:${s.color}"></i>${esc(s.name)}</span>`).join("");
  const ks = [...top, ...bot].flatMap(s => s.values.map(d => d.k));
  draws.home = () => panelsChart($("#f-home"), top, bot, { from: d3.min(ks), to: d3.max(ks), topLabel: "% de la población total", botLabel: "% de la población activa", aria: "Tasas de actividad, empleo y desocupación desde 2003" });
  draws.home();

  // cascada resumida
  const V = varData();
  if (!V) { $("#wfh-sub").textContent = "Todavía no hay datos para esta comparación."; $("#f-wfh").innerHTML = ""; $("#f-wfhl").innerHTML = ""; return; }
  $("#wfh-t").textContent = `${V.dT >= 0 ? "Hay" : "Hay"} ${people(Math.abs(V.dT))} personas ocupadas ${V.dT >= 0 ? "más" : "menos"} que hace un año`;
  $("#wfh-sub").textContent = `Variación entre el ${per(PM.anterior)} y el ${per(PM.actual)}, por categoría ocupacional y formalidad${isNarrow() ? ", en miles de personas" : ""}.`;
  waterfall($("#f-wfh"), $("#f-wfhl"), V.steps.map(d => ({ ...d, l: (isNarrow() ? MINI : CORTO)[d.l] || d.l })), d => kdif(d.v), d => `<div>${esc(d.l)}</div><div><b>${pdif(d.v)}</b> personas</div>`);
}

/* ============================ TASAS ============================ */
const S = { tasa: "desocupacion", pob: "total", cmp: "no", from: null, to: null };
function tasaSeries() {
  const cols = ["--e1", "--e2", "--e3", "--e4", "--e5"].map(cssv);
  if (S.cmp === "sexo") return [["Total", "Total"], ["Mujeres", "Mujeres"], ["Hombres", "Hombres"]].map(([c, n], i) => ({ name: n, color: cols[i], values: serie(S.tasa, S.pob, c) }));
  if (S.cmp === "pob") return C.poblaciones.map((p, i) => ({ name: p.corto, color: cols[i], values: serie(S.tasa, p.id, "Total") }));
  return [{ name: pobById(S.pob).corto, color: cols[0], values: serie(S.tasa, S.pob, "Total"), w: 2.5 }];
}
function renderTasas() {
  const T = tasaById(S.tasa), P = pobById(S.pob);
  segmented($("#s-tasa"), C.tasas.map(t => ({ v: t.id, l: t.nombre })), S.tasa, v => { S.tasa = v; renderTasas(); });
  segmented($("#s-cmp"), [{ v: "no", l: "No" }, { v: "sexo", l: "Por sexo" }, { v: "pob", l: "Entre poblaciones" }], S.cmp, v => { S.cmp = v; renderTasas(); });
  const sel = $("#s-pob");
  if (!sel.options.length) { sel.innerHTML = C.poblaciones.map(p => `<option value="${p.id}">${esc(p.nombre)}</option>`).join(""); sel.onchange = () => { S.pob = sel.value; renderTasas(); }; }
  sel.value = S.pob; sel.disabled = S.cmp === "pob";

  const series = tasaSeries();
  const ks = series.flatMap(s => s.values.map(d => d.k));
  const kmin = d3.min(ks), kmax = d3.max(ks);
  const yrs = d3.range(Math.floor(kmin / 4), Math.floor(kmax / 4) + 1);
  if (S.from == null) { S.from = yrs[0]; S.to = yrs[yrs.length - 1]; }
  const fill = (el, val, cb) => { el.innerHTML = yrs.map(y => `<option${y === val ? " selected" : ""}>${y}</option>`).join(""); el.onchange = () => cb(+el.value); };
  fill($("#s-from"), S.from, v => { S.from = Math.min(v, S.to); renderTasas(); });
  fill($("#s-to"), S.to, v => { S.to = Math.max(v, S.from); renderTasas(); });
  const from = Math.max(kmin, S.from * 4), to = Math.min(kmax, S.to * 4 + 3);

  $("#s-title").textContent = `${T.largo}${S.cmp === "pob" ? ", por población" : `, ${P.nombre.charAt(0).toLowerCase() + P.nombre.slice(1)}`}${S.cmp === "sexo" ? ", por sexo" : ""}`;
  $("#s-legend").innerHTML = series.length > 1 ? series.map(s => `<span><i class="ln" style="background:${s.color}"></i>${esc(s.name)}</span>`).join("") : "";
  draws.tasas = () => lineChart($("#s-chart"), series, { from, to, endLabels: true, aria: $("#s-title").textContent });
  draws.tasas();

  // texto
  const main = series[0].values, last = main[main.length - 1];
  const prev = main.find(d => d.k === last.k - 4);
  let txt = `En el ${per(pfrom(last.k))}, la ${T.largo.toLowerCase()} de ${S.cmp === "pob" ? "la población total" : P.frase} fue de ${pct(last.v)}`;
  txt += prev ? `, ${Math.abs(last.v - prev.v) < 0.05 ? "igual que" : `${nf1.format(Math.abs(last.v - prev.v))} puntos ${last.v > prev.v ? "más" : "menos"} que`} un año antes.` : ".";
  if (S.cmp === "sexo") {
    const w = series[1].values.at(-1), mn = series[2].values.at(-1);
    if (w && mn) txt += ` Entre las mujeres fue ${pct(w.v)} y entre los hombres, ${pct(mn.v)}.`;
  }
  $("#s-insight").textContent = txt;
  $("#s-note").textContent = `${T.largo}: ${T.def}. Los cortes son trimestres sin datos publicados por el INDEC. ${FUENTE}`;

  const keys = d3.range(from, to + 1).filter(k => series.some(s => s.values.some(d => d.k === k)));
  const cols = ["Trimestre", ...series.map(s => s.name)];
  const rows = keys.map(k => [per(pfrom(k)), ...series.map(s => s.values.find(d => d.k === k)?.v ?? null)]);
  table($("#s-table"), cols, rows.slice().reverse().map(r => [r[0], ...r.slice(1).map(v => v == null ? "s/d" : pct(v))]), cols.map((_, i) => i).slice(1));
  on("#s-csv", () => download(`tasa_${S.tasa}_${S.cmp === "pob" ? "poblaciones" : S.pob}.csv`, "#s-toast", toCSV(cols, rows)));
  on("#s-png", () => savePng($("#s-capture"), `tasa_${S.tasa}.png`, "#s-toast"));
  on("#s-link", () => copyLink(`tasas-${S.tasa}-${S.pob}-${S.cmp}`, "#s-toast"));
}

/* ============================ HORAS ============================ */
const H = { sexo: "" };
function renderHoras() {
  segmented($("#h-sexo"), [{ v: "", l: "Total" }, { v: "Mujeres", l: "Mujeres" }, { v: "Hombres", l: "Hombres" }], H.sexo, v => { H.sexo = v; renderHoras(); });
  const st = (h, lab) => {
    const m = get("horas_promedio", "horas", h, PM.actual, H.sexo), m0 = get("horas_promedio", "horas", h, PM.anterior, H.sexo), md = get("horas_mediana", "horas", h, PM.actual, H.sexo);
    return `<div class="stat"><div class="l">${ic("nav_horas")}${esc(lab)}</div><div class="v">${hrs(m)}</div><div class="d">promedio; mediana <b>${hrs(md)}</b>${m0 != null ? `. <b>${dhrs(m - m0)}</b> en un año` : ""}</div></div>`;
  };
  $("#h-stats").innerHTML = st("Total de las ocupaciones", "Todas las ocupaciones") + st("Ocupación principal", "Ocupación principal") + st("Ocupación secundaria", "Ocupación secundaria (quienes la tienen)");
  $("#h-snote").textContent = `Horas semanales${H.sexo ? `, ${H.sexo.toLowerCase()}` : ""}, ${perLong(PM.actual)}. La mediana deja a la mitad de las personas por debajo. ${FUENTE}`;

  const ramp = d3.quantize(d3.interpolateRgb("#f2c9a4", "#6e2f0d"), C.horas_tramos.length);
  const its = C.horas_tramos.map((c, i) => ({ l: c, col: ramp[i], v0: get("composicion_ocupados", "horas_tramo", c, PM.anterior, H.sexo), v1: get("composicion_ocupados", "horas_tramo", c, PM.actual, H.sexo),
    n1: get("ocupados", "horas_tramo", c, PM.actual, H.sexo) })).filter(d => d.v1 != null);
  stackBars($("#h-stack"), $("#h-list"), its, { dim: "Horas por semana", p0: PM.anterior, p1: PM.actual });
  const menos35 = d3.sum(its.slice(0, 2), d => d.v1), mas45 = its[3]?.v1;
  $("#h-insight").textContent = `De cada 100 personas ocupadas${H.sexo ? ` (${H.sexo.toLowerCase()})` : ""}, ${Math.round(menos35)} trabajan menos de 35 horas por semana y ${Math.round(mas45)}, más de 45.`;
  $("#h-note").textContent = `Horas trabajadas en la semana de referencia en el total de las ocupaciones; ocupados de 15 años y más que trabajaron al menos una hora. Cada barra suma 100%. ${FUENTE}`;
  const cols = ["Tramo de horas", `${per(PM.anterior)} (%)`, `${per(PM.actual)} (%)`, "Cambio (p.p.)", "Personas ocupadas"];
  on("#h-csv", () => download(`horas_tramos${H.sexo ? "_" + H.sexo.toLowerCase() : ""}.csv`, "#h-toast", toCSV(cols, its.map(d => [d.l, d.v0 ?? "", d.v1, d.v0 != null ? d.v1 - d.v0 : "", d.n1 ?? ""]))));
  on("#h-png", () => savePng($("#h-capture"), "horas_tramos.png", "#h-toast"));

  $("#p-stats").innerHTML = [["Total", "personas"], ["Mujeres", "mujer"], ["Hombres", "hombre"]].map(([c, i]) => {
    const a = get("pluriempleo", "pluriempleo", c, PM.actual), b = get("pluriempleo", "pluriempleo", c, PM.anterior);
    return `<div class="stat"><div class="l">${ic(i)}${c === "Total" ? "Total de ocupados" : c}</div><div class="v">${pct(a)}</div><div class="d">${b != null ? `<b>${pp(a - b)}</b> en un año` : "&nbsp;"}</div></div>`;
  }).join("");
  $("#p-note").textContent = `${perLong(PM.actual)[0].toUpperCase() + perLong(PM.actual).slice(1)}, ocupados de 15 años y más. ${FUENTE}`;
}

/* ============================ EMPLEO POR GRUPO ============================ */
const Q = { dim: "genero", ord: "nat" };
function renderGrupos() {
  const dim = C.grupos.find(d => d.id === Q.dim);
  const sel = $("#q-dim");
  if (!sel.options.length) { sel.innerHTML = C.grupos.map(d => `<option value="${d.id}">${esc(d.nombre)}</option>`).join(""); sel.onchange = () => { Q.dim = sel.value; renderGrupos(); }; }
  sel.value = Q.dim;
  segmented($("#q-ord"), [{ v: "nat", l: "Natural" }, { v: "val", l: "De mayor a menor" }], Q.ord, v => { Q.ord = v; renderGrupos(); });

  const cats = dim.orden || [...new Set(D.filter(r => r.variable === dim.id && r.indicador === "tasa_empleo").map(r => r.categoria))].sort((a, b) => a.localeCompare(b, "es"));
  const its = cats.map(c => ({ key: c, label: short(dim, c), icon: dim.iconos?.[c], cur: get("tasa_empleo", dim.id, c, PM.actual), prev: get("tasa_empleo", dim.id, c, PM.anterior),
    extra: get("ocupados", dim.id, c, PM.actual) ? `${people(get("ocupados", dim.id, c, PM.actual))} personas ocupadas` : "" })).filter(d => d.cur != null);
  if (Q.ord === "val") its.sort((a, b) => b.cur - a.cur);
  const tot = get("empleo", "15ymas", "Total", PM.actual);
  const withMap = ["aglomerado", "region"].includes(dim.id) && GEO;
  $("#q-mapcol").hidden = !withMap; $("#q-body").classList.toggle("withmap", !!withMap);
  const rowsOpts = { pNow: PM.actual, pPrev: PM.anterior, ref: tot != null ? { v: tot, label: "Total" } : null };
  rowsChart($("#q-chart"), its, rowsOpts);
  if (withMap) { draws.map = () => drawMap(dim, its); draws.map(); bindRowsToMap(); } else draws.map = null;

  if (its.length) {
    const hi = d3.greatest(its, d => d.cur), lo = d3.least(its, d => d.cur);
    $("#q-insight").textContent = `La tasa de empleo va de ${pct(lo.cur)} (${lo.label}) a ${pct(hi.cur)} (${hi.label}).`;
  }
  $("#q-note").textContent = `Personas ocupadas sobre la población de 15 años y más de cada grupo. La línea marca la tasa de empleo de toda la población de 15 años y más. ${perLong(PM.actual)[0].toUpperCase() + perLong(PM.actual).slice(1)} y ${per(PM.anterior)}. ${FUENTE}`;
  const cols = [dim.nombre, `${per(PM.anterior)} (%)`, `${per(PM.actual)} (%)`, "Cambio (p.p.)", "Personas ocupadas"];
  const rows = its.map(d => [d.label, d.prev ?? "", d.cur, d.prev != null ? d.cur - d.prev : "", get("ocupados", dim.id, d.key, PM.actual) ?? ""]);
  table($("#q-table"), cols, rows.map(r => [r[0], r[1] === "" ? "s/d" : pct(r[1]), pct(r[2]), r[3] === "" ? "" : pp(r[3]), r[4] === "" ? "" : nf0.format(r[4])]), [1, 2, 3, 4]);
  on("#q-csv", () => download(`tasa_empleo_${dim.id}.csv`, "#q-toast", toCSV(cols, rows)));
  on("#q-png", () => savePng($("#q-capture"), `tasa_empleo_${dim.id}.png`, "#q-toast"));
  on("#q-link", () => copyLink(`grupos-${dim.id}`, "#q-toast"));
  renderHeat();
}


/* mapa de aglomerados (círculos: color = tasa de empleo, tamaño = ocupados) */
let MAPSEL = null;
const seqE = (v, lo, hi) => d3.interpolateRgb("#f6dcc4", "#6e2f0d")(Math.max(0, Math.min(1, (v - lo) / Math.max(1, hi - lo))));
function drawMap(dim, its) {
  const el = $("#q-map"), W = el.clientWidth, H = el.clientHeight; if (!W) return;
  const proj = d3.geoMercator().fitExtent([[8, 8], [W - 8, H - 8]], GEO), path = d3.geoPath(proj);
  const byReg = new Map(C.grupos.find(d => d.id === "region") ? (C.grupos.find(d => d.id === "region").orden.map(r => [r, get("tasa_empleo", "region", r, PM.actual)])) : []);
  const nodes = AG.map(a => {
    const isAg = dim.id === "aglomerado";
    const v = isAg ? get("tasa_empleo", "aglomerado", a.aglomerado, PM.actual) : byReg.get(a.region);
    const ocu = get("ocupados", "aglomerado", a.aglomerado, PM.actual) || 1;
    return { key: isAg ? a.aglomerado : a.region, name: a.aglomerado, region: a.region, v, ocu, lon: +a.lon, lat: +a.lat };
  }).filter(d => d.v != null);
  const vals = nodes.map(d => d.v), lo = Math.floor(d3.min(vals)), hi = Math.ceil(d3.max(vals));
  const rs = d3.scaleSqrt().domain([0, d3.max(nodes, d => d.ocu)]).range([0, Math.min(20, W / 22)]);
  nodes.forEach(d => { const [x, y] = proj([d.lon, d.lat]); Object.assign(d, { x, y, x0: x, y0: y, r: Math.max(4, rs(d.ocu)) }); });
  const sim = d3.forceSimulation(nodes).force("x", d3.forceX(d => d.x0).strength(.9)).force("y", d3.forceY(d => d.y0).strength(.9)).force("c", d3.forceCollide(d => d.r + 1).strength(.7)).stop();
  for (let i = 0; i < 220; i++) sim.tick();
  const svg = d3.create("svg").attr("viewBox", `0 0 ${W} ${H}`);
  svg.append("path").attr("class", "land").attr("d", path(GEO));
  const [mx, my] = proj([-59.5, -51.7]);
  svg.append("text").attr("x", mx).attr("y", my + 20).attr("text-anchor", "middle").attr("style", "font-size:11px;fill:var(--ink2)").text("Islas Malvinas");
  [...nodes].sort((a, b) => b.r - a.r).forEach(d => {
    const c = svg.append("circle").attr("cx", d.x).attr("cy", d.y).attr("r", d.r).attr("fill", seqE(d.v, lo, hi)).attr("data-k", d.key).attr("tabindex", 0)
      .attr("aria-label", `${d.name}: ${pct(d.v)}`).node();
    const it = its.find(x => x.key === d.key);
    bindTip(c, () => `<div>${esc(dim.id === "aglomerado" ? d.name : `${short(C.grupos.find(g => g.id === "region"), d.region)} (${d.name})`)}</div><div><b>${pct(d.v)}</b> tasa de empleo</div>${it?.prev != null ? `<div>${pp(it.cur - it.prev)} en un año</div>` : ""}<div style="opacity:.8">${people(d.ocu)} personas ocupadas en ${esc(d.name)}</div>`);
    c.addEventListener("click", () => selMap(MAPSEL === d.key ? null : d.key, true));
    c.addEventListener("keydown", e => { if (e.key === "Enter") c.dispatchEvent(new Event("click")); });
  });
  el.replaceChildren(svg.node());
  $("#q-ramp").innerHTML = `<span>${nf0.format(lo)}%</span><span class="bar" style="background:linear-gradient(90deg,${d3.range(0, 1.01, .25).map(t => seqE(lo + t * (hi - lo), lo, hi)).join(",")})"></span><span>${nf0.format(hi)}%</span><span>Tamaño: personas ocupadas</span>`;
  paintMap();
}
function paintMap() {
  document.querySelectorAll("#q-map circle").forEach(c => { c.classList.toggle("sel", c.dataset.k === MAPSEL); c.classList.toggle("dim", MAPSEL != null && c.dataset.k !== MAPSEL); });
  document.querySelectorAll("#q-chart .row").forEach(r => r.classList.toggle("sel", r.dataset.key === MAPSEL));
}
function selMap(k, scroll) {
  MAPSEL = k; paintMap();
  if (scroll && k) document.querySelector(`#q-chart .row[data-key="${CSS.escape(k)}"]`)?.scrollIntoView({ block: "nearest", behavior: "smooth" });
}
function bindRowsToMap() {
  document.querySelectorAll("#q-chart .row").forEach(r => {
    r.addEventListener("click", () => selMap(MAPSEL === r.dataset.key ? null : r.dataset.key));
    r.addEventListener("keydown", e => { if (e.key === "Enter") r.click(); });
  });
  paintMap();
}

/* mapa de calor: tasa de empleo por edad y sexo */
function renderHeat() {
  const edades = C.grupos.find(d => d.id === "edad").orden, sexos = ["Mujeres", "Hombres"];
  const val = (r, c) => get("tasa_empleo", "edad_genero", r, PM.actual, c);
  const vals = edades.flatMap(r => sexos.map(c => val(r, c))).filter(v => v != null);
  if (!vals.length) { $("#hm-grid").innerHTML = ""; $("#hm-insight").textContent = "Todavía no hay datos para este cruce."; return; }
  const lo = Math.min(...vals), hi = Math.max(...vals);
  const grid = $("#hm-grid");
  grid.style.gridTemplateColumns = `minmax(0,${isNarrow() ? "7rem" : "12rem"}) repeat(2,minmax(0,1fr)) minmax(0,${isNarrow() ? "5rem" : "8rem"})`;
  let h = `<div></div>` + sexos.map(c => `<div class="h">${c}</div>`).join("") + `<div class="h">Diferencia</div>`;
  edades.forEach(r => {
    h += `<div class="r">${esc(r)}</div>` + sexos.map(c => {
      const v = val(r, c); if (v == null) return `<div class="c" style="background:var(--bg)">s/d</div>`;
      const bg = seqE(v, lo, hi);
      return `<div class="c" tabindex="0" data-r="${esc(r)}" data-c="${c}" style="background:${bg};color:${inkOn(bg)}">${nf0.format(v)}%</div>`;
    }).join("");
    const d = val(r, "Hombres") - val(r, "Mujeres");
    h += `<div class="c gap">${isNaN(d) ? "" : nf1.format(d) + " p.p."}</div>`;
  });
  grid.innerHTML = h;
  grid.querySelectorAll(".c[data-r]").forEach(e => {
    const r = e.dataset.r, c = e.dataset.c, v = val(r, c), v0 = get("tasa_empleo", "edad_genero", r, PM.anterior, c);
    e.setAttribute("aria-label", `${r}, ${c}: ${pct(v)}`);
    bindTip(e, () => `<div>${esc(c)}, ${esc(r)}</div><div><b>${pct(v)}</b> tasa de empleo</div>${v0 != null ? `<div>${pp(v - v0)} en un año</div>` : ""}`);
  });
  $("#hm-ramp").innerHTML = `<span>${nf0.format(lo)}%</span><span class="bar" style="background:linear-gradient(90deg,${d3.range(0, 1.01, .25).map(t => seqE(lo + t * (hi - lo), lo, hi)).join(",")})"></span><span>${nf0.format(hi)}%</span>`;
  const big = d3.greatest(edades, r => val(r, "Hombres") - val(r, "Mujeres"));
  $("#hm-insight").textContent = big ? `La mayor diferencia entre hombres y mujeres aparece entre los ${big.replace(" años", "")} años: ${nf0.format(val(big, "Hombres"))}% contra ${nf0.format(val(big, "Mujeres"))}%.` : "";
  $("#hm-note").textContent = `Personas ocupadas sobre la población de cada edad y sexo, ${perLong(PM.actual)}. Diferencia: hombres menos mujeres, en puntos porcentuales. ${FUENTE}`;
  const cols = ["Edad", "Sexo", `Tasa de empleo ${per(PM.anterior)} (%)`, `Tasa de empleo ${per(PM.actual)} (%)`];
  on("#hm-csv", () => download("tasa_empleo_edad_sexo.csv", "#hm-toast", toCSV(cols, edades.flatMap(r => sexos.map(c => [r, c, get("tasa_empleo", "edad_genero", r, PM.anterior, c) ?? "", val(r, c) ?? ""])))));
  on("#hm-png", () => savePng($("#hm-capture"), "tasa_empleo_edad_sexo.png", "#hm-toast"));
}

/* ============================ COMPOSICIÓN ============================ */
const CP = { dim: "genero", open: new Set() };
const GRIS = "#b9b3ad";
function renderComposicion() {
  const sel = $("#c-dim");
  if (!sel.options.length) {
    const og = (g, l) => `<optgroup label="${l}">${C.composicion.filter(d => d.grupo === g && !d.oculto).map(d => `<option value="${d.id}">${esc(d.nombre)}</option>`).join("")}</optgroup>`;
    sel.innerHTML = og("personas", "Quiénes son las personas ocupadas") + og("puestos", "En qué trabajan");
    sel.onchange = () => { CP.dim = sel.value; CP.open.clear(); renderComposicion(); };
  }
  sel.value = CP.dim;
  const dim = C.composicion.find(d => d.id === CP.dim);
  const g = (id, c, p) => get("composicion_ocupados", id, c, p);
  let cats = dim.orden.filter(c => g(dim.id, c, PM.actual) != null);
  const sin = cats.filter(c => c === "Sin información"); cats = cats.filter(c => c !== "Sin información");
  if (!dim.ordinal) cats.sort((a, b) => g(dim.id, b, PM.actual) - g(dim.id, a, PM.actual));
  const ramp = cats.length === 2 ? [cssv("--e1"), cssv("--e2")] : d3.quantize(d3.interpolateRgb("#6e2f0d", "#f2c9a4"), Math.max(2, cats.length));
  const det = dim.detalle ? C.composicion.find(d => d.id === dim.detalle) : null;
  const its = [...cats.map((c, i) => ({ c, col: ramp[i] })), ...sin.map(c => ({ c, col: GRIS }))].map(d => {
    const o = { ...d, l: short(dim, d.c), v0: g(dim.id, d.c, PM.anterior), v1: g(dim.id, d.c, PM.actual), n1: get("ocupados", dim.id, d.c, PM.actual) };
    if (det && det.subgrupos[d.c] && d.c !== "Sin información")
      o.kids = det.subgrupos[d.c].map(k => ({ l: k, v0: g(det.id, k, PM.anterior), v1: g(det.id, k, PM.actual), n1: get("ocupados", det.id, k, PM.actual) })).filter(k => k.v1 != null).sort((a, b) => b.v1 - a.v1);
    return o;
  });
  stackBars($("#c-stack"), $("#c-list"), its, { dim: dim.nombre, p0: PM.anterior, p1: PM.actual, open: CP.open,
    onToggle: k => { CP.open.has(k) ? CP.open.delete(k) : CP.open.add(k); renderComposicion(); } });

  const top = d3.greatest(its.filter(d => d.c !== "Sin información"), d => d.v1);
  $("#c-title").textContent = `Personas ocupadas según ${dim.nombre.toLowerCase()}`;
  const frase = { genero: l => `son ${l.toLowerCase()}`, edad: l => `tienen de ${l}`, educacion: l => `tienen ${l.toLowerCase()}`, region: l => `viven en ${l}`, categ_ocupacional: l => `son ${l.toLowerCase()}` }[dim.id] || (l => `están en «${l}»`);
  if (top) $("#c-insight").textContent = `De cada 100 personas ocupadas, ${Math.round(top.v1)} ${frase(top.l)}.`;
  const sinInfo = its.find(d => d.c === "Sin información");
  $("#c-note").textContent = `Porcentaje de las personas ocupadas de 15 años y más, ${perLong(PM.actual)} y ${per(PM.anterior)}. Cada barra suma 100%.` +
    (det ? ` Ocupaciones según la CIUO-08, convertidas desde el CNO de la EPH; tocá un gran grupo para ver sus ocupaciones${sinInfo ? `. ${pct(sinInfo.v1)} no se pudo asignar` : ""}.` : "") + ` ${FUENTE}`;
  const cols = [dim.nombre, `${per(PM.anterior)} (%)`, `${per(PM.actual)} (%)`, "Cambio (p.p.)", "Personas ocupadas"];
  const flat = its.flatMap(d => [[d.l, d.v0 ?? "", d.v1, d.v0 != null ? d.v1 - d.v0 : "", d.n1 ?? ""], ...(d.kids || []).map(k => ["   " + k.l, k.v0 ?? "", k.v1, k.v0 != null ? k.v1 - k.v0 : "", k.n1 ?? ""])]);
  on("#c-csv", () => download(`composicion_${dim.id}.csv`, "#c-toast", toCSV(cols, flat)));
  on("#c-png", () => savePng($("#c-capture"), `composicion_${dim.id}.png`, "#c-toast"));
  on("#c-link", () => copyLink(`composicion-${dim.id}`, "#c-toast"));
}

/* ============================ VARIACIÓN ============================ */
const VV = { uni: "per" };
const MINI = { "Asalariados formales": "Asal. form.", "Asalariados informales": "Asal. inf.", "Independientes formales": "Indep. form.", "Independientes informales": "Indep. inf.", "Sin información": "Sin dato" };
const CORTO = { "Asalariados formales": "Asal. formales", "Asalariados informales": "Asal. informales", "Independientes formales": "Indep. formales", "Independientes informales": "Indep. informales", "Sin información": "Sin dato" };
function varData() {
  const p1 = PM.actual, p0 = PM.anterior;
  const cats = C.variacion.orden.map(c => ({ l: c, lc: isNarrow() ? MINI[c] : c, i: C.variacion.iconos[c], v1: get("ocupados", "categoria_formalidad", c, p1), v0: get("ocupados", "categoria_formalidad", c, p0) }))
    .filter(d => d.v1 != null && d.v0 != null && !(d.l === "Sin información" && Math.abs(d.v1 - d.v0) < 1));
  if (!cats.length) return null;
  const T0 = d3.sum(cats, d => d.v0), T1 = d3.sum(cats, d => d.v1), dT = T1 - T0;
  let acc = 0, accp = 0;
  const steps = cats.map(d => { const v = d.v1 - d.v0, s0 = acc; acc += v; const vp = v / T0 * 100, sp0 = accp; accp += vp; return { ...d, v, vp, a: s0, b: acc, ap: sp0, bp: accp }; });
  steps.push({ l: "Total", lc: "Total", i: "personas", v: dT, vp: dT / T0 * 100, a: 0, b: dT, ap: 0, bp: dT / T0 * 100, tot: true, v0: T0, v1: T1 });
  return { steps, T0, T1, dT };
}
function renderVariacion() {
  segmented($("#v-uni"), [{ v: "per", l: "Personas" }, { v: "pp", l: "Puntos porcentuales" }], VV.uni, v => { VV.uni = v; renderVariacion(); });
  const V = varData();
  if (!V) { $("#v-insight").textContent = "Todavía no hay datos de formalidad para comparar estos trimestres."; ["#v-wf", "#v-wfl", "#v-table"].forEach(s => $(s).innerHTML = ""); return; }
  const isPP = VV.uni === "pp";
  const st = V.steps.map(d => isPP ? { ...d, l: d.lc, v: d.vp, a: d.ap, b: d.bp } : { ...d, l: d.lc });
  const fmt = d => isPP ? (d.tot ? sgn(d.v) + nf1.format(Math.abs(d.v)) + "%" : pp(d.v)) : kdif(d.v);
  waterfall($("#v-wf"), $("#v-wfl"), st, fmt, d => {
    const o = V.steps.find(s => s.lc === d.l);
    return `<div>${esc(o.l)}</div><div><b>${pdif(o.v)}</b> personas</div><div>${o.tot ? `Variación del total: ${sgn(o.vp)}${nf1.format(Math.abs(o.vp))}%` : `Aporte: ${pp(o.vp)}`}</div><div style="opacity:.8">${people(o.v0)} → ${people(o.v1)}</div>`;
  });
  $("#v-title").textContent = isPP ? `Aporte de cada grupo a la variación del empleo (${per(PM.anterior)} a ${per(PM.actual)})` : `Variación de las personas ocupadas${isNarrow() ? ", en miles" : ""} (${per(PM.anterior)} a ${per(PM.actual)})`;
  const g = V.steps.filter(d => !d.tot && d.l !== "Sin información");
  const big = V.dT >= 0 ? d3.greatest(g, d => d.v) : d3.least(g, d => d.v);
  $("#v-insight").textContent = `Entre el ${per(PM.anterior)} y el ${per(PM.actual)}, la cantidad de personas ocupadas ${V.dT >= 0 ? "creció" : "cayó"} ${people(Math.abs(V.dT))} (${sgn(V.dT / V.T0 * 100)}${nf1.format(Math.abs(V.dT / V.T0 * 100))}%). ` +
    (big ? `El grupo que más ${V.dT >= 0 ? "sumó" : "restó"} fue el de ${big.l.toLowerCase()}: ${pdif(big.v)} personas, un aporte de ${pp(big.vp)} a la variación total.` : "");
  $("#v-note").textContent = `Ocupados de 15 años y más. Informalidad según la definición del INDEC; los trabajadores familiares sin remuneración se cuentan entre los independientes informales. En puntos porcentuales, la suma de los aportes es la variación porcentual del total. ${FUENTE}`;
  const cols = ["Grupo", `Ocupados ${per(PM.anterior)}`, `Ocupados ${per(PM.actual)}`, "Variación (personas)", "Aporte (p.p.)"];
  const rows = V.steps.map(d => [d.l, d.v0, d.v1, d.v, d.vp]);
  table($("#v-table"), cols, rows.map(r => [r[0], nf0.format(r[1]), nf0.format(r[2]), sgn(r[3], 0) + nf0.format(Math.abs(r[3])), (r[0] === "Total" ? sgn(r[4]) + nf1.format(Math.abs(r[4])) + "%" : pp(r[4]))]), [1, 2, 3, 4]);
  on("#v-csv", () => download("variacion_empleo.csv", "#v-toast", toCSV(cols, rows)));
  on("#v-png", () => savePng($("#v-capture"), "variacion_empleo.png", "#v-toast"));
}

/* ============================ ROUTER ============================ */
const VIEWS = { inicio: renderInicio, tasas: renderTasas, horas: renderHoras, grupos: renderGrupos, composicion: renderComposicion, variacion: renderVariacion, metodologia: () => {} };
let current = null;
function route() {
  let h = location.hash.slice(1) || "inicio";
  const parts = h.split("-");
  if (parts[0] === "tasas" && parts.length > 1) { if (tasaById(parts[1])) S.tasa = parts[1]; if (pobById(parts[2])) S.pob = parts[2]; if (["no", "sexo", "pob"].includes(parts[3])) S.cmp = parts[3]; h = "tasas"; }
  if (parts[0] === "grupos" && parts.length > 1) { if (C.grupos.some(d => d.id === parts[1])) Q.dim = parts[1]; h = "grupos"; }
  if (parts[0] === "composicion" && parts.length > 1) { if (C.composicion.some(d => d.id === parts[1])) CP.dim = parts[1]; h = "composicion"; }
  if (!VIEWS[h]) h = "inicio";
  document.querySelectorAll(".view").forEach(v => v.classList.toggle("on", v.id === "v-" + h));
  document.querySelectorAll("nav.sec a").forEach(a => a.dataset.v === h ? a.setAttribute("aria-current", "page") : a.removeAttribute("aria-current"));
  hideTip();
  if (current !== h) window.scrollTo({ top: 0 });
  current = h;
  VIEWS[h]();
  const navA = document.querySelector(`nav.sec a[data-v="${h}"]`); navA && navA.scrollIntoView({ block: "nearest", inline: "nearest" });
}
let rsT, lastW = innerWidth;
new ResizeObserver(() => { clearTimeout(rsT); rsT = setTimeout(() => {
  if (current === "inicio") draws.home?.(); if (current === "tasas") draws.tasas?.(); if (current === "grupos") draws.map?.();
  if ((innerWidth < 600) !== (lastW < 600)) route(); lastW = innerWidth;
}, 120); }).observe(document.body);
matchMedia("(prefers-color-scheme: dark)").addEventListener("change", () => route());
new MutationObserver(() => route()).observe(document.documentElement, { attributes: true, attributeFilter: ["data-theme"] });
window.addEventListener("hashchange", route);
document.addEventListener("scroll", hideTip, { passive: true });
$("#m-csv")?.addEventListener("click", async e => { if (!DL) return; e.preventDefault(); saveBlob("empleo.csv", await (await fetch("data/empleo.csv")).blob()); });

/* ============================ CARGA ============================ */
const parse = t => d3.dsvFormat(";").parse(t.replace(/^\uFEFF/, ""));
Promise.all([d3.text("data/empleo.csv"), d3.text("data/aglomerados.csv").catch(() => ""), d3.json("data/argentina.json").catch(() => null)]).then(([t, ag, geo]) => {
  AG = ag ? parse(ag) : []; GEO = geo;
  D = parse(t).map(r => ({ ...r, valor: +r.valor }));
  D.forEach(r => IDX.set(K(r.indicador, r.variable, r.categoria, r.subgrupo, r.periodo), r.valor));
  const maxP = f => D.filter(f).map(r => r.periodo).sort().pop();
  PT.actual = maxP(r => r.indicador === "desocupacion" && r.variable === "total" && r.categoria === "Total");
  PT.anterior = ia(PT.actual);
  PM.actual = maxP(r => r.indicador === "composicion_ocupados");
  PM.anterior = ia(PM.actual);
  PP = maxP(r => r.indicador === "actividad" && r.variable === C.portada && r.categoria === "Total");
  ILUS = D.some(r => /ILUSTRATIVO/.test(r.nota));
  $("#ilu-banner").hidden = !ILUS;
  document.querySelectorAll(".pl-now").forEach(e => e.textContent = per(PM.actual));
  document.querySelectorAll(".pl-prev").forEach(e => e.textContent = per(PM.anterior));
  $("#cite").textContent = `EDIL (${new Date().getFullYear()}). Panorama del empleo. Tablero de datos, ${perLong(PT.actual)}. Instituto Interdisciplinario de Economía Política (IIEP), UBA-CONICET.`;
  route();
}).catch(err => {
  document.querySelector("main").insertAdjacentHTML("afterbegin", `<div class="wrap loading">No se pudieron cargar los datos (${esc(err.message)}). Si abriste el archivo directamente desde la computadora, usá un servidor local o la versión publicada.</div>`);
});
}

/* Flecha de la portada: baja a la sección siguiente */
document.querySelectorAll(".scrollcue").forEach(b => b.addEventListener("click", () => b.closest(".hero")?.nextElementSibling?.scrollIntoView({ behavior: matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth", block: "start" })));
