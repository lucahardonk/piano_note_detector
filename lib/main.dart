import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart';

void main() {
  runApp(const MaterialApp(home: MidiPianoVisualizer()));
}

class MidiPianoVisualizer extends StatefulWidget {
  const MidiPianoVisualizer({super.key});

  @override
  State<MidiPianoVisualizer> createState() => _MidiPianoVisualizerState();
}

class _MidiPianoVisualizerState extends State<MidiPianoVisualizer> {
  final MidiCommand _midiCommand = MidiCommand();
  StreamSubscription<MidiPacket>? _midiSubscription;
  Timer? _midiPollingTimer;

  String _currentNote = "Waiting for MIDI connection...";
  List<String> _activeNotes = [];
  bool _connected = false;

  // Metronome
  bool _metronomeOn = false;
  bool _hearTicking = true;
  int _bpm = 120;
  Timer? _metronomeTimer;
  int _metronomeNote = 100;
  int _tickCounter = 0;

  final List<int> _bpmOptions = List.generate(31, (index) => 50 + index * 5);

  @override
  void initState() {
    super.initState();
    _startPollingForMidi();
    _startMetronome();
  }

  @override
  void dispose() {
    _midiSubscription?.cancel();
    _midiCommand.teardown();
    _midiPollingTimer?.cancel();
    _stopMetronome();
    super.dispose();
  }

  void _startPollingForMidi() {
    _midiPollingTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_connected) return;
      List<MidiDevice>? devices = await _midiCommand.devices;
      if (devices != null && devices.isNotEmpty) {
        _connectToMidi(devices.first);
        timer.cancel();
      } else {
        setState(() {
          _currentNote = "Waiting for MIDI piano connection...";
        });
      }
    });
  }

  void _connectToMidi(MidiDevice device) async {
    await _midiCommand.connectToDevice(device);

    setState(() {
      _currentNote = "Connected to ${device.name}";
      _connected = true;
    });

    _midiSubscription = _midiCommand.onMidiDataReceived?.listen((packet) {
      final data = packet.data;
      if (data.isEmpty) return;

      final status = data[0] & 0xF0;
      final noteNumber = data[1];
      final velocity = data[2];
      String noteName = midiNumberToNoteName(noteNumber);

      setState(() {
        if (status == 0x90 && velocity > 0) {
          if (!_activeNotes.contains(noteName)) {
            _activeNotes.add(noteName);
          }
          _currentNote = "Note ON: $noteName (MIDI $noteNumber)";
        } else if (status == 0x80 || (status == 0x90 && velocity == 0)) {
          _activeNotes.remove(noteName);
          _currentNote = "Note OFF: $noteName";
        }
      });
    });
  }

  String midiNumberToNoteName(int midiNumber) {
    const noteNames = [
      'C', 'C#', 'D', 'D#', 'E', 'F',
      'F#', 'G', 'G#', 'A', 'A#', 'B'
    ];
    int octave = (midiNumber ~/ 12) - 1;
    String note = noteNames[midiNumber % 12];
    return "$note$octave";
  }

  void _startMetronome() {
    final intervalMs = (60000 / _bpm).round();
    _metronomeTimer?.cancel();
    _metronomeTimer = Timer.periodic(Duration(milliseconds: intervalMs), (timer) {
      _tickCounter++;
      if (_connected && _hearTicking) _playMetronomeClick();
    });
  }

  void _stopMetronome() {
    _metronomeTimer?.cancel();
    _metronomeTimer = null;
  }

  void _playMetronomeClick() {
    final noteOn = Uint8List.fromList([0x90, _metronomeNote, 100]);
    final noteOff = Uint8List.fromList([0x80, _metronomeNote, 100]);
    _midiCommand.sendData(noteOn);
    Future.delayed(const Duration(milliseconds: 80), () {
      _midiCommand.sendData(noteOff);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: OrientationBuilder(
        builder: (context, orientation) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: MediaQuery.of(context).size.width * 1.5,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CustomPaint(
                    size: const Size(double.infinity, 300),
                    painter: StavePainter(_activeNotes),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _currentNote,
                      style: const TextStyle(color: Colors.green, fontSize: 20),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class StavePainter extends CustomPainter {
  final List<String> notes;
  StavePainter(this.notes);

  final Map<String, double> trebleNotePositions = {
    'C6': -40, 'B5': -30, 'A5': -20, 'G5': -10,
    'F5': 0, 'E5': 10, 'D5': 20, 'C5': 30,
    'B4': 40, 'A4': 50, 'G4': 60, 'F4': 70, 'E4': 80, 'D4': 90, 'C4': 100,
  };

  final Map<String, double> bassNotePositions = {
    'C4': -40, 'B3': -30, 'A3': -20, 'G3': -10,
    'F3': 0, 'E3': 10, 'D3': 20, 'C3': 30,
    'B2': 40, 'A2': 50, 'G2': 60, 'F2': 70, 'E2': 80, 'D2': 90, 'C2': 100,
  };

  double trebleStartY = 80;
  double bassStartY = 220;

  @override
  void paint(Canvas canvas, Size size) {
    final staffPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2;

    // Treble Staff Lines
    for (int i = 0; i < 5; i++) {
      double y = trebleStartY + i * 10;
      canvas.drawLine(Offset(60, y), Offset(size.width - 20, y), staffPaint);
    }

    // Bass Staff Lines
    for (int i = 0; i < 5; i++) {
      double y = bassStartY + i * 10;
      canvas.drawLine(Offset(60, y), Offset(size.width - 20, y), staffPaint);
    }

    // Draw Clefs using Bravura font
    _drawClef(canvas, Offset(20, trebleStartY - 30), '\uD834\uDD1E'); // G-clef
    _drawClef(canvas, Offset(20, bassStartY - 30), '\uD834\uDD22');  // F-clef

    // Draw Notes as Bravura noteheads
    for (var note in notes) {
      bool isTreble = trebleNotePositions.containsKey(note);
      bool isBass = bassNotePositions.containsKey(note);

      if (isTreble) {
        double y = trebleStartY + (trebleNotePositions[note] ?? 100);
        _drawNotehead(canvas, Offset(size.width / 2, y));
      } else if (isBass) {
        double y = bassStartY + (bassNotePositions[note] ?? 100);
        _drawNotehead(canvas, Offset(size.width / 2, y));
      }
    }
  }

  void _drawClef(Canvas canvas, Offset offset, String clef) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: clef,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 60,
          fontFamily: 'Bravura',
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, offset);
  }

  void _drawNotehead(Canvas canvas, Offset offset) {
    final textPainter = TextPainter(
      text: const TextSpan(
        text: '\uE0A4', // SMuFL black notehead
        style: TextStyle(
          color: Colors.green,
          fontSize: 35,
          fontFamily: 'Bravura',
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, offset - Offset(15, 20));
  }

  @override
  bool shouldRepaint(StavePainter oldDelegate) => true;
}
