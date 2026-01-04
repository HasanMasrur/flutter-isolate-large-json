import 'dart:async';
import 'dart:isolate';
import 'downloader.dart';
import 'big_item.dart';
import 'isolate_parser.dart';

class BigRepo {
  final BigDataDownloader downloader = BigDataDownloader();
  ReceivePort? _rp;

  final _controller = StreamController<List<BigItem>>.broadcast();
  Stream<List<BigItem>> get stream => _controller.stream;

  Future<void> fetchAndStream(String url) async {
    final file = await downloader.downloadToFile(url);

    _rp = await BigJsonIsolateParser.start(file.path, batchSize: 800);

    _rp!.listen((msg) {
      if (msg is BigParseMessage) {
        if (msg.error != null) {
          _controller.addError(msg.error!);
          dispose();
          return;
        }

        if (msg.batch.isNotEmpty) {
          // Convert to your model
          final items = msg.batch.map((j) => BigItem.fromJson(j)).toList(growable: false);
          _controller.add(items);
        }

        if (msg.done) {
          _controller.close();
          dispose();
        }
      }
    });
  }

  void dispose() {
    _rp?.close();
    BigJsonIsolateParser.stop();
  }
}
