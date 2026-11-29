import 'money.dart';

enum AccountKind { asset, liability, equity, income, expense }

enum OperationKind {
  opening,
  income,
  expense,
  transfer,
  adjustment,
  refund,
  saving,
  borrow,
  lend,
  debtPayment,
  loanPayment,
}

class LedgerAccount {
  final String id;
  final String profileId;
  final AccountKind kind;
  final Currency currency;
  const LedgerAccount(this.id, this.profileId, this.kind, this.currency);
}

/// Positive = debit; negative = credit. Native and book amounts are immutable.
class Posting {
  final LedgerAccount account;
  final int minor;
  final int bookMinor;
  final String rateSnapshot;
  Posting(this.account, int native, int book, {this.rateSnapshot = '1/1'})
    : minor = bounded(native),
      bookMinor = bounded(book);
}

class Journal {
  final String profileId;
  final OperationKind kind;
  final List<Posting> entries;
  Journal(this.profileId, this.kind, List<Posting> entries)
    : entries = List.unmodifiable(entries) {
    validate();
  }
  void validate() {
    if (entries.length < 2) {
      throw ArgumentError('At least two postings required');
    }
    var book = BigInt.zero;
    final perCurrency = <String, BigInt>{};
    for (final entry in entries) {
      if (entry.account.profileId != profileId) {
        throw ArgumentError('Profile isolation violation');
      }
      if (entry.minor == 0 && entry.bookMinor == 0) {
        throw ArgumentError('Empty posting');
      }
      if (entry.minor != 0 &&
          entry.bookMinor != 0 &&
          entry.minor.sign != entry.bookMinor.sign) {
        throw ArgumentError('Posting sign mismatch');
      }
      book += BigInt.from(entry.bookMinor);
      perCurrency.update(
        entry.account.currency.code,
        (v) => v + BigInt.from(entry.minor),
        ifAbsent: () => BigInt.from(entry.minor),
      );
    }
    if (book != BigInt.zero ||
        perCurrency.values.any((v) => v != BigInt.zero)) {
      throw ArgumentError('Unbalanced journal');
    }
  }
}

class LedgerEngine {
  const LedgerEngine();

  Journal pair(
    OperationKind kind,
    LedgerAccount debit,
    LedgerAccount credit,
    int minor,
    int bookMinor, {
    String rate = '1/1',
  }) {
    if (minor <= 0 || bookMinor < 0) {
      throw ArgumentError('A positive amount is required');
    }
    if (debit.currency.code != credit.currency.code) {
      throw ArgumentError('Use an FX transfer');
    }
    return Journal(debit.profileId, kind, [
      Posting(debit, minor, bookMinor, rateSnapshot: rate),
      Posting(credit, -minor, -bookMinor, rateSnapshot: rate),
    ]);
  }

  Journal transfer({
    required LedgerAccount source,
    required LedgerAccount target,
    required int sentMinor,
    required int receivedMinor,
    required int bookMinor,
    int? targetBookMinor,
    required LedgerAccount sourceClearing,
    required LedgerAccount targetClearing,
    int feeMinor = 0,
    int feeBookMinor = 0,
    LedgerAccount? feeAccount,
    String sourceRate = '1/1',
    String targetRate = '1/1',
    bool saving = false,
  }) {
    if (source.id == target.id ||
        sentMinor <= 0 ||
        receivedMinor <= 0 ||
        feeMinor < 0 ||
        feeBookMinor < 0 ||
        bookMinor < 0 ||
        (targetBookMinor != null && targetBookMinor < 0)) {
      throw ArgumentError('Invalid transfer');
    }
    if (source.currency.code == target.currency.code &&
        sentMinor != receivedMinor) {
      throw ArgumentError('Same-currency transfer amounts must match');
    }
    final entries = <Posting>[
      Posting(source, -sentMinor, -bookMinor, rateSnapshot: sourceRate),
      Posting(
        target,
        receivedMinor,
        targetBookMinor ?? bookMinor,
        rateSnapshot: targetRate,
      ),
    ];
    if (source.currency.code != target.currency.code) {
      if (sourceClearing.currency.code != source.currency.code ||
          targetClearing.currency.code != target.currency.code) {
        throw ArgumentError('Clearing currency mismatch');
      }
      entries.addAll([
        Posting(sourceClearing, sentMinor, bookMinor, rateSnapshot: sourceRate),
        Posting(
          targetClearing,
          -receivedMinor,
          -(targetBookMinor ?? bookMinor),
          rateSnapshot: targetRate,
        ),
      ]);
    }
    if (feeMinor > 0) {
      if (feeAccount == null ||
          feeAccount.currency.code != source.currency.code ||
          feeAccount.kind != AccountKind.expense) {
        throw ArgumentError('Fee account required');
      }
      entries.addAll([
        Posting(feeAccount, feeMinor, feeBookMinor, rateSnapshot: sourceRate),
        Posting(source, -feeMinor, -feeBookMinor, rateSnapshot: sourceRate),
      ]);
    }
    return Journal(
      source.profileId,
      saving ? OperationKind.saving : OperationKind.transfer,
      entries,
    );
  }

  Journal splitExpense(
    LedgerAccount wallet,
    Map<LedgerAccount, int> splits,
    DecimalRatio bookRate,
    Currency base,
  ) {
    if (splits.isEmpty || splits.values.any((v) => v <= 0)) {
      throw ArgumentError('Invalid splits');
    }
    final total = splits.values.fold(0, (a, b) => bounded(a + b));
    final totalBook =
        Money(total, wallet.currency).convert(base, bookRate).minor;
    var assignedBook = 0;
    final entries = <Posting>[];
    var index = 0;
    for (final split in splits.entries) {
      if (split.key.kind != AccountKind.expense ||
          split.key.currency.code != wallet.currency.code) {
        throw ArgumentError('Invalid expense account');
      }
      final book =
          ++index == splits.length
              ? totalBook - assignedBook
              : Money(
                split.value,
                wallet.currency,
              ).convert(base, bookRate).minor;
      assignedBook += book;
      entries.add(
        Posting(split.key, split.value, book, rateSnapshot: bookRate.storage),
      );
    }
    entries.add(
      Posting(wallet, -total, -totalBook, rateSnapshot: bookRate.storage),
    );
    return Journal(wallet.profileId, OperationKind.expense, entries);
  }

  Journal repayment({
    required LedgerAccount wallet,
    required LedgerAccount debt,
    required LedgerAccount interestExpense,
    required int principalMinor,
    int interestMinor = 0,
    required DecimalRatio rate,
    required Currency base,
    required bool borrowed,
    int? outstandingMinor,
  }) {
    if (principalMinor < 0 ||
        interestMinor < 0 ||
        principalMinor + interestMinor <= 0 ||
        (outstandingMinor != null && principalMinor > outstandingMinor)) {
      throw ArgumentError('Invalid debt payment');
    }
    final sign = borrowed ? 1 : -1;
    final principalBook =
        Money(principalMinor, wallet.currency).convert(base, rate).minor;
    final total = bounded(principalMinor + interestMinor);
    final totalBook = Money(total, wallet.currency).convert(base, rate).minor;
    final entries = <Posting>[
      Posting(
        wallet,
        -sign * total,
        -sign * totalBook,
        rateSnapshot: rate.storage,
      ),
    ];
    if (principalMinor > 0) {
      entries.add(
        Posting(
          debt,
          sign * principalMinor,
          sign * principalBook,
          rateSnapshot: rate.storage,
        ),
      );
    }
    if (interestMinor > 0) {
      entries.add(
        Posting(
          interestExpense,
          sign * interestMinor,
          sign * (totalBook - principalBook),
          rateSnapshot: rate.storage,
        ),
      );
    }
    return Journal(wallet.profileId, OperationKind.debtPayment, entries);
  }

  static int balance(Iterable<Posting> entries, String accountId) => entries
      .where((e) => e.account.id == accountId)
      .fold(0, (s, e) => bounded(s + e.minor));
  static int netWorth(Iterable<Posting> entries) => entries.fold(
    0,
    (sum, e) => bounded(
      sum +
          (e.account.kind == AccountKind.asset ||
                  e.account.kind == AccountKind.liability
              ? e.bookMinor
              : 0),
    ),
  );
}
