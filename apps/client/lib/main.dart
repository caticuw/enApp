import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'src/app.dart';
import 'src/app_controller.dart';
import 'src/storage.dart';
import 'src/tutor_gateway.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  late AppController controller;
  try {
    final store = kIsWeb
        ? InMemoryLocalStore()
        : await SharedPreferencesLocalStore.create();
    controller = AppController(store: store, tutorGateway: DemoTutorGateway());
    await controller.initialize();
  } on Object {
    final store = InMemoryLocalStore();
    controller = AppController(store: store, tutorGateway: DemoTutorGateway());
    await controller.initialize();
  }
  runApp(EnglishTutorApp(controller: controller));
}
