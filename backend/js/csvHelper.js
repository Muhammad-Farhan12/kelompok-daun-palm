// Helper ekspor CSV bersama — dipakai semua controller Admin yang punya tombol ekspor
// (koperasi, distribusi PT, SHU, saprotan) supaya format & escaping konsisten.
function toCsv(rows, columns) {
  const header = columns.map(c => c.label).join(',');
  const lines = rows.map(r => columns.map(c => {
    const v = c.value(r);
    const s = v === null || v === undefined ? '' : String(v);
    return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
  }).join(','));
  return [header, ...lines].join('\n');
}

function sendCsv(res, filename, csv) {
  res.setHeader('Content-Type', 'text/csv; charset=utf-8');
  res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
  res.send('﻿' + csv); // BOM supaya Excel baca UTF-8 dengan benar
}

module.exports = { toCsv, sendCsv };
