import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:geeby/app/cubit/geeby_cubit.dart';
import 'package:geeby/app/geeby_app.dart';
import 'package:geeby/core/data/database/geeby_database.dart';
import 'package:geeby/core/services/parser/egypt_transaction_parser.dart';
import 'package:geeby/core/services/platform/ingestion_bridge.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  EgyptTransactionParser parser;
  try {
    final rulesJson =
        await rootBundle.loadString('assets/rules/egypt_parser_rules.json');
    parser = EgyptTransactionParser.fromRulesJson(rulesJson);
  } catch (_) {
    parser = EgyptTransactionParser();
  }

  final database = GeebyDatabase();
  final bridge = PlatformIngestionBridge();

  runApp(
    BlocProvider(
      create: (_) => GeebyCubit(
        database: database,
        parser: parser,
        bridge: bridge,
      )..initialize(),
      child: const GeebyApp(),
    ),
  );
}
