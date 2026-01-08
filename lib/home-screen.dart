import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  double? _firstOperand;
  String _operator = '';
  String _display = '0';
  String _operationDisplay = '';
  bool _shouldResetDisplay = false;
  // Speech
  FlutterTts? _flutterTts;
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _lastWords = '';
  bool _speechAvailable = false;

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toString();
  }

  @override
  void initState() {
    super.initState();
    _flutterTts = FlutterTts();
    _speech = stt.SpeechToText();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      _speechAvailable = await _speech.initialize(
        onError: (e) {
          // keep UI responsive; report error in lastWords
          setState(() {
            _lastWords = 'Speech init error';
            _speechAvailable = false;
          });
        },
        onStatus: (status) {
          // optional: update status
        },
      );
      setState(() {});
    } catch (e) {
      setState(() {
        _speechAvailable = false;
        _lastWords = 'Speech init failed';
      });
    }
  }

  Future<void> _speak(String text) async {
    try {
      await _flutterTts?.speak(text);
    } catch (_) {}
  }

  void _startListening() async {
    if (!_speechAvailable) {
      await _initSpeech();
      if (!_speechAvailable) {
        setState(() {
          _lastWords = 'Speech not available';
        });
        _speak('Speech recognition is not available on this device');
        return;
      }
    }
    setState(() {
      _isListening = true;
      _lastWords = '';
    });
    _speech.listen(
      onResult: (result) {
        setState(() {
          _lastWords = result.recognizedWords;
        });
        if (result.finalResult) {
          setState(() => _isListening = false);
          _handleSpoken(_lastWords);
        }
      },
      listenFor: const Duration(seconds: 10),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
    );
  }

  void _stopListening() async {
    try {
      await _speech.stop();
    } catch (_) {}
    setState(() {
      _isListening = false;
    });
  }

  @override
  void dispose() {
    try {
      _speech.stop();
      _speech.cancel();
    } catch (_) {}
    try {
      _flutterTts?.stop();
    } catch (_) {}
    super.dispose();
  }

  void _handleSpoken(String spoken) {
    final text = spoken.toLowerCase();
    setState(() {
      _operationDisplay = text;
    });

    // Simple parsing: find operator keyword and split
    final opKeywords = {
      'plus': '+',
      'add': '+',
      'minus': '-',
      'subtract': '-',
      'times': 'X',
      'x': 'X',
      'multiply': 'X',
      'multiplied': 'X',
      'divide': '/',
      'divided': '/',
      'over': '/',
    };

    String? foundKey;
    String? opSymbol;
    for (final k in opKeywords.keys) {
      if (text.contains(' $k ') || text.contains('$k ' ) || text.contains(' $k')) {
        foundKey = k;
        opSymbol = opKeywords[k];
        break;
      }
    }

    if (foundKey == null) {
      // fallback: try single-char operators
      if (text.contains('+')) {
        foundKey = '+'; opSymbol = '+';
      } else if (text.contains('-')) {
        foundKey = '-'; opSymbol = '-';
      } else if (text.contains('x') || text.contains('*')) {
        foundKey = 'x'; opSymbol = 'X';
      } else if (text.contains('/')) {
        foundKey = '/'; opSymbol = '/';
      }
    }

    if (opSymbol == null) {
      // couldn't detect operator
      _speak('Could not detect operator');
      return;
    }

    // split on the found keyword
    List<String> parts;
    if (foundKey!.length == 1 && '+-x*/'.contains(foundKey)) {
      parts = text.split(foundKey);
    } else {
      parts = text.split(foundKey);
    }
    if (parts.length < 2) {
      _speak('Could not parse numbers');
      return;
    }

    String left = parts[0].replaceAll(RegExp('[^0-9\.,-]'), '');
    String right = parts.sublist(1).join(foundKey).replaceAll(RegExp('[^0-9\.,-]'), '');
    left = left.replaceAll(',', '.');
    right = right.replaceAll(',', '.');
    final a = double.tryParse(left);
    final b = double.tryParse(right);
    if (a == null || b == null) {
      _speak('Could not understand the numbers');
      return;
    }

    // compute
    double result;
    try {
      switch (opSymbol) {
        case '+':
          result = a + b;
          break;
        case '-':
          result = a - b;
          break;
        case 'X':
          result = a * b;
          break;
        case '/':
          if (b == 0) throw Exception('division by zero');
          result = a / b;
          break;
        default:
          _speak('Operator not supported');
          return;
      }
      setState(() {
        _display = _formatNumber(result);
        _operationDisplay = '${_formatNumber(a)} $opSymbol ${_formatNumber(b)} =';
      });
      _speak('Result is $_display');
    } catch (e) {
      setState(() {
        _display = 'Error';
      });
      _speak('Error while calculating');
    }
  }

  void _updateOperationDisplay() {
    if (_firstOperand == null || _operator.isEmpty) {
      _operationDisplay = '';
    } else {
      _operationDisplay = '${_formatNumber(_firstOperand!)} $_operator';
    }
  }

  void _onDigit(String d) {
    setState(() {
      if (_shouldResetDisplay) {
        _display = d;
        _shouldResetDisplay = false;
        return;
      }
      if (_display == '0') {
        _display = d;
      } else {
        _display = '$_display$d';
      }
    });
  }

  void _addDecimal() {
    setState(() {
      if (_shouldResetDisplay) {
        _display = '0.';
        _shouldResetDisplay = false;
        return;
      }
      if (!_display.contains('.')) {
        _display = '$_display.';
      }
    });
  }

  void _clear() {
    setState(() {
      _firstOperand = null;
      _operator = '';
      _display = '0';
      _operationDisplay = '';
      _shouldResetDisplay = false;
    });
  }

  void _toggleSign() {
    setState(() {
      if (_display == '0') return;
      if (_display.startsWith('-')) {
        _display = _display.substring(1);
      } else {
        _display = '-$_display';
      }
    });
  }

  void _percent() {
    setState(() {
      final val = double.tryParse(_display) ?? 0.0;
      final res = val / 100.0;
      _display = _formatNumber(res);
      _shouldResetDisplay = true;
    });
  }

  void _setOperation(String op) {
    setState(() {
      final current = double.tryParse(_display) ?? 0.0;
      if (_firstOperand == null) {
        _firstOperand = current;
      } else if (!_shouldResetDisplay) {
        _calculateResult();
        _firstOperand = double.tryParse(_display) ?? 0.0;
      }
      _operator = op;
      _shouldResetDisplay = true;
      _updateOperationDisplay();
    });
  }

  void _calculateResult() {
    setState(() {
      final second = double.tryParse(_display) ?? 0.0;
      if (_firstOperand == null || _operator.isEmpty) return;
      double result;
      try {
        switch (_operator) {
          case '+':
            result = _firstOperand! + second;
            break;
          case '-':
            result = _firstOperand! - second;
            break;
          case 'X':
            result = _firstOperand! * second;
            break;
          case '/':
            if (second == 0) throw Exception('Division by zero');
            result = _firstOperand! / second;
            break;
          default:
            result = second;
        }
        _operationDisplay = '${_formatNumber(_firstOperand!)} $_operator ${_formatNumber(second)} =';
        _display = _formatNumber(result);
      } catch (e) {
        _display = 'Error';
      }
      _firstOperand = null;
      _operator = '';
      _shouldResetDisplay = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calculadora'),
      ),
      body: Column(
        children: [
          // display area
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              alignment: Alignment.bottomRight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _operationDisplay,
                    style: const TextStyle(fontSize: 18, color: Colors.black54),
                  ),
                  const SizedBox(height: 8),
                  if (_lastWords.isNotEmpty)
                    Text(_lastWords, style: const TextStyle(fontSize: 16, color: Colors.black45)),
                  const SizedBox(height: 8),
                  Text(
                    _display,
                    style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        icon: Icon(_isListening ? Icons.mic : Icons.mic_none),
                        onPressed: _isListening ? _stopListening : _startListening,
                        tooltip: _isListening ? 'Stop listening' : 'Start listening',
                      ),
                      IconButton(
                        icon: const Icon(Icons.volume_up),
                        onPressed: () => _speak(_operationDisplay.isNotEmpty ? '$_operationDisplay $_display' : _display),
                        tooltip: 'Speak result',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // keypad
          Row(
            children: [
              CalcButton(label: 'C', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: _clear),
              CalcButton(label: '+/-', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: _toggleSign),
              CalcButton(label: '%', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: _percent),
              CalcButton(label: '/', color: Colors.orange, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: () => _setOperation('/')),
            ],
          ),
          Row(
            children: [
              CalcButton(label: '7', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: () => _onDigit('7')),
              CalcButton(label: '8', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: () => _onDigit('8')),
              CalcButton(label: '9', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: () => _onDigit('9')),
              CalcButton(label: 'X', color: Colors.orange, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: () => _setOperation('X')),
            ],
          ),
          Row(
            children: [
              CalcButton(label: '4', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: () => _onDigit('4')),
              CalcButton(label: '5', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: () => _onDigit('5')),
              CalcButton(label: '6', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: () => _onDigit('6')),
              CalcButton(label: '-', color: Colors.orange, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: () => _setOperation('-')),
            ],
          ),
          Row(
            children: [
              CalcButton(label: '1', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: () => _onDigit('1')),
              CalcButton(label: '2', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: () => _onDigit('2')),
              CalcButton(label: '3', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: () => _onDigit('3')),
              CalcButton(label: '+', color: Colors.orange, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: () => _setOperation('+')),
            ],
          ),
          Row(
            children: [
              CalcButton(label: '0', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), flex: 2, onTap: () => _onDigit('0')),
              CalcButton(label: '.', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: _addDecimal),
              CalcButton(label: '=', color: Colors.grey, textStyle: const TextStyle(color: Colors.white, fontSize: 18), onTap: _calculateResult),
            ],
          ),
        ],
      ),
    );
  }
}



class CalcButton extends StatelessWidget {
  final String label;
  final Color color;
  final TextStyle textStyle;
  final int flex;
  final VoidCallback? onTap;

  const CalcButton({
    super.key,
    required this.label,
    required this.color,
    required this.textStyle,
    this.flex = 1,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.all(6.0),
        child: ElevatedButton(
          onPressed: onTap ?? () {},
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 20),
          ),
          child: Text(label, style: textStyle),
        ),
      ),
    );
  }
}