import 'package:flutter/material.dart';
import 'repo.dart';
import 'big_item.dart';

class BigScreen extends StatefulWidget {
  final String url;
  const BigScreen({super.key, required this.url});

  @override
  State<BigScreen> createState() => _BigScreenState();
}

class _BigScreenState extends State<BigScreen> {
  final repo = BigRepo();
  final items = <BigItem>[];

  bool loading = true;
  String? err;

  @override
  void initState() {
    super.initState();

    repo.stream.listen((batch) {
      if (!mounted) return;
      setState(() {
        items.addAll(batch); // add part-by-part
        loading = false;
      });
    }, onError: (e) {
      if (!mounted) return;
      setState(() {
        err = e.toString();
        loading = false;
      });
    });

    repo.fetchAndStream(widget.url);
  }

  @override
  void dispose() {
    repo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (err != null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Error")),
        body: Center(child: Text(err!)),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text("Loaded: ${items.length}"),
      ),
      body: Column(
        children: [
          if (loading && items.isEmpty)
            const LinearProgressIndicator(minHeight: 3),

          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              cacheExtent: 2000,
              itemBuilder: (_, i) {
                final it = items[i];
                return ListTile(
                  title: Text(it.name),
                  subtitle: Text("id=${it.id}, ts=${it.ts}"),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
