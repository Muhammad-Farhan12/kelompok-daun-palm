// Helper untuk membangun bucket periode (biweekly/monthly/quarterly/yearly)
// dipakai bersama oleh priceController (grafik harga) dan harvestController (grafik hasil panen).

const PERIOD_DEFAULT_COUNT = {
  biweekly: 12,  // ~6 bulan
  monthly: 12,   // 1 tahun
  quarterly: 8,  // 2 tahun
  yearly: 5,
};

const MONTH_LABELS = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

// Format tanggal lokal langsung dari komponen Y/M/D — JANGAN pakai toISOString(),
// karena itu convert ke UTC dan menggeser tanggal mundur satu hari di timezone WIB (+7).
function toDateStr(d) {
  const y = d.getFullYear();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
}

// Bangun array bucket { label, periodStart, periodEnd } urut kronologis (paling lama duluan).
function getPeriodBuckets(period, countOverride) {
  if (!PERIOD_DEFAULT_COUNT[period]) {
    throw new Error('Periode tidak valid');
  }
  const count = countOverride || PERIOD_DEFAULT_COUNT[period];
  const today = new Date();
  const buckets = [];

  if (period === 'biweekly') {
    for (let i = count - 1; i >= 0; i--) {
      const end = new Date(today);
      end.setDate(end.getDate() - i * 14);
      const start = new Date(end);
      start.setDate(start.getDate() - 13);
      buckets.push({
        periodStart: toDateStr(start),
        periodEnd: toDateStr(end),
        label: `${start.getDate()}/${start.getMonth() + 1}-${end.getDate()}/${end.getMonth() + 1}`,
      });
    }
  } else if (period === 'monthly') {
    for (let i = count - 1; i >= 0; i--) {
      const d = new Date(today.getFullYear(), today.getMonth() - i, 1);
      const start = new Date(d.getFullYear(), d.getMonth(), 1);
      const end = new Date(d.getFullYear(), d.getMonth() + 1, 0);
      buckets.push({
        periodStart: toDateStr(start),
        periodEnd: toDateStr(end),
        label: `${MONTH_LABELS[d.getMonth()]} ${d.getFullYear()}`,
      });
    }
  } else if (period === 'quarterly') {
    const currentQ = Math.floor(today.getMonth() / 3);
    const currentTotalQ = today.getFullYear() * 4 + currentQ;
    for (let i = count - 1; i >= 0; i--) {
      const totalQ = currentTotalQ - i;
      const year = Math.floor(totalQ / 4);
      const q = totalQ % 4;
      const start = new Date(year, q * 3, 1);
      const end = new Date(year, q * 3 + 3, 0);
      buckets.push({
        periodStart: toDateStr(start),
        periodEnd: toDateStr(end),
        label: `Q${q + 1} ${year}`,
      });
    }
  } else if (period === 'yearly') {
    for (let i = count - 1; i >= 0; i--) {
      const year = today.getFullYear() - i;
      const start = new Date(year, 0, 1);
      const end = new Date(year, 11, 31);
      buckets.push({
        periodStart: toDateStr(start),
        periodEnd: toDateStr(end),
        label: `${year}`,
      });
    }
  }

  return buckets;
}

module.exports = { getPeriodBuckets, VALID_PERIODS: Object.keys(PERIOD_DEFAULT_COUNT) };
