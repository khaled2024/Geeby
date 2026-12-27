import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'geeby_database.g.dart';

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  RealColumn get amount => real()();
  TextColumn get currency => text().withDefault(const Constant('EGP'))();
  // 0 = expense, 1 = income, 2 = selfTransfer
  IntColumn get direction => integer()();
  // 'confirmed' or 'needs_review'
  TextColumn get status => text().withDefault(const Constant('confirmed'))();
  TextColumn get sourceName => text()();
  TextColumn get secondarySourceName => text().nullable()();
  TextColumn get merchantOrRecipient => text().nullable()();
  TextColumn get categoryId => text().withDefault(const Constant('other'))();
  TextColumn get accountLast4 => text().nullable()();
  TextColumn get rawText => text().withDefault(const Constant(''))();
  RealColumn get confidence => real().withDefault(const Constant(1.0))();
  DateTimeColumn get timestamp => dateTime()();
  TextColumn get note => text().nullable()();
  TextColumn get deduplicationHash => text().nullable()();
}

class UserAccounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get bankName => text()();
  TextColumn get identifier => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class MerchantRules extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get keyword => text().unique()();
  TextColumn get categoryId => text()();
  BoolColumn get isSelfTransfer =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class CategoryBudgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get categoryId => text().unique()();
  RealColumn get monthlyLimit => real()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Monthly fixed commitments: ValU, Credit Card installments, Subscriptions, Rent.
class RecurringItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  RealColumn get amount => real()();
  // 1..28 day of month due
  IntColumn get dueDay => integer()();
  // 'installment', 'subscription', 'bill'
  TextColumn get kind => text().withDefault(const Constant('installment'))();
  TextColumn get provider => text().withDefault(const Constant('ValU'))();
  BoolColumn get paidThisCycle =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Friends split / "ليك وعليك" tracking.
class DebtItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get personName => text()();
  RealColumn get amount => real()();
  // true = owed TO me (ليك), false = I owe them (عليك)
  BoolColumn get isOwedToMe => boolean().withDefault(const Constant(true))();
  TextColumn get reason => text().withDefault(const Constant(''))();
  BoolColumn get isSettled => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Savings Goals & Egyptian Gam3eya tracking.
class SavingsGoals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  RealColumn get targetAmount => real()();
  RealColumn get savedAmount => real().withDefault(const Constant(0.0))();
  // 'goal' or 'gam3eya'
  TextColumn get kind => text().withDefault(const Constant('goal'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(
  tables: [
    Transactions,
    UserAccounts,
    MerchantRules,
    CategoryBudgets,
    RecurringItems,
    DebtItems,
    SavingsGoals,
  ],
)
class GeebyDatabase extends _$GeebyDatabase {
  GeebyDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(recurringItems);
            await m.createTable(debtItems);
            await m.createTable(savingsGoals);
          }
          if (from < 3) {
            await m.addColumn(transactions, transactions.deduplicationHash);
          }
        },
      );

  // Transactions queries
  Stream<List<Transaction>> watchAllTransactions() {
    return (select(transactions)
          ..orderBy([(t) => OrderingTerm.desc(t.timestamp)]))
        .watch();
  }

  Future<List<Transaction>> getAllTransactions() =>
      (select(transactions)..orderBy([(t) => OrderingTerm.desc(t.timestamp)]))
          .get();

  Future<List<Transaction>> findPotentialDuplicates({
    required double amount,
    required int direction,
    required DateTime timestamp,
    Duration window = const Duration(minutes: 3),
  }) {
    final start = timestamp.subtract(window);
    final end = timestamp.add(window);
    return (select(transactions)
          ..where((t) =>
              t.amount.equals(amount) &
              t.direction.equals(direction) &
              t.timestamp.isBiggerOrEqualValue(start) &
              t.timestamp.isSmallerOrEqualValue(end)))
        .get();
  }

  Future<Transaction?> findByDeduplicationHash(String hash) {
    return (select(transactions)
          ..where((t) => t.deduplicationHash.equals(hash))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<int> insertTransaction(TransactionsCompanion entry) =>
      into(transactions).insert(entry);

  Future<bool> updateTransactionRow(TransactionsCompanion entry) =>
      (update(transactions)..where((t) => t.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);

  Future<int> deleteTransactionById(int id) =>
      (delete(transactions)..where((t) => t.id.equals(id))).go();

  // User accounts
  Stream<List<UserAccount>> watchUserAccounts() => select(userAccounts).watch();
  Future<List<UserAccount>> getUserAccounts() => select(userAccounts).get();
  Future<int> addUserAccount(UserAccountsCompanion entry) =>
      into(userAccounts).insert(entry);
  Future<bool> updateUserAccount(UserAccountsCompanion entry) =>
      (update(userAccounts)..where((a) => a.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);
  Future<int> deleteUserAccount(int id) =>
      (delete(userAccounts)..where((a) => a.id.equals(id))).go();

  // Learned merchant rules
  Stream<List<MerchantRule>> watchMerchantRules() =>
      select(merchantRules).watch();
  Future<List<MerchantRule>> getMerchantRules() => select(merchantRules).get();
  Future<void> upsertMerchantRule({
    required String keyword,
    required String categoryId,
    bool isSelfTransfer = false,
  }) async {
    await into(merchantRules).insertOnConflictUpdate(
      MerchantRulesCompanion.insert(
        keyword: keyword.trim().toLowerCase(),
        categoryId: categoryId,
        isSelfTransfer: Value(isSelfTransfer),
      ),
    );
  }

  Future<int> deleteMerchantRule(int id) =>
      (delete(merchantRules)..where((r) => r.id.equals(id))).go();

  // Category budgets
  Stream<List<CategoryBudget>> watchBudgets() => select(categoryBudgets).watch();
  Future<void> upsertBudget(String categoryId, double limit) async {
    await into(categoryBudgets).insertOnConflictUpdate(
      CategoryBudgetsCompanion.insert(
        categoryId: categoryId,
        monthlyLimit: limit,
      ),
    );
  }

  Future<int> deleteBudget(String categoryId) =>
      (delete(categoryBudgets)..where((b) => b.categoryId.equals(categoryId)))
          .go();

  // Recurring commitments
  Stream<List<RecurringItem>> watchRecurringItems() =>
      (select(recurringItems)..orderBy([(r) => OrderingTerm.asc(r.dueDay)]))
          .watch();
  Future<int> addRecurringItem(RecurringItemsCompanion entry) =>
      into(recurringItems).insert(entry);
  Future<bool> updateRecurringItem(RecurringItemsCompanion entry) =>
      (update(recurringItems)..where((r) => r.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);
  Future<void> toggleRecurringPaid(int id, bool paid) =>
      (update(recurringItems)..where((r) => r.id.equals(id)))
          .write(RecurringItemsCompanion(paidThisCycle: Value(paid)));
  Future<void> resetAllRecurringPaid() => update(recurringItems)
      .write(const RecurringItemsCompanion(paidThisCycle: Value(false)));
  Future<int> deleteRecurringItem(int id) =>
      (delete(recurringItems)..where((r) => r.id.equals(id))).go();

  // Debts & Split
  Stream<List<DebtItem>> watchDebtItems() =>
      (select(debtItems)..orderBy([(d) => OrderingTerm.desc(d.createdAt)]))
          .watch();
  Future<int> addDebtItem(DebtItemsCompanion entry) =>
      into(debtItems).insert(entry);
  Future<bool> updateDebtItem(DebtItemsCompanion entry) =>
      (update(debtItems)..where((d) => d.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);
  Future<void> settleDebtItem(int id, bool settled) =>
      (update(debtItems)..where((d) => d.id.equals(id)))
          .write(DebtItemsCompanion(isSettled: Value(settled)));
  Future<int> deleteDebtItem(int id) =>
      (delete(debtItems)..where((d) => d.id.equals(id))).go();

  // Savings Goals & Gam3eya
  Stream<List<SavingsGoal>> watchSavingsGoals() =>
      (select(savingsGoals)..orderBy([(g) => OrderingTerm.desc(g.createdAt)]))
          .watch();
  Future<int> addSavingsGoal(SavingsGoalsCompanion entry) =>
      into(savingsGoals).insert(entry);
  Future<bool> updateSavingsGoal(SavingsGoalsCompanion entry) =>
      (update(savingsGoals)..where((g) => g.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);
  Future<void> updateGoalSavedAmount(int id, double newSaved) =>
      (update(savingsGoals)..where((g) => g.id.equals(id)))
          .write(SavingsGoalsCompanion(savedAmount: Value(newSaved)));
  Future<int> deleteSavingsGoal(int id) =>
      (delete(savingsGoals)..where((g) => g.id.equals(id))).go();

  /// Wipes all user tables for a completely fresh zeroed state.
  Future<void> clearAllData() async {
    await transaction(() async {
      await delete(transactions).go();
      await delete(userAccounts).go();
      await delete(merchantRules).go();
      await delete(categoryBudgets).go();
      await delete(recurringItems).go();
      await delete(debtItems).go();
      await delete(savingsGoals).go();
    });
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'geeby_local.sqlite'));
    return NativeDatabase(file);
  });
}
