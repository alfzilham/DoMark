// SPIKE FASE 4 - progress reporting. Bukan kode produksi.
//
// Menguji pertanyaan yang menentukan desain progress bar:
//
//  Selama satu panggilan MethodChannel masih PENDING (belum ada
//   result-nya), apakah Dart masih bisa MENERIMA event dari native?
//
// Kalau tidak, satu-satunya cara menampilkan progress adalah membelah
// pekerjaan jadi beberapa panggilan terpisah - yang mengubah desain
// resume/checkpoint, liquid fill, dan quota sekaligus.
//
// Cara membacanya: kalau `eventsDuringPendingCall` > 0, rantai
// Python -> Kotlin -> Dart bekerja dan progress riil realistis.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const MethodChannel _method = MethodChannel('com.domark/converter');
const EventChannel _progress = EventChannel('com.domark/spikeProgress');

const String kSpikePath = '/data/data/com.domark.domark/files/spike/big_text.docx';

class ProgressSpikePage extends StatefulWidget {
  const ProgressSpikePage({super.key});

  @override
  State<ProgressSpikePage> createState() => _ProgressSpikePageState();
}

class _ProgressSpikePageState extends State<ProgressSpikePage> {
  final List<String> _events = [];
  String _status = 'idle';
  String _result = '';
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    _progress.receiveBroadcastStream().listen(
      (dynamic e) {
        if (!mounted) return;
        final m = (e as Map).cast<String, dynamic>();
        setState(() {
          _events.add('${m['stage']} ${m['percent']}%');
        });
      },
      onError: (Object err) {
        if (!mounted) return;
        setState(() => _status = 'stream error: $err');
      },
    );
  }

  Future<void> _run(String fn) async {
    setState(() {
      _events.clear();
      _finished = false;
      _result = '';
      _status = 'calling $fn (MethodChannel PENDING)...';
    });

    // Catat waktu saat panggilan dikirim. Semua event yang masuk setelah
    // titik ini DAN sebelum Future selesai = bukti streaming bekerja.
    final sentAt = DateTime.now();
    final sw = Stopwatch()..start();
    try {
      final json = await _method.invokeMethod<String>(
        'spikeProgress',
        <String, dynamic>{
          'fn': fn,
          'n': 10,
          'sleepMs': 350,
          'path': kSpikePath,
          'every': 2000,
        },
      );
      sw.stop();
      final decoded = jsonDecode(json!) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _finished = true;
        _result =
            'python ok=${decoded['ok']} ${decoded.containsKey('error') ? decoded['error'] : ''}';
        _status =
            'call returned after ${sw.elapsedMilliseconds}ms '
            '(sent ${sentAt.toIso8601String()})';
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _finished = true;
        _result = 'PlatformException ${e.code}: ${e.message}';
        _status = 'failed after ${sw.elapsedMilliseconds}ms';
      });
    } catch (e) {
      // PENTING: `PyObject.toString()` mengembalikan repr() Python
      // (`{'ok': True}`), BUKAN JSON - jadi jsonDecode melempar
      // FormatException. Kalau hanya PlatformException yang ditangkap,
      // error ini lolos dan Future terlihat "macet" padahal native sudah
      // selesai. Jalur produksi tidak terpengaruh karena api.py memakai
      // json.dumps lewat _dump().
      if (!mounted) return;
      setState(() {
        _finished = true;
        _result = '${e.runtimeType}: $e';
        _status = 'failed after ${sw.elapsedMilliseconds}ms';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Spike: progress')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _finished ? null : () => _run('report'),
                    child: const Text('report(10)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: _finished ? null : () => _run('batch'),
                    child: const Text('batch(6)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _finished ? null : () => _run('realdocx'),
                child: const Text('realdocx (50 MB, GIL held)'),
              ),
            ),
            const SizedBox(height: 12),
            Text('status: $_status'),
            const SizedBox(height: 4),
            Text('python: $_result'),
            const SizedBox(height: 4),
            Text('events received: ${_events.length}'),
            const Divider(),
            Expanded(
              child: ListView(
                children: [
                  for (final e in _events) Text('  $e'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
