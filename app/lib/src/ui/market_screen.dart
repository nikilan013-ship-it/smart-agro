import 'package:material_ui/material_ui.dart';

import '../market/market_calc.dart';
import '../strings.dart';
import 'theme.dart';

/// P7 exhibition cut: owner-entered local price (no made-up prices),
/// profit/loss with a what-if slider, and the TNAU harvest planner.
class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key, this.today});
  final DateTime? today; // tests pin the date
  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  final _price = TextEditingController();
  final _yield = TextEditingController();
  final _cost = TextEditingController();
  double _whatIf = 0;
  DateTime? _planted;
  DateTime? get planted => _planted; // tests
  set planted(DateTime? d) => setState(() => _planted = d); // tests
  int _taps = 0;
  int _lastTap = 0;

  double? _n(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', ''));

  @override
  void dispose() {
    _price.dispose();
    _yield.dispose();
    _cost.dispose();
    super.dispose();
  }

  String _rs(double v) => '₹${v.toStringAsFixed(0)}';
  String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AgroColors.of(context);
    final today = widget.today ?? DateTime.now();
    final now = profit(pricePerKg: _n(_price), yieldKg: _n(_yield), cost: _n(_cost));
    final whatIf = profit(
      pricePerKg: _n(_price),
      yieldKg: _n(_yield),
      cost: _n(_cost),
      priceChangePct: _whatIf,
    );
    final be = breakEvenPrice(yieldKg: _n(_yield), cost: _n(_cost));
    final plan = harvestPlan(_planted, today);
    const num = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

    Widget field(TextEditingController ctl, String label, String hint) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(labelText: label, hintText: hint),
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ---- harvest planner ----
        // Owner request: tap the heading 3 times to reset the harvest plan.
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            final n = DateTime.now().millisecondsSinceEpoch;
            _taps = n - _lastTap < 800 ? _taps + 1 : 1;
            _lastTap = n;
            if (_taps >= 3 && _planted != null) {
              _taps = 0;
              setState(() => _planted = null);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.mkHarvestReset)));
            }
          },
          child: Text(
            s.mkHarvest,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _planted ?? today,
                      firstDate: DateTime(today.year - 3),
                      lastDate: today,
                    );
                    if (d != null) setState(() => _planted = d);
                  },
                  icon: const Icon(Icons.event_outlined),
                  label: Text(_planted == null ? s.mkPickPlanted : s.mkPlanted(_date(_planted!))),
                ),
                const SizedBox(height: 12),
                if (plan == null)
                  Text(s.mkHarvestHint, style: TextStyle(color: c.muted))
                else ...[
                  Text(
                    s.mkNextHarvest(plan.harvestNumber, _date(plan.nextHarvest)),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    plan.daysLeft == 0 ? s.mkToday : s.mkDaysLeft(plan.daysLeft, plan.ageDays),
                    style: TextStyle(color: c.muted),
                  ),
                ],
                const SizedBox(height: 8),
                Text(s.mkHarvestNote, style: TextStyle(color: c.muted, fontSize: 12)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        // ---- profit / loss ----
        Text(
          s.mkProfit,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                field(_price, s.mkPrice, s.mkPriceHint),
                field(_yield, s.mkYield, '5'),
                field(_cost, s.mkCost, '300'),
                if (now == null)
                  Text(s.mkFillIn, style: TextStyle(color: c.muted))
                else ...[
                  _Row(s.mkRevenue, _rs(now.revenue), num),
                  _Row(s.mkCostTotal, _rs(now.cost), num),
                  const Divider(),
                  _Row(
                    now.isLoss ? s.mkLoss : s.mkProfitWord,
                    _rs(now.profit.abs()),
                    num.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                      color: now.isLoss ? c.bad : c.good,
                    ),
                  ),
                  if (be != null) ...[
                    const SizedBox(height: 4),
                    Text(s.mkBreakEven(_rs(be)), style: TextStyle(color: c.muted)),
                  ],
                  const SizedBox(height: 16),
                  Text(s.mkWhatIf(_whatIf.round())),
                  Slider(
                    value: _whatIf,
                    min: -50,
                    max: 50,
                    divisions: 20,
                    label: '${_whatIf.round()}%',
                    onChanged: (v) => setState(() => _whatIf = v),
                  ),
                  if (whatIf != null)
                    _Row(
                      whatIf.isLoss ? s.mkLoss : s.mkProfitWord,
                      _rs(whatIf.profit.abs()),
                      num.copyWith(fontWeight: FontWeight.w500, color: whatIf.isLoss ? c.bad : c.good),
                    ),
                ],
                const SizedBox(height: 12),
                Text(s.mkPriceNote, style: TextStyle(color: c.muted, fontSize: 12)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, this.style);
  final String label;
  final String value;
  final TextStyle style;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 8),
        // break-ui: big amounts at 200 % text shrink to fit, never cut.
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(value, style: style),
          ),
        ),
      ],
    ),
  );
}
