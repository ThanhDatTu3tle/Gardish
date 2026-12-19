import {
  cartDishes, cells, countries, market3, mismatch, promote, questions, ranks, stalls, tiers,
  type CountryId, type Item, type Kind, type Rank,
} from './data';

type Flag = 'focus' | 'isNew' | 'todo';

interface Filter {
  countries: Set<CountryId>;
  ranks: Set<Rank>;
  kinds: Set<Kind>;
  flags: Set<Flag>;
  q: string;
}

const kindNames: Record<Kind, string> = { shop: 'Quán', market: 'Chợ', tier: 'Cấp quán' };
const flagNames: Record<Flag, string> = { focus: 'Xe bánh mì', isNew: 'Mới thêm', todo: 'Chưa quyết' };

const all = <T,>(xs: T[]) => new Set(xs);
const f: Filter = {
  countries: all(countries.map((c) => c.id)),
  ranks: all(ranks.map((r) => r.id)),
  kinds: all<Kind>(['shop', 'market', 'tier']),
  flags: new Set(),
  q: '',
};
const defaults = () => {
  f.countries = all(countries.map((c) => c.id));
  f.ranks = all(ranks.map((r) => r.id));
  f.kinds = all<Kind>(['shop', 'market', 'tier']);
  f.flags = new Set();
  f.q = '';
};

const $ = <T extends HTMLElement>(id: string) => document.getElementById(id) as T;
const esc = (s: string) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]!);
const fold = (s: string) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd').toLowerCase();

let shown = 0;

const dishText = (it: Item) => (cartDishes[it.name] ?? []).map((d) => d.name + ' ' + d.ingredients.join(' ')).join(' ');

function pass(it: Item, kind: Kind): boolean {
  if (!f.kinds.has(kind)) return false;
  if (f.flags.size) {
    // Các cờ cộng gộp (hoặc): hiện mục có ít nhất một cờ đang bật.
    let ok = false;
    for (const fl of f.flags) if (it[fl]) ok = true;
    if (!ok) return false;
  }
  if (f.q && !fold(it.name + ' ' + it.desc + ' ' + dishText(it)).includes(fold(f.q))) return false;
  return true;
}

function dishesHtml(it: Item): string {
  const ds = cartDishes[it.name];
  if (!ds) return '';
  const q = fold(f.q);
  const open = q && fold(dishText(it)).includes(q) ? ' open' : '';
  const rows = ds.map((d) => {
    const hit = q && fold(d.name + ' ' + d.ingredients.join(' ')).includes(q) ? ' class="hit"' : '';
    const price = d.price ? d.price + ' xu' : d.cost ? 'vốn ' + d.cost : '';
    return `<tr${hit}><td>${esc(d.name)}${d.proposed ? ' <em>đề xuất</em>' : ''}</td><td>${price}</td><td>${esc(d.unlock)}</td><td>${esc(d.ingredients.join(', '))}</td></tr>`;
  }).join('');
  return `<details${open}><summary>Xem ${ds.length} món &amp; nguyên liệu</summary><table class="dishes"><thead><tr><th>Món</th><th>Giá</th><th>Mở</th><th>Nguyên liệu</th></tr></thead><tbody>${rows}</tbody></table></details>`;
}

function itemHtml(it: Item, kind: Kind): string {
  const cls = ['item', it.focus ? 'focus' : '', it.isNew ? 'new' : '', it.todo ? 'todo' : '', kind === 'tier' ? 'tier' : '']
    .filter(Boolean).join(' ');
  shown++;
  return `<div class="${cls}"><b>${esc(it.name)}</b><span>${esc(it.desc)}</span>${dishesHtml(it)}</div>`;
}

function stallsHtml(): string {
  if (!f.kinds.has('market') || !f.countries.has('vn')) return '';
  const q = fold(f.q);
  const rows = stalls.map((s) => {
    const its = q ? s.items.filter((i) => fold(i + ' ' + s.name).includes(q)) : s.items;
    return its.length ? `<div class="item"><b>${esc(s.name)}</b><span>${esc(its.join(', '))}</span></div>` : '';
  }).filter(Boolean);
  if (!rows.length) return '';
  shown += rows.length;
  return `<section class="rankrow"><div class="rankhead"><b>Nguyên liệu theo sạp chợ</b><small>bản Việt Nam, các xe hạng 1</small></div><div class="sect market"><div class="tiers">${rows.join('')}</div></div></section>`;
}

function sect(title: string, kind: Kind, items: Item[]): string {
  const ok = items.filter((i) => pass(i, kind));
  if (!ok.length) return '';
  return `<div class="sect ${kind}"><h3>${title}</h3>${ok.map((i) => itemHtml(i, kind)).join('')}</div>`;
}

function render(): void {
  shown = 0;
  const cs = countries.filter((c) => f.countries.has(c.id));
  let html = '';
  for (const r of ranks) {
    if (!f.ranks.has(r.id)) continue;
    let body = '';
    // Quán + chợ theo từng nước
    if (r.id !== 3) {
      const cols = cs.map((c) => {
        const cell = cells[r.id][c.id];
        const inner = sect('Quán', 'shop', cell.shop) + sect('Chợ', 'market', cell.market);
        return inner ? `<div class="col"><div class="colhead">${c.flag} ${c.name}</div>${inner}</div>` : '';
      }).filter(Boolean);
      if (cols.length) body += `<div class="cols" style="grid-template-columns:repeat(${cols.length},minmax(0,1fr))">${cols.join('')}</div>`;
    }
    // Cấp quán + chợ hạng 3 dùng chung mọi nước
    if (r.id !== 1 && cs.length) {
      const t = r.id === 2 ? tiers[2] : tiers[3];
      const ts = t.filter((i) => pass(i, 'tier'));
      if (ts.length) body += `<div class="sect" style="margin-top:10px"><h3>Cấp quán (dùng chung mọi nước)</h3><div class="tiers">${ts.map((i) => itemHtml(i, 'tier')).join('')}</div></div>`;
      if (r.id === 3 && pass(market3, 'market')) body += `<div class="sect market" style="margin-top:10px"><h3>Chợ</h3>${itemHtml(market3, 'market')}</div>`;
    }
    if (!body) continue;
    html += `<section class="rankrow"><div class="rankhead"><b>${r.name}</b><small>${r.sub}</small></div>${body}</section>`;
    if (promote[r.id] && f.ranks.has((r.id + 1) as Rank)) html += `<div class="link"><b>▼ ${promote[r.id]}</b></div>`;
  }
  html += stallsHtml();
  $('board').innerHTML = html || '<p class="empty">Không có mục nào khớp bộ lọc.</p>';
  $('count').textContent = `Đang hiện ${shown} mục.`;
  syncChips();
}

// ----- chips -----
interface ChipDef { group: string; value: string; label: string; set: Set<any> }
const chipDefs: ChipDef[] = [
  ...countries.map((c) => ({ group: 'f-country', value: c.id, label: `${c.flag} ${c.name}`, set: f.countries })),
  ...ranks.map((r) => ({ group: 'f-rank', value: String(r.id), label: `Hạng ${r.id}`, set: f.ranks })),
  ...(['shop', 'market', 'tier'] as Kind[]).map((k) => ({ group: 'f-kind', value: k, label: kindNames[k], set: f.kinds })),
  ...(['focus', 'isNew', 'todo'] as Flag[]).map((x) => ({ group: 'f-flag', value: x, label: flagNames[x], set: f.flags })),
];

function chipValue(d: ChipDef): unknown {
  return d.group === 'f-rank' ? Number(d.value) : d.value;
}
function currentSet(d: ChipDef): Set<unknown> {
  return { 'f-country': f.countries, 'f-rank': f.ranks, 'f-kind': f.kinds, 'f-flag': f.flags }[d.group] as Set<unknown>;
}

function buildChips(): void {
  for (const g of ['f-country', 'f-rank', 'f-kind', 'f-flag']) {
    const box = $(g);
    for (const d of chipDefs.filter((x) => x.group === g)) {
      const b = document.createElement('button');
      b.type = 'button';
      b.className = 'chip';
      b.textContent = d.label;
      b.dataset.group = d.group;
      b.dataset.value = d.value;
      b.addEventListener('click', () => {
        const s = currentSet(d), v = chipValue(d);
        if (s.has(v)) s.delete(v); else s.add(v);
        render();
      });
      box.appendChild(b);
    }
  }
}

function syncChips(): void {
  document.querySelectorAll<HTMLButtonElement>('.chip').forEach((b) => {
    const d = chipDefs.find((x) => x.group === b.dataset.group && x.value === b.dataset.value)!;
    b.setAttribute('aria-pressed', String(currentSet(d).has(chipValue(d))));
  });
}

buildChips();
$<HTMLInputElement>('q').addEventListener('input', (e) => { f.q = (e.target as HTMLInputElement).value; render(); });
$('reset').addEventListener('click', () => { defaults(); $<HTMLInputElement>('q').value = ''; render(); });
$('mismatch').textContent = mismatch;
$('questions').innerHTML = questions.map((q) => {
  const i = q.indexOf(':');
  return `<li><b>${esc(q.slice(0, i + 1))}</b>${esc(q.slice(i + 1))}</li>`;
}).join('');
render();
