import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

class BigDataDownloader {
  final Dio dio = Dio(BaseOptions(
    responseType: ResponseType.stream,
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(minutes: 15),
  ));

  Future<File> downloadToFile(String url) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/items.json');

    // ✅ clean old file
    if (await file.exists()) {
      await file.delete();
    }

    final res = await dio.get<ResponseBody>(url);

    final IOSink sink = file.openWrite();

    try {
      // ✅ Key fix: Stream<Uint8List> -> Stream<List<int>>
      await sink.addStream(res.data!.stream.cast<List<int>>());
    } finally {
      await sink.flush();
      await sink.close();
    }

    return file;
  }
}
