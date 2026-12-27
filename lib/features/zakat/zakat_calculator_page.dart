import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/home_controller.dart';
import '../../core/utils/number_formatter.dart';
import '../../data/engines/zakat_engine.dart';
import '../../theme/app_theme.dart';
import '../settings/settings_controller.dart';

class ZakatCalculatorPage extends StatefulWidget {
  const ZakatCalculatorPage({super.key});

  @override
  State<ZakatCalculatorPage> createState() => _ZakatCalculatorPageState();
}

class _ZakatCalculatorPageState extends State<ZakatCalculatorPage> {
  NisabStandardBasis _basis = NisabStandardBasis.silver;
  WeightInputUnit _goldUnit = WeightInputUnit.bhori;
  GoldPurityKarat _goldKarat = GoldPurityKarat.k22;
  WeightInputUnit _silverUnit = WeightInputUnit.bhori;

  final _goldRateCtrl = TextEditingController();
  final _silverRateCtrl = TextEditingController();
  final _cashCtrl = TextEditingController();
  final _goldWeightCtrl = TextEditingController();
  final _silverWeightCtrl = TextEditingController();
  final _businessCtrl = TextEditingController();
  final _investCtrl = TextEditingController();
  final _receivableCtrl = TextEditingController();
  final _debtCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final snap = Get.find<HomeController>().nisabSnapshot.value;
    if (snap?.goldPricePerGram != null) {
      _goldRateCtrl.text = snap!.goldPricePerGram!.toStringAsFixed(2);
    }
    if (snap?.silverPricePerGram != null) {
      _silverRateCtrl.text = snap!.silverPricePerGram!.toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _goldRateCtrl.dispose();
    _silverRateCtrl.dispose();
    _cashCtrl.dispose();
    _goldWeightCtrl.dispose();
    _silverWeightCtrl.dispose();
    _businessCtrl.dispose();
    _investCtrl.dispose();
    _receivableCtrl.dispose();
    _debtCtrl.dispose();
    super.dispose();
  }

  double _val(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '').trim()) ?? 0.0;

  @override
  Widget build(BuildContext context) {
    final settingsCtrl = Get.find<SettingsController>();
    final homeCtrl = Get.find<HomeController>();

    return Scaffold(
      appBar: AppBar(title: Text('zakat_calculator'.tr)),
      body: Obx(() {
        final lang = settingsCtrl.lang;
        final currency = settingsCtrl.settings.value.currencyCode;
        final snap = homeCtrl.nisabSnapshot.value;

        final result = ZakatEngine.calculate(
          ZakatCalculationInput(
            nisabBasis: _basis,
            goldPricePerGram24k: _val(_goldRateCtrl),
            silverPricePerGram: _val(_silverRateCtrl),
            cashOnHandAndBank: _val(_cashCtrl),
            goldWeight: _val(_goldWeightCtrl),
            goldUnit: _goldUnit,
            goldKarat: _goldKarat,
            silverWeight: _val(_silverWeightCtrl),
            silverUnit: _silverUnit,
            businessInventoryValue: _val(_businessCtrl),
            investmentsAndShares: _val(_investCtrl),
            receivablesExpected: _val(_receivableCtrl),
            immediateDebtsDue: _val(_debtCtrl),
          ),
        );

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Result Banner Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [AppTheme.emeraldDeep, AppTheme.emeraldPrimary],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'zakat_payable'.tr,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    NumberFormatter.formatCurrency(
                      result.zakatPayable,
                      currencyCode: currency,
                      localeCode: lang,
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'net_zakatable'.tr,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        NumberFormatter.formatCurrency(
                          result.netZakatableWealth,
                          currencyCode: currency,
                          localeCode: lang,
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'active_nisab'.tr,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        NumberFormatter.formatCurrency(
                          result.selectedNisabThreshold,
                          currencyCode: currency,
                          localeCode: lang,
                        ),
                        style: const TextStyle(
                          color: AppTheme.warmGold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      result.meetsNisab ? 'above_nisab'.tr : 'below_nisab'.tr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Nisab Basis & Metal Market Prices
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'nisab_basis'.tr,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    RadioGroup<NisabStandardBasis>(
                      groupValue: _basis,
                      onChanged: (v) {
                        if (v != null) setState(() => _basis = v);
                      },
                      child: Column(
                        children: [
                          RadioListTile<NisabStandardBasis>(
                            contentPadding: EdgeInsets.zero,
                            value: NisabStandardBasis.silver,
                            title: Text('silver_recommended'.tr),
                          ),
                          RadioListTile<NisabStandardBasis>(
                            contentPadding: EdgeInsets.zero,
                            value: NisabStandardBasis.gold,
                            title: Text('gold_standard'.tr),
                          ),
                        ],
                      ),
                    ),
                    const Divider(),
                    Text(
                      '${'metal_rates_per_gram'.tr} ($currency)',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (snap?.updatedAt != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${'market_updated_at'.tr} ${DateFormat.yMMMd().add_jm().format(snap!.updatedAt!.toLocal())}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _numField(
                            _goldRateCtrl,
                            'gold_24k_per_gram'.tr,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _numField(_silverRateCtrl, 'silver_per_gram'.tr),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Assets & Liabilities
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _numField(_cashCtrl, '${'cash_and_bank'.tr} ($currency)'),
                    const SizedBox(height: 12),

                    // Gold input with Gram / Bhori & Karat
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: _numField(_goldWeightCtrl, 'gold_holdings'.tr),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<WeightInputUnit>(
                            initialValue: _goldUnit,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: [
                              DropdownMenuItem(
                                value: WeightInputUnit.bhori,
                                child: Text(lang == 'bn' ? 'ভরি' : 'Bhori'),
                              ),
                              DropdownMenuItem(
                                value: WeightInputUnit.grams,
                                child: Text(lang == 'bn' ? 'গ্রাম' : 'Grams'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => _goldUnit = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<GoldPurityKarat>(
                            initialValue: _goldKarat,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: GoldPurityKarat.values
                                .map(
                                  (k) => DropdownMenuItem(
                                    value: k,
                                    child: Text(k.name.toUpperCase()),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _goldKarat = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Silver input with Gram / Bhori
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: _numField(
                            _silverWeightCtrl,
                            'silver_holdings'.tr,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<WeightInputUnit>(
                            initialValue: _silverUnit,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: [
                              DropdownMenuItem(
                                value: WeightInputUnit.bhori,
                                child: Text(lang == 'bn' ? 'ভরি' : 'Bhori'),
                              ),
                              DropdownMenuItem(
                                value: WeightInputUnit.grams,
                                child: Text(lang == 'bn' ? 'গ্রাম' : 'Grams'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => _silverUnit = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _numField(
                      _businessCtrl,
                      '${'business_stock'.tr} ($currency)',
                    ),
                    const SizedBox(height: 12),
                    _numField(_investCtrl, '${'investments'.tr} ($currency)'),
                    const SizedBox(height: 12),
                    _numField(
                      _receivableCtrl,
                      '${'receivables'.tr} ($currency)',
                    ),
                    const Divider(height: 24),
                    _numField(_debtCtrl, '${'debts_due'.tr} ($currency)'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.grey.withValues(alpha: 0.10),
              ),
              child: Text(
                'zakat_scholar_disclaimer'.tr,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 24),
          ],
        );
      }),
    );
  }

  Widget _numField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
