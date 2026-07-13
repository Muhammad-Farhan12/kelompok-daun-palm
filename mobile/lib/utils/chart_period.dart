enum ChartPeriod { biweekly, monthly, quarterly, yearly }

extension ChartPeriodX on ChartPeriod {
  String get apiValue => switch (this) {
    ChartPeriod.biweekly => 'biweekly',
    ChartPeriod.monthly => 'monthly',
    ChartPeriod.quarterly => 'quarterly',
    ChartPeriod.yearly => 'yearly',
  };

  String get label => switch (this) {
    ChartPeriod.biweekly => '2 Minggu',
    ChartPeriod.monthly => 'Bulan',
    ChartPeriod.quarterly => 'Kuartal',
    ChartPeriod.yearly => 'Tahun',
  };
}
