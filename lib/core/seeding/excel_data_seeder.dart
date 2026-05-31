import 'package:shared_preferences/shared_preferences.dart';

import '../../features/lookups/data/models/account_ob.dart';
import '../../features/lookups/data/models/company_ob.dart';
import '../../features/lookups/data/models/currency_ob.dart';
import '../../features/transactions/data/models/transaction_ob.dart';
import '../../features/transfers/data/models/transfer_ob.dart';
import '../../features/ziad_cards/data/models/ziad_card_ob.dart';
import '../../objectbox/objectbox_store.dart';

const _importKey = 'excel_import_done_v1';

class ExcelDataSeeder {
  final ObjectBoxStore _store;
  final SharedPreferences _prefs;

  ExcelDataSeeder(this._store, this._prefs);

  bool isImportDone() => _prefs.getBool(_importKey) ?? false;

  Future<int> importAll() async {
    final companyBox = _store.box<CompanyOb>();
    final accountBox = _store.box<AccountOb>();
    final currencyBox = _store.box<CurrencyOb>();
    final txBox = _store.box<TransactionOb>();
    final transferBox = _store.box<TransferOb>();
    final ziadBox = _store.box<ZiadCardOb>();

    // Build lookup maps: name → id
    final companies = {for (final c in companyBox.getAll()) c.name: c.id};
    final accounts = {for (final a in accountBox.getAll()) a.name: a.id};
    final currencies = {for (final c in currencyBox.getAll()) c.name: c.id};

    final shekelId = currencies['شيكل'] ?? 1;

    int count = 0;

    // ── Transactions ─────────────────────────────────────────────────────────
    for (final r in _transactions) {
      final companyId = companies[r['company']] ?? 0;
      final accountId = accounts[r['account']] ?? 0;
      if (companyId == 0 || accountId == 0) continue;
      txBox.put(TransactionOb(
        date: DateTime.parse(r['date']!),
        companyId: companyId,
        accountId: accountId,
        type: r['type']!,
        amount: double.parse(r['amount']!),
        currencyId: shekelId,
        description: r['description'] ?? '',
        note: r['note'] ?? '',
      ));
      count++;
    }

    // ── Ziad Cards ────────────────────────────────────────────────────────────
    for (final r in _ziadCards) {
      final companyId = companies[r['company']] ?? 0;
      final accountId = accounts[r['account']] ?? 0;
      if (companyId == 0 || accountId == 0) continue;
      ziadBox.put(ZiadCardOb(
        date: DateTime.parse(r['date']!),
        companyId: companyId,
        accountId: accountId,
        amount: double.parse(r['amount']!),
        currencyId: shekelId,
        description: r['description'] ?? '',
        note: r['note'] ?? '',
      ));
      count++;
    }

    // ── Transfers ─────────────────────────────────────────────────────────────
    for (final r in _transfers) {
      final fromCompanyId = companies[r['from_company']] ?? 0;
      final accountId = accounts[r['account']] ?? 0;
      if (fromCompanyId == 0 || accountId == 0) continue;
      transferBox.put(TransferOb(
        dateTime: DateTime.parse(r['date']!),
        fromCompanyId: fromCompanyId,
        amount: double.parse(r['amount']!),
        currencyId: shekelId,
        accountId: accountId,
        description: r['description'] ?? '',
        purpose: r['purpose'] ?? '',
        status: r['status']!,
      ));
      count++;
    }

    await _prefs.setBool(_importKey, true);
    return count;
  }

  Future<void> resetImportFlag() async {
    await _prefs.remove(_importKey);
  }
}

// ── Raw Excel data ────────────────────────────────────────────────────────────

const _transactions = [
  {'date': '2026-03-07', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '1800.0', 'description': 'دفعة من طارق', 'note': 'دفعة من طارق'},
  {'date': '2026-03-11', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '1800.0', 'description': 'دفعة من طارق', 'note': 'دفعة من طارق'},
  {'date': '2026-03-11', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'مصروف', 'amount': '1000.0', 'description': 'سداد دين راوترات محمود الحجار', 'note': 'سداد دين راوترات محمود الحجار'},
  {'date': '2026-03-13', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'مصروف', 'amount': '1200.0', 'description': 'حق الراوترات من صندوق الشبكة حوالة لتامر', 'note': 'حق الراوترات من صندوق الشبكة حوالة لتامر'},
  {'date': '2026-03-13', 'company': 'شبكة سوفت الشمال', 'account': 'نقد يد', 'type': 'مصروف', 'amount': '1800.0', 'description': 'حق الراوترات من صندوق الشبكة نقداً لتامر', 'note': 'حق الراوترات من صندوق الشبكة نقداً لتامر'},
  {'date': '2026-03-14', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '500.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-03-15', 'company': 'شبكة سوفت الجنوب', 'account': 'توفير بنك فلسطين', 'type': 'دخل', 'amount': '500.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-03-17', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '400.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-03-19', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '800.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-03-21', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '400.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-03-21', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '3600.0', 'description': 'دفعتين بطاقات من طارق | المبلغ الواصل 3800  منها 3600 بطاقات', 'note': 'دفعتين بطاقات من طارق | المبلغ الواصل 3800  منها 3600 بطاقات و 200 شيكل دين على المحل شخصي'},
  {'date': '2026-03-23', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'مصروف', 'amount': '500.0', 'description': 'قبضة عامل يوسف', 'note': 'قبضة عامل يوسف'},
  {'date': '2026-03-31', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '1800.0', 'description': 'دفعة من طارق', 'note': 'دفعة من طارق'},
  {'date': '2026-04-01', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'مصروف', 'amount': '533.0', 'description': 'مصاريف متفرقة', 'note': 'مصاريف متفرقة'},
  {'date': '2026-04-04', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '1800.0', 'description': 'دفعة من طارق', 'note': 'دفعة من طارق'},
  {'date': '2026-04-09', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '900.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-04-10', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'مصروف', 'amount': '567.0', 'description': 'قبضة عامل يوسف', 'note': 'قبضة عامل يوسف'},
  {'date': '2026-04-11', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '200.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-04-11', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '1800.0', 'description': 'دفعة من طارق', 'note': 'دفعة من طارق'},
  {'date': '2026-04-14', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'مصروف', 'amount': '20.0', 'description': 'تصليح ترنسات راوترات', 'note': 'تصليح ترنسات راوترات'},
  {'date': '2026-04-16', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '500.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-04-17', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '1800.0', 'description': 'دفعة من طارق', 'note': 'دفعة من طارق'},
  {'date': '2026-04-19', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'مصروف', 'amount': '200.0', 'description': 'حق لفة سلك', 'note': 'حق لفة سلك'},
  {'date': '2026-04-20', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'مصروف', 'amount': '400.0', 'description': 'قبضة عامل يوسف', 'note': 'قبضة عامل يوسف'},
  {'date': '2026-04-22', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '1400.0', 'description': 'دفعة من سامر', 'note': 'دفعة من سامر'},
  {'date': '2026-04-26', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '600.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-04-30', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '5400.0', 'description': 'دفعة من طارق', 'note': 'دفعة من طارق'},
  {'date': '2026-05-01', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '800.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-04', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '400.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-04', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '3600.0', 'description': 'دفعة من طارق', 'note': 'دفعة من طارق'},
  {'date': '2026-05-05', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '400.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-05', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'مصروف', 'amount': '1332.0', 'description': 'سداد دين راوترات محمود الحجار', 'note': 'سداد دين راوترات محمود الحجار'},
  {'date': '2026-05-05', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'مصروف', 'amount': '680.0', 'description': 'قبضة عامل يوسف', 'note': 'قبضة عامل يوسف'},
  {'date': '2026-05-08', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '400.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-09', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '150.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-13', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '900.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-16', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '400.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-17', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '200.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-17', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '200.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-18', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '400.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-18', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '100.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-19', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '300.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-21', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '500.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-21', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'مصروف', 'amount': '37.0', 'description': 'رصيد جوال', 'note': 'رصيد جوال'},
  {'date': '2026-05-21', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'مصروف', 'amount': '250.0', 'description': 'معدات', 'note': 'حق لفة سلك و سويتش'},
  {'date': '2026-05-21', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '15.0', 'description': 'دفعة من سامر', 'note': 'تدقيق حسابات و تصحيح'},
  {'date': '2026-05-23', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '400.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-23', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '150.0', 'description': 'دفعة من سالم', 'note': 'دفعة من سالم'},
  {'date': '2026-05-25', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'مصروف', 'amount': '500.0', 'description': 'قبضة عامل يوسف', 'note': 'قبضة'},
  {'date': '2026-05-25', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'مصروف', 'amount': '500.0', 'description': 'قبضة عامل عبد الرحمن', 'note': 'قبضة'},
  {'date': '2026-05-25', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'type': 'دخل', 'amount': '6300.0', 'description': 'دفعة من طارق', 'note': 'دفعة من طارق دفعة قبل العيد'},
];

const _ziadCards = [
  {'date': '2026-03-07', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'amount': '2000.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-03-14', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'amount': '500.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-03-17', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'amount': '2000.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-03-18', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'amount': '1000.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-03-25', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'amount': '2000.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-04-04', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'amount': '1000.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-04-04', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'amount': '2000.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-04-16', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'amount': '1000.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-04-16', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'amount': '500.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-04-23', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'amount': '1000.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-04-23', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'amount': '500.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-04-28', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'amount': '1000.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-04-28', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'amount': '500.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-04-30', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'amount': '1000.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-05-04', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'amount': '1000.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-05-04', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'amount': '1000.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-05-10', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'amount': '3000.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-05-10', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'amount': '500.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-05-16', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'amount': '500.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-05-21', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'amount': '500.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-05-23', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'amount': '500.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-05-25', 'company': 'شبكة سوفت الشمال', 'account': 'جوال باي تاجر', 'amount': '3000.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
  {'date': '2026-05-25', 'company': 'شبكة سوفت الجنوب', 'account': 'جوال باي تاجر', 'amount': '1500.0', 'description': 'بطاقات شركة زياد مرتجى', 'note': 'بطاقات شركة زياد مرتجى'},
];

const _transfers = [
  {'date': '2026-05-05T00:00', 'from_company': 'شبكة سوفت الشمال', 'amount': '3600.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من طارق', 'purpose': 'دفعة بطاقات من طارق', 'status': 'تم التحويل'},
  {'date': '2026-05-04T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '400.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من سالم', 'purpose': 'دفعة بطاقات من سالم', 'status': 'تم التحويل'},
  {'date': '2026-05-05T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '400.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من سالم', 'purpose': 'دفعة بطاقات من سالم', 'status': 'تم التحويل'},
  {'date': '2026-05-08T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '400.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من سالم', 'purpose': 'دفعة بطاقات من سالم', 'status': 'تم التحويل'},
  {'date': '2026-05-09T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '150.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من سالم', 'purpose': 'دفعة بطاقات من سالم', 'status': 'تم التحويل'},
  {'date': '2026-05-10T00:00', 'from_company': 'شبكة سوفت الشمال', 'amount': '1800.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من طارق', 'purpose': 'دفعة بطاقات من طارق', 'status': 'تم التحويل'},
  {'date': '2026-05-10T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '400.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من سالم', 'purpose': 'دفعة بطاقات من سالم', 'status': 'تم التحويل'},
  {'date': '2026-05-13T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '500.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من سالم', 'purpose': 'دفعة بطاقات من سالم', 'status': 'تم التحويل'},
  {'date': '2026-05-13T00:00', 'from_company': 'شبكة سوفت الشمال', 'amount': '1800.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من طارق', 'purpose': 'دفعة بطاقات من طارق', 'status': 'تم التحويل'},
  {'date': '2026-05-13T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '400.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من سالم', 'purpose': 'دفعة بطاقات من سالم 8 ساعات', 'status': 'تم التحويل'},
  {'date': '2026-05-15T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '400.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من سالم', 'purpose': 'دفعة بطاقات من سالم 8 ساعات', 'status': 'تم التحويل'},
  {'date': '2026-05-16T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '400.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من سالم', 'purpose': 'دفعة بطاقات من سالم', 'status': 'تم التحويل'},
  {'date': '2026-05-16T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '100.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من سالم', 'purpose': 'دفعة بطاقات من سالم', 'status': 'تم التحويل'},
  {'date': '2026-05-17T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '200.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من سالم', 'purpose': 'دفعة بطاقات من سالم', 'status': 'تم التحويل'},
  {'date': '2026-05-17T00:00', 'from_company': 'شبكة سوفت الشمال', 'amount': '1800.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من طارق', 'purpose': 'دفعة بطاقات من طارق', 'status': 'تم التحويل'},
  {'date': '2026-05-18T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '100.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من سالم', 'purpose': '50 بطاقة نت 10 ساعات', 'status': 'تم التحويل'},
  {'date': '2026-05-20T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '300.0', 'account': 'جوال باي تاجر', 'description': '', 'purpose': '50 - 10 ساعات و 100 - ساعتين', 'status': 'تم التحويل'},
  {'date': '2026-05-21T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '200.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من سالم', 'purpose': '100 - 10 ساعات', 'status': 'تم التحويل'},
  {'date': '2026-05-23T00:00', 'from_company': 'شبكة سوفت الشمال', 'amount': '900.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من طارق', 'purpose': '500 بطاقة 10 ساعات', 'status': 'تم التحويل'},
  {'date': '2026-05-23T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '400.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من سالم', 'purpose': '200 بطاقة ساعتين', 'status': 'تم التحويل'},
  {'date': '2026-05-25T00:00', 'from_company': 'شبكة سوفت الجنوب', 'amount': '300.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات سالم', 'purpose': '100 بطاقة ساعتين و 50 عشر ساعات', 'status': 'تم التحويل'},
  {'date': '2026-05-25T00:00', 'from_company': 'شبكة سوفت الشمال', 'amount': '1800.0', 'account': 'جوال باي تاجر', 'description': 'دفعة بطاقات من طارق', 'purpose': '1000 بطاقة 10 ساعات', 'status': 'لم يتم التحويل'},
];
