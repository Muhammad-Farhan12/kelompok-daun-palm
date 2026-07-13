import 'package:flutter/material.dart';
import '../models/period_bucket.dart';
import '../services/api_service.dart';
import '../utils/chart_period.dart';
import 'harga_bucket_chart.dart';
import 'panen_chart.dart';

class DashboardChartTabs extends StatefulWidget {
  const DashboardChartTabs({super.key});

  @override
  State<DashboardChartTabs> createState() => _DashboardChartTabsState();
}

class _DashboardChartTabsState extends State<DashboardChartTabs>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  ChartPeriod _period = ChartPeriod.monthly;

  List<HargaBucket> _hargaBuckets = [];
  List<PanenBucket> _panenBuckets = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        ApiService.getPriceSummary(_period.apiValue),
        ApiService.getHarvestSummary(_period.apiValue),
      ]);
      final hargaJson = results[0]['buckets'] as List<dynamic>;
      final panenJson = results[1]['buckets'] as List<dynamic>;
      if (!mounted) return;
      setState(() {
        _hargaBuckets = hargaJson.map((e) => HargaBucket.fromJson(e)).toList();
        _panenBuckets = panenJson.map((e) => PanenBucket.fromJson(e)).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  void _onPeriodChanged(ChartPeriod p) {
    if (p == _period) return;
    setState(() { _period = p; });
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          TabBar(
            controller: _tabController,
            labelColor: const Color(0xFF2E7D32),
            unselectedLabelColor: Colors.grey,
            indicatorColor: const Color(0xFF2E7D32),
            tabs: const [
              Tab(text: 'Harga'),
              Tab(text: 'Hasil Panen'),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: ChartPeriod.values.map((p) {
                final selected = p == _period;
                return ChoiceChip(
                  label: Text(p.label, style: const TextStyle(fontSize: 12)),
                  selected: selected,
                  selectedColor: Colors.green[100],
                  onSelected: (_) => _onPeriodChanged(p),
                );
              }).toList(),
            ),
          ),
          SizedBox(
            height: 260,
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)))
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                            const SizedBox(height: 8),
                            TextButton(onPressed: _loadData, child: const Text('Coba Lagi')),
                          ],
                        ),
                      )
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                            child: HargaBucketChart(buckets: _hargaBuckets),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                            child: PanenChart(buckets: _panenBuckets),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
