// Vẽ các mảnh giao diện (giấy, biển gỗ, kệ, lịch bloc, phiếu, kẹp, bong bóng...) ra tools/ui/svg/p_*.svg.
// Nét viền run nhẹ như cắt tay. Sửa xong: node tools/ui/ve.mjs rồi chạy scripts/dev/bake_ui.gd để nướng lại atlas.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const OUT = path.join(path.dirname(fileURLToPath(import.meta.url)), 'svg');
const C = {
  paper: '#F6EAD0', light: '#FFFAF1', dark: '#ECDCB8', ink: '#3B2A1E', line: '#5E3416', woodL: '#E0A86A', wood: '#C98B4F', woodD: '#8A5A35',
  chili: '#E2703A', chiliD: '#B94F22', turmeric: '#F2B23E', leaf: '#5A9E4B', brick: '#C8483A', brickD: '#A2352A',
};

/** Số ngẫu nhiên cố định theo hạt giống. */
function rnd(seed) {
  let a = seed * 7919 + 13;
  return () => ((a = (a * 16807 + 11) % 2147483647) / 2147483647);
}

/** Khép kín qua các điểm bằng đường cong mềm. Điểm có [2] = true là góc gãy. Tay nắm dài theo từng đoạn nên góc bo không phình. */
function smooth(pts) {
  const n = pts.length;
  const dir = (a, b) => { const l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1; return [(b[0] - a[0]) / l, (b[1] - a[1]) / l]; };
  let d = `M${pts[0][0].toFixed(2)} ${pts[0][1].toFixed(2)}`;
  for (let i = 0; i < n; i++) {
    const [p0, p1, p2, p3] = [pts[(i + n - 1) % n], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]];
    const k = Math.hypot(p2[0] - p1[0], p2[1] - p1[1]) * 0.34;
    const u = dir(p0, p2), v = dir(p1, p3);
    const c1 = p1[2] ? p1 : [p1[0] + u[0] * k, p1[1] + u[1] * k];
    const c2 = p2[2] ? p2 : [p2[0] - v[0] * k, p2[1] - v[1] * k];
    d += `C${c1[0].toFixed(2)} ${c1[1].toFixed(2)} ${c2[0].toFixed(2)} ${c2[1].toFixed(2)} ${p2[0].toFixed(2)} ${p2[1].toFixed(2)}`;
  }
  return d + 'z';
}

/** Chữ nhật bo góc, mép run nhẹ. r: một số hoặc [trên trái, trên phải, dưới phải, dưới trái]. */
function rough(x, y, w, h, r, seed = 1, amp = 0.9) {
  const R = Array.isArray(r) ? r : [r, r, r, r];
  const g = rnd(seed);
  const j = () => (g() - 0.5) * 2 * amp;
  const pts = [];
  const corner = (cx, cy, rad, a0) => {
    const steps = rad < 5 ? 1 : 4;
    for (let i = 0; i <= steps; i++) {
      const a = a0 + (Math.PI / 2) * (steps === 1 && rad < 5 ? 0.5 : i / steps);
      pts.push([cx + Math.cos(a) * rad + j() * 0.4, cy + Math.sin(a) * rad + j() * 0.4]);
      if (rad < 5) break;
    }
  };
  const edge = (x0, y0, x1, y1) => {
    const len = Math.hypot(x1 - x0, y1 - y0);
    const k = Math.max(3, Math.round(len / 34));
    for (let i = 1; i < k; i++) {
      const nx = -(y1 - y0) / len, ny = (x1 - x0) / len, o = j();
      pts.push([x0 + ((x1 - x0) * i) / k + nx * o, y0 + ((y1 - y0) * i) / k + ny * o]);
    }
  };
  const [a, b, c, d] = R;
  corner(x + a, y + a, a, Math.PI);
  edge(x + a, y, x + w - b, y);
  corner(x + w - b, y + b, b, -Math.PI / 2);
  edge(x + w, y + b, x + w, y + h - c);
  corner(x + w - c, y + h - c, c, 0);
  edge(x + w - c, y + h, x + d, y + h);
  corner(x + d, y + h - d, d, Math.PI / 2);
  edge(x, y + h - d, x, y + a);
  return smooth(pts, 1);
}

const stroke = (w = 4, c = C.line) => `stroke="${c}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"`;
const P = (d, fill, extra = '') => `<path d="${d}" fill="${fill}" ${extra}/>`;
const L = (d, c, w, o = 1) => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" opacity="${o}"/>`;
const shift = (body, x, y) => `<g transform="translate(${x} ${y})">${body}</g>`;
function save(name, w, h, body, defs = '') {
  fs.writeFileSync(path.join(OUT, `p_${name}.svg`), `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${w} ${h}" width="${w}" height="${h}">${defs ? `<defs>${defs}</defs>` : ''}${body}</svg>\n`);
}
const grad = (id, a, b) => `<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient>`;
/** Vân gỗ: vài nét dài hơi cong chạy ngang. */
function grain(x, y, w, h, n, seed, color = C.woodD, o = 0.35) {
  const g = rnd(seed);
  let s = '';
  for (let i = 0; i < n; i++) {
    const yy = y + ((i + 0.3 + g() * 0.5) * h) / n;
    const x0 = x + g() * w * 0.25, x1 = x + w - g() * w * 0.25, m = (x0 + x1) / 2;
    s += L(`M${x0.toFixed(1)} ${yy.toFixed(1)}Q${m.toFixed(1)} ${(yy + (g() - 0.5) * 5).toFixed(1)} ${x1.toFixed(1)} ${(yy + (g() - 0.5) * 2).toFixed(1)}`, color, 1.4 + g() * 1.2, o);
  }
  return s;
}
const nail = (x, y, r = 5) => `<circle cx="${x}" cy="${y + 1.5}" r="${r}" fill="${C.ink}" opacity=".35"/><circle cx="${x}" cy="${y}" r="${r}" fill="#D9CDB8" ${stroke(2)}/><circle cx="${x - r * 0.3}" cy="${y - r * 0.3}" r="${r * 0.3}" fill="#fff"/>`;

// ---------- tờ giấy (thẻ HUD, chín mảnh) ----------
{
  const d = rough(4, 4, 112, 104, 20, 3, 0.8);
  save('paper', 120, 118, shift(P(d, C.woodD, stroke(4, C.woodD)), 0, 6) + P(d, C.light, stroke(4)) + L('M16 104Q60 107 104 104', C.dark, 3));
}
// ---------- nhãn giá đeo dây: ví tiền ----------
{
  const pts = [[18, 5], [70, 4.4], [140, 5.6], [212, 4.6, true], [250, 34, true], [251, 60], [250, 87, true], [213, 115.6, true], [140, 114.6], [70, 115.8], [18, 115], [8, 111], [4.4, 102], [4, 60], [4.6, 18], [8, 9]];
  const d = smooth(pts, 1);
  const twine = L('M226 60C262 44 262 14 286 -4', C.line, 6) + L('M226 60C262 44 262 14 286 -4', C.woodL, 3) + L('M226 60C258 58 274 34 296 10', C.line, 6) + L('M226 60C258 58 274 34 296 10', C.woodL, 3);
  save('tag', 296, 126, shift(P(d, C.woodD, stroke(4, C.woodD)), 0, 6) + P(d, C.light, stroke(4)) + `<circle cx="226" cy="60" r="12" fill="${C.woodL}" ${stroke(3)}/><circle cx="226" cy="60" r="6" fill="${C.ink}"/>` + twine);
}
// ---------- lịch bloc ----------
{
  const page = (seed) => rough(8, 30, 144, 144, [6, 6, 10, 10], seed, 1);
  const under = shift(P(page(5), C.woodD, stroke(4, C.woodD)), 2, 13) + shift(P(page(9), C.dark, stroke(3.4)), 2, 9) + shift(P(page(7), C.paper, stroke(3.4)), 1, 4.5);
  const head = rough(8, 20, 144, 46, [10, 10, 3, 3], 11, 0.8);
  const ring = (x) => `<circle cx="${x}" cy="33" r="5" fill="${C.ink}"/>` + L(`M${x} 33C${x - 8} 22 ${x - 5} 8 ${x} 8C${x + 5} 8 ${x + 7} 20 ${x + 1} 31`, C.line, 7) + L(`M${x} 33C${x - 8} 22 ${x - 5} 8 ${x} 8C${x + 5} 8 ${x + 7} 20 ${x + 1} 31`, '#D9CDB8', 3.4);
  save('cal', 162, 194, under + P(page(4), C.light, stroke(4)) + P(head, C.brick, stroke(4)) + L('M20 28Q80 25 140 28', '#E98A78', 3, 0.8) + ring(44) + ring(116));
  save('page', 162, 194, P(page(4), C.light, stroke(4)) + L('M12 66L22 62L33 68L46 63L58 67L72 62L86 68L98 63L112 67L126 62L138 67L148 64', C.brick, 5));
}
// ---------- phiếu gọi món + kẹp gỗ ----------
{
  const zig = [];
  for (let i = 0; i <= 8; i++) zig.push([112 - 4 - i * 13, i % 2 ? 132 : 140, true]);
  const d = smooth([[5, 5, true], [38, 4], [76, 5.6], [107, 4.5, true], [108, 40], [107, 90], ...zig, [4, 90], [5.4, 40]], 1);
  save('ticket', 112, 152, shift(P(d, C.woodD, stroke(3.6, C.woodD)), 0, 6) + P(d, C.light, stroke(3.6)) + L('M14 104H98', C.dark, 2.4));
  const pin = rough(3, 3, 20, 50, [6, 6, 5, 5], 4, 0.4);
  save('pin', 26, 58, shift(P(pin, C.woodD), 0, 3) + P(pin, C.woodL, stroke(3.2)) + L('M13 8V20M13 34V48', C.woodD, 2, 0.7) + `<rect x="2" y="22" width="22" height="9" rx="4" fill="#CFC4B0" ${stroke(2.6)}/>`);
}
// ---------- bong bóng khách ----------
{
  const blob = (cx, cy, r, tail, seed) => {
    const g = rnd(seed), pts = [];
    for (let i = 1; i < 17; i++) {
      const a = Math.PI / 2 + ((i + 0.5) / 18) * Math.PI * 2;
      const q = r + (g() - 0.5) * 1.1;
      pts.push([cx + Math.cos(a) * q, cy + Math.sin(a) * q]);
    }
    pts.push([cx + r * 0.27, cy + r * 0.97, true], [cx + 1, cy + r + tail, true], [cx - r * 0.25, cy + r * 0.97, true]);
    return smooth(pts, 1);
  };
  const b = blob(56, 54, 48, 20, 2);
  save('bubble', 112, 134, shift(P(b, C.woodD, stroke(4, C.woodD)), 0, 6) + P(b, C.light, stroke(4)));
  const s = blob(36, 35, 29, 14, 6);
  save('bubble_s', 72, 90, shift(P(s, C.woodD, stroke(3.4, C.woodD)), 0, 5) + P(s, C.paper, stroke(3.4)));
}
// ---------- biển gỗ tiêu đề ----------
{
  const pts = [[9, 8, true], [110, 5], [230, 7], [350, 5, true], [353, 24], [350, 42, true], [355, 60], [352, 77, true], [240, 79], [120, 77.5], [7, 80, true], [4, 58], [9, 42, true], [6, 24]];
  const d = smooth(pts, 1);
  save('plank', 360, 92, shift(P(d, '#5B250D', stroke(5, '#5B250D')), 0, 7) + P(d, 'url(#g)', stroke(5, '#6B2F12')) + L('M16 15Q180 9 344 14', '#F6A06C', 3, 0.7) + grain(20, 20, 320, 52, 5, 8, '#8E3A16', 0.45) + nail(28, 43, 7) + nail(332, 43, 7), grad('g', '#E0763A', '#B94F22'));
}
// ---------- kệ gỗ đựng nút ----------
{
  const top = smooth([[17, 5, true], [180, 4], [343, 5, true], [355, 27, true], [180, 28], [5, 27, true]]);
  const front = smooth([[4, 26, true], [180, 26.6], [356, 26, true], [355, 52], [353, 77, true], [180, 78.4], [7, 77, true], [5, 52]]);
  save('shelf', 360, 92, shift(P(front, '#5B3318', stroke(4, '#5B3318')), 0, 7) + P(top, '#EBBE86', stroke(4)) + L('M24 14H336', '#F8DDB2', 3, 0.7) + P(front, 'url(#g)', stroke(4)) + grain(16, 30, 328, 42, 5, 3) + nail(22, 51, 5) + nail(338, 51, 5), grad('g', '#D29A5E', '#B97B42'));
}
// ---------- băng keo ----------
{
  const zig = (x, dir) => { const a = []; for (let i = 0; i <= 6; i++) a.push([x + (i % 2 ? dir * 6 : 0), dir > 0 ? 4 + i * 7 : 46 - i * 7, true]); return a; };
  const d = smooth([...zig(272, 1), ...zig(8, -1)], 1);
  let stripes = '';
  for (let i = -1; i < 16; i++) stripes += `<path d="M${i * 20} 46L${i * 20 + 14} 4H${i * 20 + 24}L${i * 20 + 10} 46z" fill="#FFDF86" opacity=".8"/>`;
  save('tape', 280, 52, shift(P(d, C.woodD, 'opacity=".28"'), 1, 3) + `<g clip-path="url(#k)">` + P(d, '#FFEEAA') + stripes + '</g>' + L('M12 5H268', '#FFFBE6', 2, 0.8), `<clipPath id="k"><path d="${d}"/></clipPath>`);
}
// ---------- mác giá nhỏ ----------
{
  const d = smooth([[26, 4, true], [80, 3.4], [136, 4, true], [137, 28], [136, 52, true], [80, 52.6], [26, 52, true], [5, 28, true]], 0.7);
  save('price', 140, 58, shift(P(d, C.woodD, 'opacity=".4"'), 0, 3) + P(d, '#E9D7B0', stroke(2.6, C.wood)) + `<circle cx="23" cy="28" r="4.5" fill="${C.light}" ${stroke(2.2, C.wood)}/>`);
}
// ---------- thẻ món (giấy kẻ dòng) ----------
{
  const d = rough(3, 3, 114, 112, 7, 21, 0.9);
  let rules = '';
  for (let y = 30; y < 112; y += 22) rules += L(`M8 ${y}H112`, C.dark, 1.6, 0.75);
  save('card', 120, 124, shift(P(d, C.woodD, 'opacity=".55"'), 0, 6) + P(d, C.light, stroke(2.4, C.wood)));
}
// ---------- icon vẽ thêm (khung 64) ----------
const icon = (name, body) => fs.writeFileSync(path.join(OUT, `${name}.svg`), `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">${body}</svg>\n`);
const S = stroke(3.5, '#4a2c17');
const cloud = (c) => `<path d="M16 40a10 10 0 0 1 0-20 14 14 0 0 1 26-4 11 11 0 0 1 8 24z" fill="${c}" ${S}/>`;
const starD = 'M32 5l8 17 18 2-13 13 4 19-17-9-17 9 4-19L6 24l18-2z';
icon('star_off', `<path d="${starD}" fill="${C.dark}" ${stroke(3.5, C.woodL)}/>`);
icon('storm', cloud('#8FA3B5') + `<path d="M34 34L22 48h9l-4 12 15-17h-9l5-9z" fill="${C.turmeric}" ${stroke(3, '#4a2c17')}/>`);
icon('drizzle', `<circle cx="44" cy="20" r="11" fill="#FFD23F" ${S}/>` + cloud('#F4F7FA') + `<path d="M20 47l-3 8M32 47l-3 8M44 47l-3 8" stroke="#4a2c17" stroke-width="7" stroke-linecap="round"/><path d="M20 47l-3 8M32 47l-3 8M44 47l-3 8" stroke="#6BB8E8" stroke-width="3.4" stroke-linecap="round"/>`);
icon('heat', `<g ${stroke(5, '#4a2c17')}><path d="M32 4v7M52 12l-5 5M60 32h-7M12 12l5 5M4 32h7M12 52l5-5M52 52l-5-5M32 60v-7"/></g><circle cx="32" cy="32" r="16" fill="#F08A3C" ${S}/><path d="M24 30q3-4 6 0M36 30q3-4 6 0" fill="none" ${stroke(2.6, '#4a2c17')}/><ellipse cx="33" cy="39" rx="4" ry="3.4" fill="#4a2c17"/>`);
icon('bench', `<path d="M8 24q24-5 48 0v10q-24-4-48 0z" fill="#B9B4A8" ${S}/><path d="M12 25q20-4 40 0" stroke="#DAD6CC" stroke-width="3" fill="none"/><path d="M14 34h9v20h-9zM41 34h9v20h-9z" fill="#9C968A" ${S}/><path d="M5 55h54" ${stroke(3.5, '#4a2c17')}/>`);
icon('arrange', `<g transform="translate(0 -3)"><path d="M20 12h20v17H20z" fill="#D9503C" ${S}/><path d="M26 17v8M34 17v8" ${stroke(3, '#4a2c17')}/><rect x="16" y="29" width="28" height="7" rx="2" fill="#E8705A" ${S}/><path d="M20 36v11M40 36v11" ${S}/></g><path d="M8 56h48M8 56l6-5M8 56l6 5M56 56l-6-5M56 56l-6 5" fill="none" ${stroke(7.5, '#4a2c17')}/><path d="M8 56h48M8 56l6-5M8 56l6 5M56 56l-6-5M56 56l-6 5" fill="none" ${stroke(3.2, C.turmeric)}/>`);
// ---------- hình trơn để tô màu trong code (vẽ gộp được, khác với draw_circle) ----------
save('disc', 72, 72, '<circle cx="36" cy="36" r="34" fill="#fff"/>');
save('round', 116, 122, `<circle cx="58" cy="64" r="54" fill="${C.woodD}"/><circle cx="58" cy="57" r="52" fill="${C.light}" ${stroke(4)}/>`);
save('badge', 146, 152, `<circle cx="73" cy="79" r="69" fill="${C.woodD}"/><circle cx="73" cy="72" r="67" fill="${C.light}" ${stroke(4)}/><circle cx="73" cy="72" r="51" fill="none" stroke="${C.dark}" stroke-width="13"/>`);
save('ring', 96, 96, `<circle cx="48" cy="48" r="39.5" fill="none" stroke="${C.dark}" stroke-width="9"/>`);
save('dial', 90, 90, `<circle cx="45" cy="45" r="39" fill="${C.light}" ${stroke(3.4)}/><circle cx="45" cy="45" r="31" fill="none" stroke="${C.dark}" stroke-width="8"/>`);
