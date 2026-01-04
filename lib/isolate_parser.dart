import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

class BigParseMessage {
  final List<Map<String, dynamic>> batch;
  final bool done;
  final String? error;

  BigParseMessage({required this.batch, required this.done, this.error});
}

class BigJsonIsolateParser {
  static Isolate? _iso;

  static Future<ReceivePort> start(String filePath, {int batchSize = 800}) async {
    final rp = ReceivePort();
    _iso = await Isolate.spawn(_entry, {
      'sendPort': rp.sendPort,
      'filePath': filePath,
      'batchSize': batchSize,
    });
    return rp;
  }

  static void stop() {
    _iso?.kill(priority: Isolate.immediate);
    _iso = null;
  }

  static Future<void> _entry(Map<String, dynamic> args) async {
    final SendPort sp = args['sendPort'];
    final String filePath = args['filePath'];
    final int batchSize = args['batchSize'];

    try {
      final file = File(filePath);
      final stream = file.openRead();

      final objectBuffer = StringBuffer();
      final List<Map<String, dynamic>> batch = [];

      bool inTopArray = false;

      bool inString = false;
      bool escape = false;

      bool collectingObject = false;
      int braceDepth = 0;

      void emitBatchIfNeeded({bool force = false}) {
        if (batch.isEmpty) return;
        if (force || batch.length >= batchSize) {
          sp.send(BigParseMessage(batch: List.of(batch), done: false));
          batch.clear();
        }
      }

      void onObjectComplete(String objJson) {
        final decoded = jsonDecode(objJson);
        if (decoded is Map<String, dynamic>) {
          batch.add(decoded);
          emitBatchIfNeeded();
        }
      }

      await for (final bytes in stream) {
        final chunk = utf8.decode(bytes, allowMalformed: true);

        for (int i = 0; i < chunk.length; i++) {
          final ch = chunk[i];

          // wait for '[' start
          if (!inTopArray) {
            if (ch == '[') inTopArray = true;
            continue;
          }

          // not collecting object yet -> find '{' or end ']'
          if (!collectingObject) {
            if (ch == '{') {
              collectingObject = true;
              braceDepth = 1;
              inString = false;
              escape = false;
              objectBuffer.clear();
              objectBuffer.write(ch);
            } else if (ch == ']') {
              // end of array
              emitBatchIfNeeded(force: true);
              sp.send(BigParseMessage(batch: const [], done: true));
              return;
            }
            continue;
          }

          // collecting object chars
          objectBuffer.write(ch);

          if (escape) {
            escape = false;
            continue;
          }

          if (ch == r'\') {
            escape = true;
            continue;
          }

          if (ch == '"') {
            inString = !inString;
            continue;
          }

          if (!inString) {
            if (ch == '{') braceDepth++;
            if (ch == '}') braceDepth--;

            if (braceDepth == 0) {
              // object complete
              final objJson = objectBuffer.toString();
              collectingObject = false;
              objectBuffer.clear();
              onObjectComplete(objJson);
            }
          }
        }
      }

      // stream ended unexpectedly
      emitBatchIfNeeded(force: true);
      sp.send(BigParseMessage(batch: const [], done: true));
    } catch (e) {
      sp.send(BigParseMessage(batch: const [], done: true, error: e.toString()));
    }
  }
}
