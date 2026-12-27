import '../../core/constants/islamic_constants.dart';

enum NisabStandardBasis { silver, gold }

enum GoldPurityKarat {
  k24(1.0, '24K (99.9%)'),
  k22(22.0 / 24.0, '22K (91.6%)'),
  k21(21.0 / 24.0, '21K (87.5%)'),
  k18(18.0 / 24.0, '18K (75.0%)');

  final double purityFactor;
  final String label;
  const GoldPurityKarat(this.purityFactor, this.label);
}

enum WeightInputUnit { grams, bhori }

class ZakatCalculationInput {
  final NisabStandardBasis nisabBasis;
  final double goldPricePerGram24k;
  final double silverPricePerGram;

  final double cashOnHandAndBank;
  final double goldWeight;
  final WeightInputUnit goldUnit;
  final GoldPurityKarat goldKarat;
  final double silverWeight;
  final WeightInputUnit silverUnit;
  final double businessInventoryValue;
  final double investmentsAndShares;
  final double receivablesExpected;
  final double immediateDebtsDue;

  const ZakatCalculationInput({
    required this.nisabBasis,
    required this.goldPricePerGram24k,
    required this.silverPricePerGram,
    this.cashOnHandAndBank = 0,
    this.goldWeight = 0,
    this.goldUnit = WeightInputUnit.grams,
    this.goldKarat = GoldPurityKarat.k22,
    this.silverWeight = 0,
    this.silverUnit = WeightInputUnit.grams,
    this.businessInventoryValue = 0,
    this.investmentsAndShares = 0,
    this.receivablesExpected = 0,
    this.immediateDebtsDue = 0,
  });
}

class ZakatCalculationResult {
  final double pureGoldEquivalentGrams;
  final double goldMarketValue;
  final double silverGrams;
  final double silverMarketValue;
  final double totalZakatableAssets;
  final double deductibleDebts;
  final double netZakatableWealth;
  final double goldNisabThreshold;
  final double silverNisabThreshold;
  final double selectedNisabThreshold;
  final bool meetsNisab;
  final double zakatPayable;

  const ZakatCalculationResult({
    required this.pureGoldEquivalentGrams,
    required this.goldMarketValue,
    required this.silverGrams,
    required this.silverMarketValue,
    required this.totalZakatableAssets,
    required this.deductibleDebts,
    required this.netZakatableWealth,
    required this.goldNisabThreshold,
    required this.silverNisabThreshold,
    required this.selectedNisabThreshold,
    required this.meetsNisab,
    required this.zakatPayable,
  });
}

class ZakatEngine {
  static ZakatCalculationResult calculate(ZakatCalculationInput input) {
    final rawGoldGrams = input.goldUnit == WeightInputUnit.bhori
        ? input.goldWeight * IslamicConstants.gramsPerBhori
        : input.goldWeight;
    final pureGoldGrams = rawGoldGrams * input.goldKarat.purityFactor;
    final goldValue = pureGoldGrams * input.goldPricePerGram24k;

    final silverGrams = input.silverUnit == WeightInputUnit.bhori
        ? input.silverWeight * IslamicConstants.gramsPerBhori
        : input.silverWeight;
    final silverValue = silverGrams * input.silverPricePerGram;

    final grossAssets =
        input.cashOnHandAndBank +
        goldValue +
        silverValue +
        input.businessInventoryValue +
        input.investmentsAndShares +
        input.receivablesExpected;

    final netWealth = grossAssets - input.immediateDebtsDue;

    final goldNisab =
        IslamicConstants.classicalGoldNisabGrams * input.goldPricePerGram24k;
    final silverNisab =
        IslamicConstants.classicalSilverNisabGrams * input.silverPricePerGram;

    final activeNisab = input.nisabBasis == NisabStandardBasis.silver
        ? silverNisab
        : goldNisab;

    final meetsNisab = activeNisab > 0 && netWealth >= activeNisab;
    final zakatDue = meetsNisab ? netWealth * IslamicConstants.zakatRate : 0.0;

    return ZakatCalculationResult(
      pureGoldEquivalentGrams: pureGoldGrams,
      goldMarketValue: goldValue,
      silverGrams: silverGrams,
      silverMarketValue: silverValue,
      totalZakatableAssets: grossAssets,
      deductibleDebts: input.immediateDebtsDue,
      netZakatableWealth: netWealth < 0 ? 0 : netWealth,
      goldNisabThreshold: goldNisab,
      silverNisabThreshold: silverNisab,
      selectedNisabThreshold: activeNisab,
      meetsNisab: meetsNisab,
      zakatPayable: zakatDue,
    );
  }
}
